import AppKit
import Carbon
import Combine
import FinderSync
import Foundation
import SwiftUI

enum AppNotifications {
    static let hideSettings = Notification.Name("local.burak.NewFile.hideSettings")
    static let openExtensions = Notification.Name("local.burak.NewFile.openExtensions")
    static let replayWelcome = Notification.Name("local.burak.NewFile.replayWelcome")
    static let selectSettingsTab = Notification.Name("local.burak.NewFile.selectSettingsTab")
}

/// Root container: ALWAYS renders the 5-tab PreferencesView as the main window, presenting OnboardingView only once as a dismissible sheet.
struct RootWindowView: View {
    @ObservedObject var model: SettingsModel
    @ObservedObject var updater: UpdateChecker
    @State private var showWelcomeSheet: Bool = false

    var body: some View {
        PreferencesView(model: model, updater: updater)
            .sheet(isPresented: $showWelcomeSheet) {
                OnboardingView(model: model) {
                    model.preferences.v1IntroductionShown = true
                    showWelcomeSheet = false
                }
            }
            .preferredColorScheme(model.preferences.appearanceMode.preferredColorScheme)
            .tint(model.preferences.colorTheme.primaryColor)
            .onAppear {
                if !model.preferences.v1IntroductionShown {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        showWelcomeSheet = true
                    }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: AppNotifications.replayWelcome)) { _ in
                showWelcomeSheet = true
            }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
    private var window: NSWindow?
    private let model = SettingsModel()
    private let updater = UpdateChecker.shared
    private var pendingFolders: [(URL, String?, String)] = []
    private var statusItem: NSStatusItem?
    private let statusMenu = NSMenu()
    private var presenting = false
    private var prefsObserver: AnyCancellable?
    private var lastRenderedLanguage: AppLanguage?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let args = ProcessInfo.processInfo.arguments
        if let idx = args.firstIndex(of: "--export-screenshots"), idx + 1 < args.count {
            let outputDir = args[idx + 1]
            MainActor.assumeIsolated {
                ScreenshotExporter.exportAll(to: outputDir)
            }
            NSApp.terminate(nil)
            return
        }

        terminateStaleInstancesIfNeeded()

        statusMenu.delegate = self
        applyAppearance(model.preferences.appearanceMode)
        setupMainMenu(for: model.lang)
        lastRenderedLanguage = model.lang

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(hideSettings),
            name: AppNotifications.hideSettings,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(openExtensions),
            name: AppNotifications.openExtensions,
            object: nil
        )

        let distCenter = DistributedNotificationCenter.default()
        distCenter.addObserver(
            self,
            selector: #selector(externalSettingsChanged),
            name: SettingsStore.notification,
            object: nil
        )
        distCenter.addObserver(
            self,
            selector: #selector(handleSyncRequest),
            name: SettingsStore.requestSyncNotification,
            object: nil
        )

        // Broadcast initial sync so FinderExtension picks up theme & language immediately
        SettingsStore.broadcastMenuSync(for: model.preferences)

        let launchedFromXcode = isLaunchedFromXcode()
        let launchedAtLogin = !launchedFromXcode && isLaunchedAsLoginItem()
        let launchedForURL = !launchedFromXcode && isLaunchedForURLEvent()
        let needsFirstTimeWelcome = !model.preferences.v1IntroductionShown

        let shouldOpenMainWindow = launchedFromXcode
            || needsFirstTimeWelcome
            || (!launchedAtLogin && !launchedForURL && pendingFolders.isEmpty)

        applyVisibility(model.preferences, forceRegularForVisibleWindow: shouldOpenMainWindow)

        prefsObserver = model.$preferences
            .receive(on: RunLoop.main)
            .sink { [weak self] prefs in
                guard let self else { return }
                self.applyAppearance(prefs.appearanceMode)
                self.applyVisibility(prefs, forceRegularForVisibleWindow: self.window?.isVisible == true)
                if self.lastRenderedLanguage != prefs.language {
                    self.lastRenderedLanguage = prefs.language
                    self.setupMainMenu(for: prefs.language)
                    self.updateWindowTitle()
                }
            }

        if shouldOpenMainWindow {
            showSetup()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
                self?.bringSettingsWindowToFront()
            }
        }

        if !pendingFolders.isEmpty {
            processNext()
        }

        // Silent GitHub release check if enabled
        updater.checkIfNeededOnLaunch(
            enabled: model.preferences.autoCheckUpdates,
            lang: model.lang
        )
    }

    /// Terminates any older headless background instance (e.g. previous app build with same bundle ID) so the new launch never clashes.
    private func terminateStaleInstancesIfNeeded() {
        guard let bundleID = Bundle.main.bundleIdentifier else { return }
        let currentPID = ProcessInfo.processInfo.processIdentifier
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            .filter { $0.processIdentifier != currentPID }

        for app in others {
            _ = app.terminate()
        }
    }

    private func isLaunchedFromXcode() -> Bool {
        let env = ProcessInfo.processInfo.environment
        return env["BS_XCODE_RUN"] == "1"
            || env["__XCODE_BUILT_PRODUCTS_DIR_PATHS"] != nil
            || env["XCODE_RUNNING_FOR_PREVIEWS"] != nil
            || env["DYLD_INSERT_LIBRARIES"]?.contains("libMainThreadChecker") == true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSetup()
        return true
    }

    func windowWillClose(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.applyVisibility(self.model.preferences, forceRegularForVisibleWindow: false)
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        model.reload()

        for url in urls {
            guard url.scheme == "local-newfile",
                  let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
                continue
            }

            var params: [String: String] = [:]
            for item in components.queryItems ?? [] {
                if let value = item.value {
                    params[item.name] = value
                }
            }

            if components.host == "settings" || params["action"] == "settings" {
                showSetup()
                continue
            }

            let folderPath = params["folder"] ?? NSHomeDirectory()
            let folderURL = URL(fileURLWithPath: folderPath, isDirectory: true)
            let templateID = params["template"]
            let action = params["action"] ?? "template"

            pendingFolders.append((folderURL, templateID, action))
        }

        processNext()
    }

    private func isLaunchedAsLoginItem() -> Bool {
        if ProcessInfo.processInfo.arguments.contains("--login") {
            return true
        }
        guard let event = NSAppleEventManager.shared().currentAppleEvent else {
            return false
        }
        if event.eventID == kAEOpenApplication,
           let propData = event.paramDescriptor(forKeyword: keyAEPropData),
           propData.enumCodeValue == keyAELaunchedAsLogInItem {
            return true
        }
        return false
    }

    private func isLaunchedForURLEvent() -> Bool {
        guard let event = NSAppleEventManager.shared().currentAppleEvent else {
            return false
        }
        return event.eventClass == AEEventClass(kInternetEventClass)
            && event.eventID == AEEventID(kAEGetURL)
    }

    private func applyAppearance(_ mode: AppAppearanceMode) {
        let desired = mode.nsAppearance
        if NSApp.appearance?.name != desired?.name {
            NSApp.appearance = desired
        }
        window?.appearance = desired
        statusMenu.appearance = desired
    }

    // MARK: - Main Application Menu

    private func setupMainMenu(for lang: AppLanguage) {
        let mainMenu = NSMenu()

        // App Menu
        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu()

        let aboutItem = NSMenuItem(
            title: lang.pick("\(AppMetadata.appName) Hakkında…", "About \(AppMetadata.appName)…"),
            action: #selector(openAboutFromMenu),
            keyEquivalent: ""
        )
        aboutItem.target = self
        appMenu.addItem(aboutItem)

        let updateItem = NSMenuItem(
            title: lang.pick("Güncellemeleri Denetle…", "Check for Updates…"),
            action: #selector(checkUpdatesFromMenu),
            keyEquivalent: ""
        )
        updateItem.target = self
        appMenu.addItem(updateItem)

        appMenu.addItem(.separator())

        let settingsItem = NSMenuItem(
            title: lang.pick("Ayarlar…", "Settings…"),
            action: #selector(openSettings),
            keyEquivalent: ","
        )
        settingsItem.target = self
        appMenu.addItem(settingsItem)

        appMenu.addItem(.separator())

        let githubItem = NSMenuItem(
            title: "GitHub (@BurakGeckin)…",
            action: #selector(openGitHubProfile),
            keyEquivalent: ""
        )
        githubItem.target = self
        appMenu.addItem(githubItem)

        appMenu.addItem(.separator())

        appMenu.addItem(
            withTitle: lang.pick("\(AppMetadata.appName)’dan Çık", "Quit \(AppMetadata.appName)"),
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        // File Menu
        let fileTitle = lang.pick("Dosya", "File")
        let fileMenuItem = NSMenuItem(title: fileTitle, action: nil, keyEquivalent: "")
        let fileMenu = NSMenu(title: fileTitle)
        let newFileItem = NSMenuItem(
            title: lang.pick("Yeni Dosya Oluştur…", "Create New File…"),
            action: #selector(createFromMenu),
            keyEquivalent: "n"
        )
        newFileItem.target = self
        fileMenu.addItem(newFileItem)
        fileMenu.addItem(
            withTitle: lang.pick("Pencereyi Kapat", "Close Window"),
            action: #selector(NSWindow.performClose(_:)),
            keyEquivalent: "w"
        )
        fileMenuItem.submenu = fileMenu
        mainMenu.addItem(fileMenuItem)

        // Edit Menu (Cmd+Z/X/C/V/A support)
        let editTitle = lang.pick("Düzen", "Edit")
        let editMenuItem = NSMenuItem(title: editTitle, action: nil, keyEquivalent: "")
        let editMenu = NSMenu(title: editTitle)
        editMenu.addItem(withTitle: lang.pick("Geri Al", "Undo"), action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: lang.pick("Kes", "Cut"), action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: lang.pick("Kopyala", "Copy"), action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: lang.pick("Yapıştır", "Paste"), action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: lang.pick("Tümünü Seç", "Select All"), action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)

        NSApp.mainMenu = mainMenu
    }

    // MARK: - Dock & Top Menu Bar Visibility

    private func applyVisibility(_ prefs: Preferences, forceRegularForVisibleWindow: Bool) {
        let shouldShowInDock = prefs.showDockIcon || forceRegularForVisibleWindow
        let desiredPolicy: NSApplication.ActivationPolicy = shouldShowInDock ? .regular : .accessory
        if NSApp.activationPolicy() != desiredPolicy {
            NSApp.setActivationPolicy(desiredPolicy)
        }

        if prefs.showMenuBarIcon {
            let item: NSStatusItem
            if let existing = statusItem {
                item = existing
            } else {
                let created = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
                created.menu = statusMenu
                created.isVisible = true
                statusItem = created
                item = created
            }
            configureStatusBarButton(item.button, style: prefs.menuBarIconStyle)
        } else if let existing = statusItem {
            NSStatusBar.system.removeStatusItem(existing)
            statusItem = nil
        }
    }

    private func configureStatusBarButton(_ button: NSStatusBarButton?, style: MenuBarIconStyle) {
        guard let button else { return }
        button.toolTip = "\(AppMetadata.appName) v\(AppMetadata.version)"

        let symbolConfig = NSImage.SymbolConfiguration(pointSize: 14, weight: .medium)
        let rawImage = NSImage(
            systemSymbolName: "doc.badge.plus",
            accessibilityDescription: AppMetadata.appName
        )
        let iconImage = rawImage?.withSymbolConfiguration(symbolConfig) ?? rawImage
        iconImage?.isTemplate = true

        switch style {
        case .iconOnly:
            if let iconImage {
                button.image = iconImage
                button.title = ""
                button.imagePosition = .imageOnly
            } else {
                button.image = nil
                button.title = "BS+"
            }

        case .iconAndBS:
            button.image = iconImage
            button.title = " BS"
            button.font = NSFont.systemFont(ofSize: 12, weight: .semibold)
            button.imagePosition = .imageLeading

        case .textBadge:
            button.image = nil
            button.title = "BS+"
            button.font = NSFont.systemFont(ofSize: 12.5, weight: .bold)
            button.imagePosition = .noImage
        }
    }

    // MARK: - Rich Themed Dynamic Status Bar Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        guard menu === statusMenu else { return }
        menu.removeAllItems()

        let prefs = model.preferences
        let lang = prefs.language
        let theme = prefs.colorTheme
        let isDark = MenuIconRenderer.isSystemOrMenuDark(for: prefs.appearanceMode)
        let accentNS = theme.menuIconNSColor(for: nil, isDarkMenu: isDark)
        let isFinderReady = FIFinderSyncController.isExtensionEnabled

        // Custom High-Contrast Header View (never dim disabled black/gray text)
        let headerItem = NSMenuItem()
        headerItem.view = buildThemedMenuHeaderView(
            isFinderReady: isFinderReady,
            lang: lang,
            accentColor: accentNS
        )
        menu.addItem(headerItem)

        if !isFinderReady {
            let enableItem = NSMenuItem(
                title: lang.pick("Finder Eklentisini Etkinleştir…", "Enable Finder Extension…"),
                action: #selector(openExtensions),
                keyEquivalent: ""
            )
            enableItem.target = self
            enableItem.image = MenuIconRenderer.renderedSymbol(
                "exclamationmark.triangle.fill",
                color: .systemOrange
            )
            menu.addItem(enableItem)
        }

        if let release = updater.state.availableRelease {
            let updateNowItem = NSMenuItem(
                title: lang.pick(
                    "Yeni Güncelleme Mevcut: v\(release.version)…",
                    "Update Available: v\(release.version)…"
                ),
                action: #selector(openAvailableUpdateFromMenu),
                keyEquivalent: ""
            )
            updateNowItem.target = self
            updateNowItem.image = MenuIconRenderer.renderedSymbol(
                "arrow.down.circle.fill",
                color: .systemGreen
            )
            menu.addItem(updateNowItem)
        }

        menu.addItem(.separator())

        // Quick Create Submenu with all enabled templates
        let enabledTemplates = prefs.templates.filter(\.enabled)
        if !enabledTemplates.isEmpty {
            let quickTitle = lang.pick("Şablondan Yeni Dosya", "New File from Template")
            let quickParent = NSMenuItem(title: quickTitle, action: nil, keyEquivalent: "")
            quickParent.image = MenuIconRenderer.renderedSymbol("sparkles.rectangle.stack", color: accentNS)
            let quickSubmenu = NSMenu(title: quickTitle)
            quickSubmenu.appearance = prefs.appearanceMode.nsAppearance

            for template in enabledTemplates {
                let ext = template.cleanExtension
                let label = ext.isEmpty ? template.title : "\(template.title)  (.\(ext))"
                let item = NSMenuItem(
                    title: label,
                    action: #selector(createFromMenuTemplate(_:)),
                    keyEquivalent: ""
                )
                item.target = self
                item.representedObject = template.id
                let itemColor = theme.menuIconNSColor(for: template, isDarkMenu: isDark)
                item.image = MenuIconRenderer.renderedSymbol(template.symbolName, color: itemColor)
                quickSubmenu.addItem(item)
            }

            quickParent.submenu = quickSubmenu
            menu.addItem(quickParent)
        }

        let createBlankItem = NSMenuItem(
            title: lang.pick("Yeni Dosya Oluştur…", "Create New File…"),
            action: #selector(createFromMenu),
            keyEquivalent: "n"
        )
        createBlankItem.target = self
        createBlankItem.image = MenuIconRenderer.renderedSymbol("doc.badge.plus", color: accentNS)
        menu.addItem(createBlankItem)

        if prefs.clipboardActions {
            menu.addItem(.separator())

            let clipTextItem = NSMenuItem(
                title: lang.pick("Kopyalanan Metni Kaydet…", "Save Copied Text…"),
                action: #selector(saveClipboardTextFromMenu),
                keyEquivalent: ""
            )
            clipTextItem.target = self
            clipTextItem.image = MenuIconRenderer.renderedSymbol("doc.on.clipboard", color: accentNS)
            menu.addItem(clipTextItem)

            let clipImageItem = NSMenuItem(
                title: lang.pick("Kopyalanan Görseli Kaydet…", "Save Copied Image…"),
                action: #selector(saveClipboardImageFromMenu),
                keyEquivalent: ""
            )
            clipImageItem.target = self
            clipImageItem.image = MenuIconRenderer.renderedSymbol("photo", color: accentNS)
            menu.addItem(clipImageItem)
        }

        menu.addItem(.separator())

        // Quick Language Switcher in Menu Bar
        let langParentTitle = lang.pick("Dil", "Language")
        let langParent = NSMenuItem(title: langParentTitle, action: nil, keyEquivalent: "")
        langParent.image = MenuIconRenderer.renderedSymbol("globe", color: accentNS)
        let langSubmenu = NSMenu(title: langParentTitle)
        langSubmenu.appearance = prefs.appearanceMode.nsAppearance
        for option in AppLanguage.allCases {
            let item = NSMenuItem(
                title: option.fullDisplayName(in: lang),
                action: #selector(selectLanguageFromMenu(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = option.rawValue
            item.state = (prefs.language == option) ? .on : .off
            langSubmenu.addItem(item)
        }
        langParent.submenu = langSubmenu
        menu.addItem(langParent)

        let checkUpdatesItem = NSMenuItem(
            title: lang.pick("Güncellemeleri Denetle…", "Check for Updates…"),
            action: #selector(checkUpdatesFromMenu),
            keyEquivalent: ""
        )
        checkUpdatesItem.target = self
        checkUpdatesItem.image = MenuIconRenderer.renderedSymbol("arrow.triangle.2.circlepath", color: accentNS)
        menu.addItem(checkUpdatesItem)

        let aboutItem = NSMenuItem(
            title: lang.pick("Hakkında ve İletişim…", "About & Contact…"),
            action: #selector(openAboutFromMenu),
            keyEquivalent: ""
        )
        aboutItem.target = self
        aboutItem.image = MenuIconRenderer.renderedSymbol("info.circle", color: accentNS)
        menu.addItem(aboutItem)

        let settingsItem = NSMenuItem(
            title: lang.pick("Ayarlar…", "Settings…"),
            action: #selector(openSettings),
            keyEquivalent: ","
        )
        settingsItem.target = self
        settingsItem.image = MenuIconRenderer.renderedSymbol("slider.horizontal.3", color: accentNS)
        menu.addItem(settingsItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(
            title: lang.pick("\(AppMetadata.appName)’dan Çık", "Quit \(AppMetadata.appName)"),
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        quitItem.image = MenuIconRenderer.renderedSymbol(
            "power",
            color: isDark
                ? NSColor(srgbRed: 1.0, green: 0.45, blue: 0.45, alpha: 1.0)
                : NSColor(srgbRed: 0.85, green: 0.22, blue: 0.22, alpha: 1.0)
        )
        menu.addItem(quitItem)
    }

    private func buildThemedMenuHeaderView(
        isFinderReady: Bool,
        lang: AppLanguage,
        accentColor: NSColor
    ) -> NSView {
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 256, height: 48))

        let titleField = NSTextField(labelWithString: "\(AppMetadata.appName)  v\(AppMetadata.version)")
        titleField.font = NSFont.systemFont(ofSize: 13, weight: .bold)
        titleField.textColor = .labelColor
        titleField.frame = NSRect(x: 14, y: 24, width: 228, height: 18)
        container.addSubview(titleField)

        let dot = NSView(frame: NSRect(x: 15, y: 9, width: 7, height: 7))
        dot.wantsLayer = true
        dot.layer?.cornerRadius = 3.5
        dot.layer?.backgroundColor = (isFinderReady ? NSColor.systemGreen : NSColor.systemOrange).cgColor
        container.addSubview(dot)

        let statusText = isFinderReady
            ? lang.pick("Finder eklentisi hazır", "Finder extension ready")
            : lang.pick("Finder onayı bekleniyor", "Finder approval needed")
        let subField = NSTextField(labelWithString: statusText)
        subField.font = NSFont.systemFont(ofSize: 11, weight: .medium)
        subField.textColor = isFinderReady ? accentColor : .systemOrange
        subField.frame = NSRect(x: 27, y: 5, width: 215, height: 15)
        container.addSubview(subField)

        return container
    }

    // MARK: - Window Management

    private func updateWindowTitle() {
        let lang = model.lang
        window?.title = "\(AppMetadata.appName) v\(AppMetadata.version) — \(lang.pick("Ayarlar", "Settings"))"
    }

    private func activateApplicationInForeground() {
        if NSApp.activationPolicy() != .regular {
            NSApp.setActivationPolicy(.regular)
        }
        if #available(macOS 14.0, *) {
            NSApp.activate()
        }
        NSApp.activate(ignoringOtherApps: true)
        NSRunningApplication.current.activate(options: [.activateAllWindows])
    }

    private func bringSettingsWindowToFront() {
        guard let window else { return }
        activateApplicationInForeground()
        window.deminiaturize(nil)
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
    }

    private func showSetup() {
        activateApplicationInForeground()

        if window != nil {
            updateWindowTitle()
            bringSettingsWindowToFront()
            return
        }

        let newWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 980, height: 700),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        newWindow.appearance = model.preferences.appearanceMode.nsAppearance
        newWindow.minSize = NSSize(width: 880, height: 620)
        newWindow.isReleasedWhenClosed = false
        newWindow.delegate = self
        newWindow.contentView = NSHostingView(
            rootView: RootWindowView(model: model, updater: updater)
        )
        newWindow.center()
        self.window = newWindow
        updateWindowTitle()
        bringSettingsWindowToFront()
    }

    @objc private func hideSettings() {
        window?.orderOut(nil)
        applyVisibility(model.preferences, forceRegularForVisibleWindow: false)
    }

    @objc private func openSettings() {
        showSetup()
    }

    @objc private func openAboutFromMenu() {
        showSetup()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
            NotificationCenter.default.post(
                name: AppNotifications.selectSettingsTab,
                object: nil,
                userInfo: ["tab": SettingsTab.about.rawValue]
            )
        }
    }

    @objc private func checkUpdatesFromMenu() {
        showSetup()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) { [weak self] in
            guard let self else { return }
            NotificationCenter.default.post(
                name: AppNotifications.selectSettingsTab,
                object: nil,
                userInfo: ["tab": SettingsTab.about.rawValue]
            )
            self.updater.checkForUpdates(userInitiated: true, lang: self.model.lang)
        }
    }

    @objc private func openAvailableUpdateFromMenu() {
        if let release = updater.state.availableRelease {
            updater.openUpdate(release)
        } else {
            checkUpdatesFromMenu()
        }
    }

    @objc private func openGitHubProfile() {
        NSWorkspace.shared.open(AppMetadata.githubProfileURL)
    }

    @objc private func selectLanguageFromMenu(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let chosen = AppLanguage(rawValue: raw) else {
            return
        }
        model.setLanguage(chosen)
    }

    @objc private func openExtensions() {
        FIFinderSyncController.showExtensionManagementInterface()
    }

    @objc private func externalSettingsChanged() {
        DispatchQueue.main.async { [weak self] in
            self?.model.reload()
        }
    }

    @objc private func handleSyncRequest() {
        SettingsStore.broadcastMenuSync(for: model.preferences)
    }

    private var defaultDesktopURL: URL {
        FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
    }

    @objc private func createFromMenu() {
        activateApplicationInForeground()
        let lang = model.lang

        let openPanel = NSOpenPanel()
        openPanel.appearance = model.preferences.appearanceMode.nsAppearance
        openPanel.title = lang.pick("Nereye kaydetmek istersiniz?", "Where would you like to save?")
        openPanel.prompt = lang.pick("Bu Klasörü Kullan", "Use This Folder")
        openPanel.canChooseFiles = false
        openPanel.canChooseDirectories = true
        openPanel.canCreateDirectories = true

        if openPanel.runModal() == .OK, let folderURL = openPanel.url {
            pendingFolders.append((folderURL, nil, "template"))
            processNext()
        } else {
            applyVisibility(model.preferences, forceRegularForVisibleWindow: window?.isVisible == true)
        }
    }

    @objc private func createFromMenuTemplate(_ sender: NSMenuItem) {
        let templateID = sender.representedObject as? String
        pendingFolders.append((defaultDesktopURL, templateID, "template"))
        processNext()
    }

    @objc private func saveClipboardTextFromMenu() {
        pendingFolders.append((defaultDesktopURL, nil, "clipboard-text"))
        processNext()
    }

    @objc private func saveClipboardImageFromMenu() {
        pendingFolders.append((defaultDesktopURL, nil, "clipboard-image"))
        processNext()
    }

    // MARK: - File Creation Flow

    private func processNext() {
        guard NSApp.isRunning, !presenting, !pendingFolders.isEmpty else {
            return
        }

        presenting = true
        let (folderURL, templateID, action) = pendingFolders.removeFirst()
        let prefs = model.preferences
        let lang = prefs.language

        let now = Date()
        let uuid = UUID().uuidString

        var activeTemplate: FileTemplate?
        if let templateID {
            activeTemplate = prefs.templates.first(where: { $0.id == templateID })
        }

        if action == "clipboard-text" {
            guard let text = NSPasteboard.general.string(forType: .string), !text.isEmpty else {
                showAlert(
                    title: lang.pick("Kaydedilecek içerik bulunamadı", "No Copied Text Found"),
                    message: lang.pick(
                        "Önce kaydetmek istediğiniz metni kopyalayın, ardından bu seçeneği tekrar kullanın.",
                        "Copy some text to the clipboard first, then try this option again."
                    )
                )
                presenting = false
                processNext()
                return
            }
            let clipTitle = lang.pick("Panodan Metin", "Clipboard Text")
            activeTemplate = FileTemplate(
                title: clipTitle,
                prefix: clipTitle,
                suffix: "txt",
                executable: false,
                content: Data(text.utf8)
            )
        } else if action == "clipboard-image" {
            guard let pngData = readClipboardPNGData() else {
                showAlert(
                    title: lang.pick("Kaydedilecek içerik bulunamadı", "No Copied Image Found"),
                    message: lang.pick(
                        "Önce bir görsel kopyalayın, ardından bu seçeneği tekrar kullanın.",
                        "Copy an image to the clipboard first, then try this option again."
                    )
                )
                presenting = false
                processNext()
                return
            }
            let clipImgTitle = lang.pick("Panodan Görsel", "Clipboard Image")
            activeTemplate = FileTemplate(
                title: clipImgTitle,
                prefix: clipImgTitle,
                suffix: "png",
                executable: false,
                content: pngData
            )
        }

        activateApplicationInForeground()

        let savePanel = NSSavePanel()
        savePanel.appearance = prefs.appearanceMode.nsAppearance
        savePanel.title = activeTemplate.map {
            lang.pick("\($0.title) Oluştur", "Create \($0.title)")
        } ?? lang.pick("Dosya Oluştur", "Create File")
        savePanel.prompt = lang.pick("Oluştur", "Create")
        savePanel.message = prefs.expandVariables
            ? lang.pick(
                "Dosyanıza bir ad verin (ör. Not-{{date}} yazabilirsiniz) ve klasörü seçin.",
                "Choose a name (you can also use tokens like Note-{{date}}) and destination folder."
            )
            : lang.pick(
                "Dosyanıza bir ad verin ve kaydedileceği klasörü seçin.",
                "Choose a name and destination folder for your new file."
            )
        savePanel.nameFieldLabel = lang.pick("Dosya adı:", "File Name:")
        savePanel.directoryURL = folderURL
        savePanel.canCreateDirectories = true
        savePanel.isExtensionHidden = false

        let fallbackPrefix = lang.pick("Yeni Dosya", "New File")
        let rawPrefix: String
        let rawSuffix: String
        if let activeTemplate {
            let trimmedPrefix = activeTemplate.prefix.trimmingCharacters(in: .whitespacesAndNewlines)
            rawPrefix = trimmedPrefix.isEmpty ? fallbackPrefix : trimmedPrefix
            rawSuffix = activeTemplate.suffix
        } else {
            rawPrefix = fallbackPrefix
            rawSuffix = "txt"
        }

        let cleanSuffix = rawSuffix.trimmingCharacters(in: CharacterSet(charactersIn: ". \t\n"))
        let expandedPrefix = prefs.expandVariables
            ? TemplateVariables.expand(rawPrefix, date: now, uuid: uuid)
            : rawPrefix

        let suggestedFileName = cleanSuffix.isEmpty
            ? expandedPrefix
            : "\(expandedPrefix).\(cleanSuffix)"
        savePanel.nameFieldStringValue = suggestedFileName

        let shouldExpandContent = prefs.expandVariables && action == "template"
        let nonOverwritingGuard = NonOverwritingSavePanelDelegate(
            lang: lang,
            expandVariables: prefs.expandVariables,
            date: now,
            uuid: uuid
        )
        savePanel.delegate = nonOverwritingGuard

        savePanel.begin { [weak self] response in
            _ = nonOverwritingGuard
            guard let self else { return }

            if response == .OK, let rawTargetURL = savePanel.url {
                let finalTargetURL = Self.resolvedTargetURL(
                    from: rawTargetURL,
                    expandVariables: prefs.expandVariables,
                    date: now,
                    uuid: uuid
                )
                self.writeCreatedFile(
                    at: finalTargetURL,
                    template: activeTemplate,
                    suffix: finalTargetURL.pathExtension.isEmpty ? cleanSuffix : finalTargetURL.pathExtension,
                    expandContent: shouldExpandContent,
                    date: now,
                    uuid: uuid
                )
            }

            self.presenting = false
            if self.pendingFolders.isEmpty {
                self.applyVisibility(self.model.preferences, forceRegularForVisibleWindow: self.window?.isVisible == true)
            }
            self.processNext()
        }
    }

    fileprivate static func resolvedTargetURL(
        from url: URL,
        expandVariables: Bool,
        date: Date,
        uuid: String
    ) -> URL {
        guard expandVariables else { return url }
        let rawName = url.lastPathComponent
        let expandedName = TemplateVariables.expand(rawName, filename: rawName, date: date, uuid: uuid)
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !expandedName.isEmpty, expandedName != rawName else {
            return url
        }
        return url.deletingLastPathComponent().appendingPathComponent(expandedName, isDirectory: false)
    }

    private func writeCreatedFile(
        at targetURL: URL,
        template: FileTemplate?,
        suffix: String,
        expandContent: Bool,
        date: Date,
        uuid: String
    ) {
        let lang = model.lang

        if FileManager.default.fileExists(atPath: targetURL.path) {
            showAlert(
                title: lang.pick("Dosya oluşturulamadı", "Could Not Create File"),
                message: lang.pick(
                    "Bu klasörde aynı adlı bir dosya var. Farklı bir adla tekrar deneyin.",
                    "A file with the same name already exists in this folder. Please choose a different name."
                )
            )
            return
        }

        let rawContent = template?.content ?? Data()
        let finalData = TemplateVariables.content(
            rawContent,
            suffix: suffix,
            filename: targetURL.lastPathComponent,
            enabled: expandContent,
            date: date,
            uuid: uuid
        )

        do {
            try finalData.write(to: targetURL, options: .withoutOverwriting)

            if template?.executable == true {
                try? FileManager.default.setAttributes(
                    [.posixPermissions: NSNumber(value: Int16(0o755))],
                    ofItemAtPath: targetURL.path
                )
            }

            let prefs = model.preferences
            if prefs.reveal {
                NSWorkspace.shared.activateFileViewerSelecting([targetURL])
            }
            if prefs.openAfterCreation {
                NSWorkspace.shared.open(targetURL)
            }
        } catch let error as CocoaError where error.code == .fileWriteFileExists {
            showAlert(
                title: lang.pick("Dosya oluşturulamadı", "Could Not Create File"),
                message: lang.pick(
                    "Bu klasörde aynı adlı bir dosya var. Farklı bir adla tekrar deneyin.",
                    "A file with the same name already exists in this folder. Please choose a different name."
                )
            )
        } catch {
            showAlert(
                title: lang.pick("Dosya oluşturulamadı", "Could Not Create File"),
                message: lang.pick(
                    "Dosyayı başka bir klasöre kaydetmeyi deneyin. (\(error.localizedDescription))",
                    "Try saving the file to another folder. (\(error.localizedDescription))"
                )
            )
        }
    }

    private func readClipboardPNGData() -> Data? {
        let pb = NSPasteboard.general
        if let png = pb.data(forType: .png), !png.isEmpty {
            return png
        }
        if let tiff = pb.data(forType: .tiff),
           let bitmap = NSBitmapImageRep(data: tiff),
           let png = bitmap.representation(using: .png, properties: [:]) {
            return png
        }
        if let image = NSImage(pasteboard: pb),
           let tiff = image.tiffRepresentation,
           let bitmap = NSBitmapImageRep(data: tiff),
           let png = bitmap.representation(using: .png, properties: [:]) {
            return png
        }
        return nil
    }

    private func showAlert(title: String, message: String) {
        activateApplicationInForeground()
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.runModal()
    }
}

private final class NonOverwritingSavePanelDelegate: NSObject, NSOpenSavePanelDelegate {
    private let lang: AppLanguage
    private let expandVariables: Bool
    private let date: Date
    private let uuid: String

    init(lang: AppLanguage, expandVariables: Bool, date: Date, uuid: String) {
        self.lang = lang
        self.expandVariables = expandVariables
        self.date = date
        self.uuid = uuid
    }

    func panel(_ sender: Any, validate url: URL) throws {
        let finalURL = AppDelegate.resolvedTargetURL(
            from: url,
            expandVariables: expandVariables,
            date: date,
            uuid: uuid
        )
        if FileManager.default.fileExists(atPath: finalURL.path) {
            throw NSError(
                domain: NSCocoaErrorDomain,
                code: NSFileWriteFileExistsError,
                userInfo: [
                    NSLocalizedDescriptionKey: lang.pick(
                        "Bu klasörde aynı adlı bir dosya var. Farklı bir adla tekrar deneyin.",
                        "A file with the same name already exists in this folder. Please choose a different name."
                    )
                ]
            )
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
