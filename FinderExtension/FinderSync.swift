import AppKit
import FinderSync
import Foundation

@objc(FinderSync)
final class FinderSync: FIFinderSync {
    private var requests: [Int: [String: String]] = [:]

    override init() {
        super.init()
        reloadFolders()

        let center = DistributedNotificationCenter.default()
        center.addObserver(
            self,
            selector: #selector(handleSettingsNotification(_:)),
            name: SettingsStore.notification,
            object: nil
        )

        // Request fresh settings from host app if running without App Group
        center.postNotificationName(
            SettingsStore.requestSyncNotification,
            object: nil,
            userInfo: nil,
            deliverImmediately: true
        )
    }

    deinit {
        DistributedNotificationCenter.default().removeObserver(self)
    }

    @objc private func handleSettingsNotification(_ notification: Notification) {
        _ = SettingsStore.applyIncomingSyncPayload(notification)
        reloadFolders()
    }

    private func reloadFolders() {
        let prefs = SettingsStore.load()
        let urls = prefs.folders.map { URL(fileURLWithPath: $0, isDirectory: true) }
        FIFinderSyncController.default().directoryURLs = Set(urls)
    }

    override var toolbarItemName: String {
        let prefs = SettingsStore.load()
        let title = prefs.menuTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        return title.isEmpty ? prefs.language.pick("Yeni Dosya", "New File") : title
    }

    override var toolbarItemToolTip: String {
        let lang = SettingsStore.load().language
        return lang.pick("Bu klasörde yeni dosya oluştur", "Create a new file in this folder")
    }

    override var toolbarItemImage: NSImage {
        let image = NSImage(
            systemSymbolName: "doc.badge.plus",
            accessibilityDescription: toolbarItemName
        ) ?? NSImage()
        image.isTemplate = true
        return image
    }

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        guard let targetFolder = resolveTargetFolder(for: menuKind) else {
            return nil
        }

        let prefs = SettingsStore.load()
        let lang = prefs.language
        let theme = prefs.colorTheme
        let isDark = MenuIconRenderer.isSystemOrMenuDark(for: prefs.appearanceMode)
        let accentColor = theme.menuIconNSColor(for: nil, isDarkMenu: isDark)

        requests.removeAll()

        let submenu = NSMenu(title: toolbarItemName)

        for template in prefs.templates where template.enabled {
            let itemTitle = template.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !itemTitle.isEmpty else { continue }
            let iconColor = theme.menuIconNSColor(for: template, isDarkMenu: isDark)
            addMenuItem(
                to: submenu,
                title: itemTitle,
                icon: MenuIconRenderer.renderedSymbol(template.symbolName, color: iconColor),
                params: [
                    "folder": targetFolder.path,
                    "template": template.id
                ]
            )
        }

        if !submenu.items.isEmpty {
            submenu.addItem(.separator())
        }

        addMenuItem(
            to: submenu,
            title: lang.pick("Boş Dosya…", "Blank File…"),
            icon: MenuIconRenderer.renderedSymbol("doc", color: accentColor),
            params: [
                "folder": targetFolder.path
            ]
        )

        if prefs.clipboardActions {
            submenu.addItem(.separator())
            addMenuItem(
                to: submenu,
                title: lang.pick("Kopyalanan Metni Kaydet…", "Save Copied Text…"),
                icon: MenuIconRenderer.renderedSymbol("doc.on.clipboard", color: accentColor),
                params: [
                    "folder": targetFolder.path,
                    "action": "clipboard-text"
                ]
            )
            addMenuItem(
                to: submenu,
                title: lang.pick("Kopyalanan Görseli Kaydet…", "Save Copied Image…"),
                icon: MenuIconRenderer.renderedSymbol("photo", color: accentColor),
                params: [
                    "folder": targetFolder.path,
                    "action": "clipboard-image"
                ]
            )
        }

        if !submenu.items.isEmpty {
            submenu.addItem(.separator())
        }

        addMenuItem(
            to: submenu,
            title: lang.pick("\(AppMetadata.appName) Ayarları…", "\(AppMetadata.appName) Settings…"),
            icon: MenuIconRenderer.renderedSymbol("slider.horizontal.3", color: accentColor),
            params: [
                "action": "settings"
            ]
        )

        if menuKind == .toolbarItemMenu {
            return submenu
        }

        let rootMenu = NSMenu(title: "")
        let parentTitle = prefs.menuTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedParentTitle = parentTitle.isEmpty
            ? lang.pick("Yeni Dosya", "New File")
            : parentTitle

        let parentItem = NSMenuItem(
            title: resolvedParentTitle,
            action: nil,
            keyEquivalent: ""
        )
        parentItem.image = MenuIconRenderer.renderedSymbol("doc.badge.plus", color: accentColor)
        parentItem.submenu = submenu
        rootMenu.addItem(parentItem)
        return rootMenu
    }

    private func resolveTargetFolder(for menuKind: FIMenuKind) -> URL? {
        let controller = FIFinderSyncController.default()

        switch menuKind {
        case .contextualMenuForItems:
            if let items = controller.selectedItemURLs(), items.count == 1, let first = items.first {
                if (try? first.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
                    return first
                }
                return controller.targetedURL() ?? first.deletingLastPathComponent()
            }
            return controller.targetedURL()

        case .contextualMenuForContainer, .toolbarItemMenu, .contextualMenuForSidebar:
            if let targeted = controller.targetedURL() {
                return targeted
            }
            if let first = controller.selectedItemURLs()?.first {
                if (try? first.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
                    return first
                }
                return first.deletingLastPathComponent()
            }
            return nil

        @unknown default:
            return controller.targetedURL()
        }
    }

    private func addMenuItem(
        to menu: NSMenu,
        title: String,
        icon: NSImage?,
        params: [String: String]
    ) {
        let item = NSMenuItem(title: title, action: #selector(createFile(_:)), keyEquivalent: "")
        item.target = self
        item.image = icon
        let tag = requests.count + 1
        item.tag = tag
        requests[tag] = params
        menu.addItem(item)
    }

    @objc private func createFile(_ sender: NSMenuItem) {
        guard let params = requests[sender.tag] else {
            return
        }

        var components = URLComponents()
        components.scheme = "local-newfile"
        components.host = (params["action"] == "settings") ? "settings" : "create"
        components.queryItems = params.map { URLQueryItem(name: $0.key, value: $0.value) }

        guard let requestURL = components.url else {
            return
        }

        let appURL = Bundle.main.bundleURL
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()

        let config = NSWorkspace.OpenConfiguration()
        NSWorkspace.shared.open([requestURL], withApplicationAt: appURL, configuration: config) { _, error in
            if let error {
                NSLog("NewFile launch failed: %@", error.localizedDescription)
            } else {
                NSLog("NewFile launch succeeded")
            }
        }
    }
}
