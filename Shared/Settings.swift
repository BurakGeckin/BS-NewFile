import Combine
import Foundation

struct FileTemplate: Identifiable, Codable, Equatable {
    var id: String = UUID().uuidString
    var enabled: Bool = true
    var title: String
    var prefix: String
    var suffix: String
    var executable: Bool = false
    var content: Data = Data()

    private static let textEditableExtensions: Set<String> = [
        "txt", "md", "markdown", "json", "html", "htm", "py", "sh", "zsh", "bash",
        "csv", "xml", "yaml", "yml", "js", "ts", "jsx", "tsx", "css",
        "scss", "swift", "sql", "log", "rb", "pl", "ini", "toml", "env",
        "c", "cpp", "h", "hpp", "java", "kt", "go", "rs", "php"
    ]

    private static let binaryExtensions: Set<String> = [
        "docx", "xlsx", "pptx", "pdf", "rtf", "png", "jpg", "jpeg", "gif", "webp", "zip"
    ]

    var cleanExtension: String {
        suffix
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "."))
            .lowercased()
    }

    var supportsTextEditing: Bool {
        if id.hasPrefix("builtin.word") || id.hasPrefix("builtin.excel") || id.hasPrefix("builtin.pdf") {
            return false
        }
        let ext = cleanExtension
        if Self.binaryExtensions.contains(ext) {
            return false
        }
        if Self.textEditableExtensions.contains(ext) {
            return true
        }
        if content.isEmpty {
            return true
        }
        return String(data: content, encoding: .utf8) != nil
    }

    var symbolName: String {
        if id == "builtin.word" || cleanExtension == "docx" || cleanExtension == "doc" {
            return "doc.richtext.fill"
        }
        if id == "builtin.excel" || cleanExtension == "xlsx" || cleanExtension == "xls" || cleanExtension == "csv" {
            return "tablecells.fill"
        }
        if id == "builtin.pdf" || cleanExtension == "pdf" {
            return "doc.viewfinder"
        }

        switch cleanExtension {
        case "txt", "log":
            return "doc.text"
        case "md", "markdown":
            return "text.badge.checkmark"
        case "json", "yaml", "yml", "toml", "xml", "plist", "ini", "env":
            return "curlybraces"
        case "html", "htm", "css", "scss":
            return "globe"
        case "sh", "zsh", "bash":
            return "terminal"
        case "py", "swift", "js", "ts", "jsx", "tsx", "c", "cpp", "h", "hpp", "java", "kt", "go", "rs", "php", "rb", "pl", "sql":
            return "chevron.left.forwardslash.chevron.right"
        case "rtf":
            return "doc.richtext"
        case "png", "jpg", "jpeg", "gif", "webp", "svg":
            return "photo"
        default:
            return executable ? "terminal" : "doc.badge.plus"
        }
    }
}

struct Preferences: Codable, Equatable {
    var templates: [FileTemplate]
    var folders: [String]
    var reveal: Bool
    var openAfterCreation: Bool
    var menuTitle: String
    var expandVariables: Bool
    var clipboardActions: Bool
    var showMenuBarIcon: Bool
    var menuBarIconStyle: MenuBarIconStyle
    var showDockIcon: Bool
    var language: AppLanguage
    var appearanceMode: AppAppearanceMode
    var colorTheme: AppColorTheme
    var autoCheckUpdates: Bool
    var documentTemplatesVersion: Int
    var v1VisibilityVersion: Int
    var v1IntroductionShown: Bool

    static let currentDocumentTemplatesVersion = 1
    static let currentV1VisibilityVersion = 1

    init(
        templates: [FileTemplate]? = nil,
        folders: [String] = ["/Users", "/Volumes"],
        reveal: Bool = true,
        openAfterCreation: Bool = false,
        menuTitle: String? = nil,
        expandVariables: Bool = true,
        clipboardActions: Bool = true,
        showMenuBarIcon: Bool = true,
        menuBarIconStyle: MenuBarIconStyle = .iconOnly,
        showDockIcon: Bool = true,
        language: AppLanguage = .system,
        appearanceMode: AppAppearanceMode = .system,
        colorTheme: AppColorTheme = .multicolor,
        autoCheckUpdates: Bool = true,
        documentTemplatesVersion: Int = Self.currentDocumentTemplatesVersion,
        v1VisibilityVersion: Int = Self.currentV1VisibilityVersion,
        v1IntroductionShown: Bool = false
    ) {
        self.language = language
        self.templates = templates ?? Self.defaultTemplates(for: language)
        self.folders = folders
        self.reveal = reveal
        self.openAfterCreation = openAfterCreation
        self.menuTitle = menuTitle ?? language.pick("Yeni Dosya", "New File")
        self.expandVariables = expandVariables
        self.clipboardActions = clipboardActions
        self.showMenuBarIcon = showMenuBarIcon
        self.menuBarIconStyle = menuBarIconStyle
        self.showDockIcon = showDockIcon
        self.appearanceMode = appearanceMode
        self.colorTheme = colorTheme
        self.autoCheckUpdates = autoCheckUpdates
        self.documentTemplatesVersion = documentTemplatesVersion
        self.v1VisibilityVersion = v1VisibilityVersion
        self.v1IntroductionShown = v1IntroductionShown
    }

    enum CodingKeys: String, CodingKey {
        case templates
        case folders
        case reveal
        case openAfterCreation
        case menuTitle
        case expandVariables
        case clipboardActions
        case showMenuBarIcon
        case menuBarIconStyle
        case showDockIcon
        case language
        case appearanceMode
        case colorTheme
        case autoCheckUpdates
        case documentTemplatesVersion
        case v1VisibilityVersion
        case v1IntroductionShown
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedLanguage = try container.decodeIfPresent(AppLanguage.self, forKey: .language) ?? .system
        self.language = decodedLanguage

        var loadedTemplates = try container.decodeIfPresent([FileTemplate].self, forKey: .templates)
            ?? Self.defaultTemplates(for: decodedLanguage)
        let loadedVersion = try container.decodeIfPresent(Int.self, forKey: .documentTemplatesVersion) ?? 0

        if loadedVersion < Self.currentDocumentTemplatesVersion {
            let existingIDs = Set(loadedTemplates.map(\.id))
            for docTemplate in Self.documentTemplates(for: decodedLanguage) where !existingIDs.contains(docTemplate.id) {
                loadedTemplates.append(docTemplate)
            }
        }

        let loadedV1Vis = try container.decodeIfPresent(Int.self, forKey: .v1VisibilityVersion) ?? 0
        var decodedMenuBar = try container.decodeIfPresent(Bool.self, forKey: .showMenuBarIcon) ?? true
        var decodedDock = try container.decodeIfPresent(Bool.self, forKey: .showDockIcon) ?? true

        if loadedV1Vis < Self.currentV1VisibilityVersion {
            decodedMenuBar = true
            decodedDock = true
        }

        self.templates = loadedTemplates
        self.folders = try container.decodeIfPresent([String].self, forKey: .folders) ?? ["/Users", "/Volumes"]
        self.reveal = try container.decodeIfPresent(Bool.self, forKey: .reveal) ?? true
        self.openAfterCreation = try container.decodeIfPresent(Bool.self, forKey: .openAfterCreation) ?? false
        self.menuTitle = try container.decodeIfPresent(String.self, forKey: .menuTitle)
            ?? decodedLanguage.pick("Yeni Dosya", "New File")
        self.expandVariables = try container.decodeIfPresent(Bool.self, forKey: .expandVariables) ?? true
        self.clipboardActions = try container.decodeIfPresent(Bool.self, forKey: .clipboardActions) ?? true
        self.showMenuBarIcon = decodedMenuBar
        self.menuBarIconStyle = try container.decodeIfPresent(MenuBarIconStyle.self, forKey: .menuBarIconStyle) ?? .iconOnly
        self.showDockIcon = decodedDock
        self.appearanceMode = try container.decodeIfPresent(AppAppearanceMode.self, forKey: .appearanceMode) ?? .system
        self.colorTheme = try container.decodeIfPresent(AppColorTheme.self, forKey: .colorTheme) ?? .multicolor
        self.autoCheckUpdates = try container.decodeIfPresent(Bool.self, forKey: .autoCheckUpdates) ?? true
        self.documentTemplatesVersion = max(loadedVersion, Self.currentDocumentTemplatesVersion)
        self.v1VisibilityVersion = Self.currentV1VisibilityVersion
        self.v1IntroductionShown = try container.decodeIfPresent(Bool.self, forKey: .v1IntroductionShown) ?? false

        BuiltinTemplateLocalization.localizeDefaults(in: &self, to: decodedLanguage)
    }

    /// Lightweight copy without heavy binary template payloads for cross-process notification sync.
    var lightweightForMenuSync: Preferences {
        var copy = self
        copy.templates = templates.map { item in
            var light = item
            light.content = Data()
            return light
        }
        return copy
    }

    static func defaultTemplates(for lang: AppLanguage = .system) -> [FileTemplate] {
        var list: [FileTemplate] = [
            FileTemplate(
                id: "builtin.txt",
                enabled: true,
                title: lang.pick("Metin Dosyası", "Text Document"),
                prefix: lang.pick("Yeni Dosya", "New File"),
                suffix: "txt",
                executable: false,
                content: Data()
            ),
            FileTemplate(
                id: "builtin.markdown",
                enabled: true,
                title: "Markdown",
                prefix: "README",
                suffix: "md",
                executable: false,
                content: Data(lang.pick("# Yeni Belge\n", "# New Document\n").utf8)
            ),
            FileTemplate(
                id: "builtin.json",
                enabled: true,
                title: "JSON",
                prefix: lang.pick("veri", "data"),
                suffix: "json",
                executable: false,
                content: Data("{}\n".utf8)
            ),
            FileTemplate(
                id: "builtin.html",
                enabled: false,
                title: "HTML",
                prefix: "index",
                suffix: "html",
                executable: false,
                content: Data(
                    lang.pick(
                        "<!doctype html>\n<html lang=\"tr\"><head><meta charset=\"utf-8\"><title>Yeni Sayfa</title></head><body></body></html>\n",
                        "<!doctype html>\n<html lang=\"en\"><head><meta charset=\"utf-8\"><title>New Page</title></head><body></body></html>\n"
                    ).utf8
                )
            ),
            FileTemplate(
                id: "builtin.python",
                enabled: false,
                title: "Python",
                prefix: "script",
                suffix: "py",
                executable: false,
                content: Data()
            ),
            FileTemplate(
                id: "builtin.shell",
                enabled: false,
                title: lang.pick("Shell Betiği", "Shell Script"),
                prefix: "script",
                suffix: "sh",
                executable: true,
                content: Data("#!/bin/zsh\n".utf8)
            ),
            FileTemplate(
                id: "builtin.rtf",
                enabled: false,
                title: lang.pick("Zengin Metin", "Rich Text"),
                prefix: lang.pick("Yeni Belge", "New Document"),
                suffix: "rtf",
                executable: false,
                content: Data("{\\rtf1\\ansi }".utf8)
            )
        ]
        list.append(contentsOf: documentTemplates(for: lang))
        return list
    }

    static func documentTemplates(for lang: AppLanguage = .system) -> [FileTemplate] {
        [
            FileTemplate(
                id: "builtin.word",
                enabled: true,
                title: lang.pick("Word Belgesi", "Word Document"),
                prefix: lang.pick("Yeni Word Belgesi", "New Word Document"),
                suffix: "docx",
                executable: false,
                content: loadBundledTemplate(named: "BlankWord", ext: "docx")
            ),
            FileTemplate(
                id: "builtin.excel",
                enabled: true,
                title: lang.pick("Excel Çalışma Kitabı", "Excel Workbook"),
                prefix: lang.pick("Yeni Excel Belgesi", "New Excel Workbook"),
                suffix: "xlsx",
                executable: false,
                content: loadBundledTemplate(named: "BlankExcel", ext: "xlsx")
            ),
            FileTemplate(
                id: "builtin.pdf",
                enabled: true,
                title: lang.pick("PDF Belgesi", "PDF Document"),
                prefix: lang.pick("Yeni PDF Belgesi", "New PDF Document"),
                suffix: "pdf",
                executable: false,
                content: loadBundledTemplate(named: "BlankPDF", ext: "pdf")
            )
        ]
    }

    private static func loadBundledTemplate(named name: String, ext: String) -> Data {
        if let url = Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "Templates"),
           let data = try? Data(contentsOf: url) {
            return data
        }
        if let url = Bundle.main.url(forResource: name, withExtension: ext),
           let data = try? Data(contentsOf: url) {
            return data
        }
        return Data()
    }
}

enum TemplateVariables {
    static func expand(
        _ input: String,
        filename: String = "",
        date: Date = Date(),
        uuid: String = UUID().uuidString
    ) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")

        formatter.dateFormat = "yyyy-MM-dd"
        let dateString = formatter.string(from: date)

        formatter.dateFormat = "HH-mm-ss"
        let timeString = formatter.string(from: date)

        let yearString = String(Calendar.current.component(.year, from: date))

        let userName = NSUserName()
        let replacements: [(token: String, value: String)] = [
            ("{{date}}", dateString),
            ("{{tarih}}", dateString),
            ("{{time}}", timeString),
            ("{{saat}}", timeString),
            ("{{year}}", yearString),
            ("{{yıl}}", yearString),
            ("{{yil}}", yearString),
            ("{{user}}", userName),
            ("{{kullanıcı}}", userName),
            ("{{kullanici}}", userName),
            ("{{uuid}}", uuid),
            ("{{filename}}", filename),
            ("{{dosyaadı}}", filename),
            ("{{dosyaadi}}", filename)
        ]

        var output = input
        for item in replacements {
            output = output.replacingOccurrences(of: item.token, with: item.value, options: .caseInsensitive)
        }
        return output
    }

    static func content(
        _ rawData: Data,
        suffix: String,
        filename: String,
        enabled: Bool,
        date: Date = Date(),
        uuid: String = UUID().uuidString
    ) -> Data {
        guard enabled, !rawData.isEmpty else {
            return rawData
        }

        let probe = FileTemplate(title: "", prefix: "", suffix: suffix, content: rawData)
        guard probe.supportsTextEditing,
              let text = String(data: rawData, encoding: .utf8) else {
            return rawData
        }

        let expanded = expand(text, filename: filename, date: date, uuid: uuid)
        return Data(expanded.utf8)
    }
}

enum SettingsStore {
    static let notification = Notification.Name("local.burak.NewFile.settingsChanged")
    static let requestSyncNotification = Notification.Name("local.burak.NewFile.requestSettingsSync")
    static let syncPayloadKey = "menuSyncPayload"

    static var groupID: String {
        let rawTeam = (Bundle.main.object(forInfoDictionaryKey: "NewFileTeam") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !rawTeam.isEmpty && !rawTeam.contains("$(") {
            return "\(rawTeam).local.NewFile"
        }
        return "local.NewFile"
    }

    /// Shared App Group file URL when signed with a valid Apple Development Team ID.
    private static var appGroupFileURL: URL? {
        let fm = FileManager.default
        let gid = groupID
        guard gid != "local.NewFile",
              let groupContainer = fm.containerURL(forSecurityApplicationGroupIdentifier: gid) else {
            return nil
        }
        if (try? fm.createDirectory(at: groupContainer, withIntermediateDirectories: true)) != nil {
            return groupContainer.appendingPathComponent("settings.json")
        }
        return nil
    }

    /// Process-local Application Support URL (always writable with zero TCC prompts in both sandboxed & unsandboxed runs).
    private static var localAppSupportFileURL: URL? {
        guard let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        return appSupport
            .appendingPathComponent("BSNewFile", isDirectory: true)
            .appendingPathComponent("settings.json")
    }

    static var url: URL? {
        appGroupFileURL ?? localAppSupportFileURL
    }

    static func load() -> Preferences {
        let candidates = [appGroupFileURL, localAppSupportFileURL].compactMap { $0 }
        for candidate in candidates {
            if let data = try? Data(contentsOf: candidate),
               let decoded = try? JSONDecoder().decode(Preferences.self, from: data) {
                return decoded
            }
        }
        return Preferences()
    }

    static func save(_ preferences: Preferences, broadcast: Bool = true) throws {
        let fm = FileManager.default
        let encoded = try JSONEncoder().encode(preferences)
        var wroteAtLeastOnce = false
        var lastError: Error?

        // 1. Write to App Group container if signed with a Team ID
        if let groupURL = appGroupFileURL {
            do {
                try fm.createDirectory(at: groupURL.deletingLastPathComponent(), withIntermediateDirectories: true)
                try encoded.write(to: groupURL, options: .atomic)
                wroteAtLeastOnce = true
            } catch {
                lastError = error
            }
        }

        // 2. Always mirror to process-local Application Support so unsigned / ad-hoc builds never fail
        if let localURL = localAppSupportFileURL {
            do {
                try fm.createDirectory(at: localURL.deletingLastPathComponent(), withIntermediateDirectories: true)
                try encoded.write(to: localURL, options: .atomic)
                wroteAtLeastOnce = true
            } catch {
                lastError = error
            }
        }

        if !wroteAtLeastOnce {
            throw lastError ?? CocoaError(.fileWriteNoPermission)
        }

        if broadcast {
            broadcastMenuSync(for: preferences)
        }
    }

    static func broadcastMenuSync(for preferences: Preferences) {
        var userInfo: [String: String]?
        if let syncData = try? JSONEncoder().encode(preferences.lightweightForMenuSync),
           let syncJSON = String(data: syncData, encoding: .utf8) {
            userInfo = [syncPayloadKey: syncJSON]
        }

        DistributedNotificationCenter.default().postNotificationName(
            notification,
            object: nil,
            userInfo: userInfo,
            deliverImmediately: true
        )
    }

    /// Used by FinderExtension to cache lightweight menu preferences received over IPC when no App Group is configured.
    static func applyIncomingSyncPayload(_ notification: Notification) -> Preferences? {
        guard appGroupFileURL == nil,
              let json = notification.userInfo?[syncPayloadKey] as? String,
              let data = json.data(using: .utf8),
              let synced = try? JSONDecoder().decode(Preferences.self, from: data) else {
            return nil
        }
        try? save(synced, broadcast: false)
        return synced
    }
}

final class SettingsModel: ObservableObject {
    @Published var preferences: Preferences {
        didSet {
            if preferences != oldValue {
                persist()
            }
        }
    }
    @Published var error: String?

    var lang: AppLanguage {
        preferences.language
    }

    var theme: AppColorTheme {
        preferences.colorTheme
    }

    private let isPreviewOnly: Bool

    init() {
        self.isPreviewOnly = false
        self.preferences = SettingsStore.load()
    }

    init(previewPreferences: Preferences) {
        self.isPreviewOnly = true
        self.preferences = previewPreferences
    }

    func setLanguage(_ newLanguage: AppLanguage) {
        var updated = preferences
        updated.language = newLanguage
        BuiltinTemplateLocalization.localizeDefaults(in: &updated, to: newLanguage)
        preferences = updated
    }

    func resetDefaults() {
        let currentLang = preferences.language
        var fresh = Preferences(language: currentLang, v1IntroductionShown: true)
        BuiltinTemplateLocalization.localizeDefaults(in: &fresh, to: currentLang)
        preferences = fresh
    }

    func reload() {
        let latest = SettingsStore.load()
        if latest != preferences {
            preferences = latest
        }
    }

    func persist() {
        if isPreviewOnly {
            error = nil
            return
        }
        do {
            try SettingsStore.save(preferences)
            error = nil
        } catch {
            self.error = lang.pick(
                "Değişiklikler kaydedilemedi. Tekrar deneyin. (\(error.localizedDescription))",
                "Could not save changes. Please try again. (\(error.localizedDescription))"
            )
        }
    }
}
