import Cocoa
import Carbon

// MARK: - ClipboardManager

class ClipboardManager {
    static let shared = ClipboardManager()

    private let maxItems = 10
    private let storageKey = "clipboardHistory"
    private var lastChangeCount: Int

    var history: [String] {
        didSet {
            UserDefaults.standard.set(history, forKey: storageKey)
            onHistoryChanged?()
        }
    }

    var onHistoryChanged: (() -> Void)?

    private init() {
        self.history = UserDefaults.standard.stringArray(forKey: storageKey) ?? []
        self.lastChangeCount = NSPasteboard.general.changeCount
    }

    func checkForChanges() {
        let pasteboard = NSPasteboard.general
        guard pasteboard.changeCount != lastChangeCount else { return }
        lastChangeCount = pasteboard.changeCount

        guard let newString = pasteboard.string(forType: .string) else { return }
        guard !newString.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).isEmpty else { return }

        // Remove duplicate if it already exists
        history.removeAll { $0 == newString }

        // Insert at the front
        history.insert(newString, at: 0)

        // Trim to max
        if history.count > maxItems {
            history = Array(history.prefix(maxItems))
        }
    }

    func copyToClipboard(_ string: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(string, forType: .string)
        lastChangeCount = pasteboard.changeCount  // Prevent re-capturing this
    }

    func clearHistory() {
        history = []
    }
}

// MARK: - AppDelegate

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var pollTimer: Timer?
    var globalMonitor: Any?
    var localMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Create menu bar item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: "Clipboard+")
            button.image?.size = NSSize(width: 18, height: 18)
            button.toolTip = "Clipboard+ — Click to see clipboard history"
        }

        // Set callback for history changes
        ClipboardManager.shared.onHistoryChanged = { [weak self] in
            self?.rebuildMenu()
        }

        // Build initial menu
        rebuildMenu()

        // Start polling the pasteboard every 0.5s
        pollTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
            ClipboardManager.shared.checkForChanges()
        }

        // Register global hotkey: Cmd+Shift+V
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.modifierFlags.contains([.command, .shift]) && event.charactersIgnoringModifiers == "v" {
                self?.showMenu()
            }
        }

        // Also monitor locally (when our own menu is focused)
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.modifierFlags.contains([.command, .shift]) && event.charactersIgnoringModifiers == "v" {
                self?.showMenu()
                return nil
            }
            return event
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        pollTimer?.invalidate()
        if let globalMonitor = globalMonitor {
            NSEvent.removeMonitor(globalMonitor)
        }
        if let localMonitor = localMonitor {
            NSEvent.removeMonitor(localMonitor)
        }
    }

    // MARK: - Menu Building

    func rebuildMenu() {
        let menu = NSMenu()
        menu.autoenablesItems = false

        let history = ClipboardManager.shared.history

        if history.isEmpty {
            let emptyItem = NSMenuItem(title: "No clipboard history", action: nil, keyEquivalent: "")
            emptyItem.isEnabled = false
            let attrTitle = NSAttributedString(
                string: "No clipboard history",
                attributes: [.foregroundColor: NSColor.secondaryLabelColor, .font: NSFont.systemFont(ofSize: 12)]
            )
            emptyItem.attributedTitle = attrTitle
            menu.addItem(emptyItem)
        } else {
            // Header
            let headerItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
            headerItem.isEnabled = false
            let headerAttr = NSAttributedString(
                string: "  📋 Clipboard History",
                attributes: [
                    .font: NSFont.boldSystemFont(ofSize: 13),
                    .foregroundColor: NSColor.labelColor
                ]
            )
            headerItem.attributedTitle = headerAttr
            menu.addItem(headerItem)
            menu.addItem(NSMenuItem.separator())

            for (index, item) in history.enumerated() {
                let truncated = truncate(item, maxLength: 60)
                let number = index + 1
                let keyEquiv = number <= 9 ? "\(number)" : (number == 10 ? "0" : "")

                let menuItem = NSMenuItem(
                    title: "\(number). \(truncated)",
                    action: #selector(clipboardItemClicked(_:)),
                    keyEquivalent: keyEquiv
                )
                menuItem.target = self
                menuItem.tag = index

                // Style: monospaced number, regular text
                let fullText = "\(number). \(truncated)"
                let attrString = NSMutableAttributedString(
                    string: fullText,
                    attributes: [.font: NSFont.systemFont(ofSize: 13)]
                )
                let numberPart = "\(number). "
                attrString.setAttributes(
                    [.font: NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .medium),
                     .foregroundColor: NSColor.secondaryLabelColor],
                    range: NSRange(location: 0, length: numberPart.count)
                )
                menuItem.attributedTitle = attrString

                menu.addItem(menuItem)
            }
        }

        menu.addItem(NSMenuItem.separator())

        // Clear History
        let clearItem = NSMenuItem(title: "Clear History", action: #selector(clearHistory), keyEquivalent: "k")
        clearItem.keyEquivalentModifierMask = [.command]
        clearItem.target = self
        if history.isEmpty {
            clearItem.isEnabled = false
        }
        menu.addItem(clearItem)

        // Separator
        menu.addItem(NSMenuItem.separator())

        // About
        let aboutItem = NSMenuItem(title: "Clipboard+  v1.0", action: nil, keyEquivalent: "")
        aboutItem.isEnabled = false
        let aboutAttr = NSAttributedString(
            string: "Clipboard+  v1.0",
            attributes: [.foregroundColor: NSColor.tertiaryLabelColor, .font: NSFont.systemFont(ofSize: 11)]
        )
        aboutItem.attributedTitle = aboutAttr
        menu.addItem(aboutItem)

        // Quit
        let quitItem = NSMenuItem(title: "Quit Clipboard+", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.keyEquivalentModifierMask = [.command]
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    // MARK: - Actions

    @objc func clipboardItemClicked(_ sender: NSMenuItem) {
        let index = sender.tag
        let history = ClipboardManager.shared.history
        guard index >= 0 && index < history.count else { return }

        let item = history[index]
        ClipboardManager.shared.copyToClipboard(item)

        // Brief flash feedback — update the menu bar icon momentarily
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "checkmark.circle.fill", accessibilityDescription: "Copied")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                button.image = NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: "Clipboard+")
                button.image?.size = NSSize(width: 18, height: 18)
                self?.rebuildMenu()
            }
        }
    }

    @objc func clearHistory() {
        ClipboardManager.shared.clearHistory()
    }

    @objc func quitApp() {
        NSApplication.shared.terminate(nil)
    }

    // MARK: - Helpers

    func showMenu() {
        statusItem.button?.performClick(nil)
    }

    func truncate(_ string: String, maxLength: Int) -> String {
        // Replace newlines with spaces for display
        let singleLine = string.replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\r", with: "")
            .trimmingCharacters(in: .whitespaces)

        if singleLine.count <= maxLength {
            return singleLine
        }
        let endIndex = singleLine.index(singleLine.startIndex, offsetBy: maxLength)
        return String(singleLine[..<endIndex]) + "…"
    }
}

// MARK: - App Entry Point

let app = NSApplication.shared
app.setActivationPolicy(.accessory) // No dock icon — menu bar only
let delegate = AppDelegate()
app.delegate = delegate
app.run()
