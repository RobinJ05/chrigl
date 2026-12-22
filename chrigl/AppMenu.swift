import AppKit

/// Installs the hidden main menu that gives text fields their standard editing
/// shortcuts.
///
/// chrigl is an accessory app without a nib, so the menu is never shown. It
/// exists only so that key equivalents such as ⌘A, ⌘C and ⌘V are translated
/// into `selectAll:`, `copy:`, `paste:` and friends and dispatched to the
/// focused field editor.
@MainActor
enum AppMenu {
    static func install() {
        let mainMenu = NSMenu()
        mainMenu.addItem(makeEditMenuItem())
        NSApp.mainMenu = mainMenu
    }

    private static func makeEditMenuItem() -> NSMenuItem {
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(item("Undo", action: Selector(("undo:")), key: "z"))
        editMenu.addItem(
            item("Redo", action: Selector(("redo:")), key: "z", modifiers: [.command, .shift])
        )
        editMenu.addItem(.separator())
        editMenu.addItem(item("Cut", action: #selector(NSText.cut(_:)), key: "x"))
        editMenu.addItem(item("Copy", action: #selector(NSText.copy(_:)), key: "c"))
        editMenu.addItem(item("Paste", action: #selector(NSText.paste(_:)), key: "v"))
        editMenu.addItem(item("Select All", action: #selector(NSText.selectAll(_:)), key: "a"))

        let editMenuItem = NSMenuItem()
        editMenuItem.submenu = editMenu
        return editMenuItem
    }

    private static func item(
        _ title: String,
        action: Selector,
        key: String,
        modifiers: NSEvent.ModifierFlags = [.command]
    ) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = modifiers
        // A nil target sends the action down the responder chain to the field editor.
        item.target = nil
        return item
    }
}
