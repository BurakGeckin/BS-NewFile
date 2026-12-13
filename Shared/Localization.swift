import AppKit
import Foundation
import SwiftUI

enum AppMetadata {
    static let appName = "BS: New File"
    static let version = "1.0"
    static let buildNumber = "1"
    static let developer = "Burak Geçkin"
    static let organization = "Burak Software"
    static let githubOwner = "BurakGeckin"
    static let githubRepo = "BS-NewFile"
    static let githubProfileURL = URL(string: "https://github.com/BurakGeckin")!
    static let githubRepoURL = URL(string: "https://github.com/BurakGeckin/BS-NewFile")!
    static let githubReleasesURL = URL(string: "https://github.com/BurakGeckin/BS-NewFile/releases")!
    static let githubLatestReleaseAPI = URL(string: "https://api.github.com/repos/BurakGeckin/BS-NewFile/releases/latest")!
    static let contactEmail = "iletisim.buraksoftware@proton.me"

    static var mailtoURL: URL {
        URL(string: "mailto:\(contactEmail)?subject=BS:%20New%20File%20v\(version)")!
    }
}

enum AppLanguage: String, Codable, CaseIterable, Identifiable, Equatable {
    case system
    case tr
    case en

    var id: String { rawValue }

    var isTurkish: Bool {
        switch self {
        case .tr:
            return true
        case .en:
            return false
        case .system:
            let preferred = Locale.preferredLanguages.first?.lowercased() ?? "en"
            return preferred.hasPrefix("tr")
        }
    }

    var shortBadge: String {
        isTurkish ? "TR" : "EN"
    }

    func displayName(in viewerLanguage: AppLanguage) -> String {
        switch self {
        case .system:
            return viewerLanguage.pick("Sistem", "System")
        case .tr:
            return "Türkçe"
        case .en:
            return "English"
        }
    }

    func fullDisplayName(in viewerLanguage: AppLanguage) -> String {
        switch self {
        case .system:
            return viewerLanguage.pick("Sistem Dili (Otomatik)", "System Language (Auto)")
        case .tr:
            return "Türkçe"
        case .en:
            return "English"
        }
    }

    /// Picks Turkish or English copy based on the resolved active language.
    func pick(_ turkish: String, _ english: String) -> String {
        isTurkish ? turkish : english
    }
}

enum AppAppearanceMode: String, Codable, CaseIterable, Identifiable, Equatable {
    case system
    case dark
    case light

    var id: String { rawValue }

    func title(in lang: AppLanguage) -> String {
        switch self {
        case .system:
            return lang.pick("Sistem", "System")
        case .dark:
            return lang.pick("Koyu", "Dark")
        case .light:
            return lang.pick("Açık", "Light")
        }
    }

    var symbol: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .dark: return "moon.stars.fill"
        case .light: return "sun.max.fill"
        }
    }

    var nsAppearance: NSAppearance? {
        switch self {
        case .system:
            return nil
        case .dark:
            return NSAppearance(named: .darkAqua)
        case .light:
            return NSAppearance(named: .aqua)
        }
    }

    var preferredColorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .dark: return .dark
        case .light: return .light
        }
    }
}

enum AppColorTheme: String, Codable, CaseIterable, Identifiable, Equatable {
    case multicolor
    case oceanBlue
    case emerald
    case royalPurple
    case sunsetAmber
    case frostContrast

    var id: String { rawValue }

    func title(in lang: AppLanguage) -> String {
        switch self {
        case .multicolor:
            return lang.pick("Çok Renkli", "Multicolor")
        case .oceanBlue:
            return lang.pick("Okyanus Mavisi", "Ocean Blue")
        case .emerald:
            return lang.pick("Zümrüt Yeşili", "Emerald Green")
        case .royalPurple:
            return lang.pick("Gece Moru", "Royal Purple")
        case .sunsetAmber:
            return lang.pick("Kehribar", "Amber")
        case .frostContrast:
            return lang.pick("Buz Beyazı", "Frost White")
        }
    }

    var primaryColor: Color {
        switch self {
        case .multicolor, .oceanBlue:
            return Color(red: 0.22, green: 0.56, blue: 0.98)
        case .emerald:
            return Color(red: 0.12, green: 0.76, blue: 0.52)
        case .royalPurple:
            return Color(red: 0.58, green: 0.40, blue: 0.98)
        case .sunsetAmber:
            return Color(red: 0.96, green: 0.58, blue: 0.16)
        case .frostContrast:
            return Color(red: 0.36, green: 0.68, blue: 0.96)
        }
    }

    var secondaryColor: Color {
        switch self {
        case .multicolor:
            return Color(red: 0.16, green: 0.76, blue: 0.60)
        case .oceanBlue:
            return Color(red: 0.14, green: 0.74, blue: 0.92)
        case .emerald:
            return Color(red: 0.10, green: 0.62, blue: 0.72)
        case .royalPurple:
            return Color(red: 0.86, green: 0.36, blue: 0.78)
        case .sunsetAmber:
            return Color(red: 0.94, green: 0.34, blue: 0.32)
        case .frostContrast:
            return Color(red: 0.54, green: 0.64, blue: 0.78)
        }
    }

    /// High-contrast NSColor baked directly into @2x menu icon bitmaps so Finder right-click & Menu Bar never render dark/black icons.
    func menuIconNSColor(for template: FileTemplate?, isDarkMenu: Bool) -> NSColor {
        switch self {
        case .oceanBlue:
            return isDarkMenu
                ? NSColor(srgbRed: 0.36, green: 0.68, blue: 1.00, alpha: 1.0)
                : NSColor(srgbRed: 0.12, green: 0.46, blue: 0.92, alpha: 1.0)
        case .emerald:
            return isDarkMenu
                ? NSColor(srgbRed: 0.24, green: 0.86, blue: 0.60, alpha: 1.0)
                : NSColor(srgbRed: 0.08, green: 0.62, blue: 0.40, alpha: 1.0)
        case .royalPurple:
            return isDarkMenu
                ? NSColor(srgbRed: 0.70, green: 0.54, blue: 1.00, alpha: 1.0)
                : NSColor(srgbRed: 0.48, green: 0.28, blue: 0.90, alpha: 1.0)
        case .sunsetAmber:
            return isDarkMenu
                ? NSColor(srgbRed: 1.00, green: 0.66, blue: 0.24, alpha: 1.0)
                : NSColor(srgbRed: 0.88, green: 0.46, blue: 0.08, alpha: 1.0)
        case .frostContrast:
            return isDarkMenu
                ? NSColor(srgbRed: 0.92, green: 0.95, blue: 1.00, alpha: 1.0)
                : NSColor(srgbRed: 0.18, green: 0.24, blue: 0.34, alpha: 1.0)
        case .multicolor:
            guard let template else {
                return isDarkMenu
                    ? NSColor(srgbRed: 0.42, green: 0.72, blue: 1.00, alpha: 1.0)
                    : NSColor(srgbRed: 0.14, green: 0.48, blue: 0.94, alpha: 1.0)
            }
            return Self.multicolorNSColor(for: template, isDarkMenu: isDarkMenu)
        }
    }

    private static func multicolorNSColor(for template: FileTemplate, isDarkMenu: Bool) -> NSColor {
        let ext = template.cleanExtension
        if template.id == "builtin.word" || ext == "docx" || ext == "doc" {
            return isDarkMenu
                ? NSColor(srgbRed: 0.34, green: 0.66, blue: 1.00, alpha: 1.0)
                : NSColor(srgbRed: 0.14, green: 0.46, blue: 0.94, alpha: 1.0)
        }
        if template.id == "builtin.excel" || ext == "xlsx" || ext == "xls" || ext == "csv" {
            return isDarkMenu
                ? NSColor(srgbRed: 0.24, green: 0.84, blue: 0.52, alpha: 1.0)
                : NSColor(srgbRed: 0.10, green: 0.62, blue: 0.36, alpha: 1.0)
        }
        if template.id == "builtin.pdf" || ext == "pdf" {
            return isDarkMenu
                ? NSColor(srgbRed: 1.00, green: 0.42, blue: 0.42, alpha: 1.0)
                : NSColor(srgbRed: 0.86, green: 0.22, blue: 0.22, alpha: 1.0)
        }

        switch ext {
        case "txt", "log":
            return isDarkMenu
                ? NSColor(srgbRed: 0.44, green: 0.76, blue: 1.00, alpha: 1.0)
                : NSColor(srgbRed: 0.18, green: 0.52, blue: 0.92, alpha: 1.0)
        case "md", "markdown":
            return isDarkMenu
                ? NSColor(srgbRed: 0.64, green: 0.58, blue: 1.00, alpha: 1.0)
                : NSColor(srgbRed: 0.40, green: 0.34, blue: 0.90, alpha: 1.0)
        case "json", "yaml", "yml", "toml", "xml":
            return isDarkMenu
                ? NSColor(srgbRed: 1.00, green: 0.70, blue: 0.24, alpha: 1.0)
                : NSColor(srgbRed: 0.88, green: 0.52, blue: 0.08, alpha: 1.0)
        case "html", "htm", "css", "scss":
            return isDarkMenu
                ? NSColor(srgbRed: 1.00, green: 0.52, blue: 0.28, alpha: 1.0)
                : NSColor(srgbRed: 0.88, green: 0.38, blue: 0.14, alpha: 1.0)
        case "py", "swift", "js", "ts":
            return isDarkMenu
                ? NSColor(srgbRed: 0.28, green: 0.84, blue: 0.96, alpha: 1.0)
                : NSColor(srgbRed: 0.10, green: 0.60, blue: 0.78, alpha: 1.0)
        case "sh", "zsh", "bash":
            return isDarkMenu
                ? NSColor(srgbRed: 0.32, green: 0.90, blue: 0.64, alpha: 1.0)
                : NSColor(srgbRed: 0.14, green: 0.66, blue: 0.44, alpha: 1.0)
        case "rtf":
            return isDarkMenu
                ? NSColor(srgbRed: 0.80, green: 0.54, blue: 1.00, alpha: 1.0)
                : NSColor(srgbRed: 0.58, green: 0.30, blue: 0.86, alpha: 1.0)
        default:
            return isDarkMenu
                ? NSColor(srgbRed: 0.44, green: 0.74, blue: 1.00, alpha: 1.0)
                : NSColor(srgbRed: 0.18, green: 0.50, blue: 0.92, alpha: 1.0)
        }
    }
}

/// Renders crisp @2x retina colored SF Symbol bitmaps so FinderSync (over XPC) and NSMenu never fall back to pitch-black strokes.
enum MenuIconRenderer {
    static func isSystemOrMenuDark(for mode: AppAppearanceMode) -> Bool {
        switch mode {
        case .dark:
            return true
        case .light:
            return false
        case .system:
            let globalStyle = UserDefaults.standard.string(forKey: "AppleInterfaceStyle") ?? ""
            return globalStyle.lowercased().contains("dark")
        }
    }

    static func renderedSymbol(
        _ symbolName: String,
        color: NSColor,
        pointSize: CGFloat = 13.5,
        canvasSize: CGFloat = 16
    ) -> NSImage? {
        guard let base = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil) else {
            return nil
        }

        let symbolConfig = NSImage.SymbolConfiguration(pointSize: pointSize, weight: .semibold)
            .applying(.init(paletteColors: [color]))
        let configured = base.withSymbolConfiguration(symbolConfig) ?? base

        let scale: CGFloat = 2.0
        let pixelWidth = Int(canvasSize * scale)
        let pixelHeight = Int(canvasSize * scale)

        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pixelWidth,
            pixelsHigh: pixelHeight,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            return configured
        }
        rep.size = NSSize(width: canvasSize, height: canvasSize)

        NSGraphicsContext.saveGraphicsState()
        if let ctx = NSGraphicsContext(bitmapImageRep: rep) {
            NSGraphicsContext.current = ctx
            ctx.imageInterpolation = .high

            let symSize = configured.size
            let fitScale = min(canvasSize / max(symSize.width, 1), canvasSize / max(symSize.height, 1), 1.0)
            let drawW = symSize.width * fitScale
            let drawH = symSize.height * fitScale
            let drawRect = NSRect(
                x: (canvasSize - drawW) * 0.5,
                y: (canvasSize - drawH) * 0.5,
                width: drawW,
                height: drawH
            )
            configured.draw(
                in: drawRect,
                from: .zero,
                operation: .sourceOver,
                fraction: 1.0
            )
        }
        NSGraphicsContext.restoreGraphicsState()

        let finalImage = NSImage(size: NSSize(width: canvasSize, height: canvasSize))
        finalImage.addRepresentation(rep)
        finalImage.isTemplate = false
        return finalImage
    }
}

enum MenuBarIconStyle: String, Codable, CaseIterable, Identifiable, Equatable {
    case iconOnly
    case iconAndBS
    case textBadge

    var id: String { rawValue }

    func title(in lang: AppLanguage) -> String {
        switch self {
        case .iconOnly:
            return lang.pick("Simge", "Icon")
        case .iconAndBS:
            return lang.pick("Simge + BS", "Icon + BS")
        case .textBadge:
            return "BS+"
        }
    }
}

enum BuiltinTemplateLocalization {
    struct Pair {
        let trTitle: String
        let enTitle: String
        let trPrefix: String
        let enPrefix: String
    }

    static let map: [String: Pair] = [
        "builtin.txt": Pair(
            trTitle: "Metin Dosyası",
            enTitle: "Text Document",
            trPrefix: "Yeni Dosya",
            enPrefix: "New File"
        ),
        "builtin.markdown": Pair(
            trTitle: "Markdown",
            enTitle: "Markdown",
            trPrefix: "README",
            enPrefix: "README"
        ),
        "builtin.json": Pair(
            trTitle: "JSON",
            enTitle: "JSON",
            trPrefix: "veri",
            enPrefix: "data"
        ),
        "builtin.html": Pair(
            trTitle: "HTML",
            enTitle: "HTML",
            trPrefix: "index",
            enPrefix: "index"
        ),
        "builtin.python": Pair(
            trTitle: "Python",
            enTitle: "Python",
            trPrefix: "script",
            enPrefix: "script"
        ),
        "builtin.shell": Pair(
            trTitle: "Shell Betiği",
            enTitle: "Shell Script",
            trPrefix: "script",
            enPrefix: "script"
        ),
        "builtin.rtf": Pair(
            trTitle: "Zengin Metin",
            enTitle: "Rich Text",
            trPrefix: "Yeni Belge",
            enPrefix: "New Document"
        ),
        "builtin.word": Pair(
            trTitle: "Word Belgesi",
            enTitle: "Word Document",
            trPrefix: "Yeni Word Belgesi",
            enPrefix: "New Word Document"
        ),
        "builtin.excel": Pair(
            trTitle: "Excel Çalışma Kitabı",
            enTitle: "Excel Workbook",
            trPrefix: "Yeni Excel Tablosu",
            enPrefix: "New Excel Workbook"
        ),
        "builtin.pdf": Pair(
            trTitle: "PDF Belgesi",
            enTitle: "PDF Document",
            trPrefix: "Yeni PDF Belgesi",
            enPrefix: "New PDF Document"
        )
    ]

    static let titlePairs: [(tr: String, en: String)] = [
        ("Metin Dosyası", "Text Document"),
        ("Shell Betiği", "Shell Script"),
        ("Zengin Metin", "Rich Text"),
        ("Word Belgesi", "Word Document"),
        ("Excel Çalışma Kitabı", "Excel Workbook"),
        ("PDF Belgesi", "PDF Document"),
        ("Yeni Dosya Türü", "New File Type")
    ]

    static let prefixPairs: [(tr: String, en: String)] = [
        ("Yeni Dosya", "New File"),
        ("veri", "data"),
        ("Yeni Belge", "New Document"),
        ("Yeni Word Belgesi", "New Word Document"),
        ("Yeni Excel Tablosu", "New Excel Workbook"),
        ("Yeni Excel Belgesi", "New Excel Workbook"),
        ("Yeni PDF Belgesi", "New PDF Document"),
        ("Panodan Metin", "Clipboard Text"),
        ("Panodan Görsel", "Clipboard Image")
    ]

    /// Updates unmodified built-in template titles, default filenames, starter content, and menu title when switching languages (works regardless of legacy UUIDs).
    static func localizeDefaults(in preferences: inout Preferences, to lang: AppLanguage) {
        let trimmedMenu = preferences.menuTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedMenu.isEmpty || trimmedMenu == "Yeni Dosya" || trimmedMenu == "New File" {
            preferences.menuTitle = lang.pick("Yeni Dosya", "New File")
        }

        for idx in preferences.templates.indices {
            let id = preferences.templates[idx].id
            let ext = preferences.templates[idx].cleanExtension
            let currentTitle = preferences.templates[idx].title.trimmingCharacters(in: .whitespacesAndNewlines)
            let currentPrefix = preferences.templates[idx].prefix.trimmingCharacters(in: .whitespacesAndNewlines)

            // 1. Match by builtin ID if available
            if let pair = map[id] {
                if currentTitle == pair.trTitle || currentTitle == pair.enTitle || (ext == "sh" && currentTitle == "Shell") {
                    preferences.templates[idx].title = lang.isTurkish ? pair.trTitle : pair.enTitle
                }
                if currentPrefix == pair.trPrefix || currentPrefix == pair.enPrefix || (ext == "xlsx" && currentPrefix == "Yeni Excel Belgesi") {
                    preferences.templates[idx].prefix = lang.isTurkish ? pair.trPrefix : pair.enPrefix
                }
            } else {
                // 2. Fallback match for legacy UUID templates from older settings.json files
                if ext == "sh" && currentTitle == "Shell" {
                    preferences.templates[idx].title = lang.pick("Shell Betiği", "Shell Script")
                } else if let matchedTitle = titlePairs.first(where: { $0.tr == currentTitle || $0.en == currentTitle }) {
                    preferences.templates[idx].title = lang.isTurkish ? matchedTitle.tr : matchedTitle.en
                }

                if let matchedPrefix = prefixPairs.first(where: { $0.tr == currentPrefix || $0.en == currentPrefix }) {
                    // Use "Yeni Excel Tablosu" for Turkish Excel prefix
                    if !lang.isTurkish {
                        preferences.templates[idx].prefix = matchedPrefix.en
                    } else if ext == "xlsx" && matchedPrefix.en == "New Excel Workbook" {
                        preferences.templates[idx].prefix = "Yeni Excel Tablosu"
                    } else {
                        preferences.templates[idx].prefix = matchedPrefix.tr
                    }
                }
            }

            // 3. Localize unmodified default Markdown / HTML starter text
            if let contentText = String(data: preferences.templates[idx].content, encoding: .utf8) {
                if contentText == "# Yeni Belge\n" || contentText == "# New Document\n" {
                    preferences.templates[idx].content = Data(lang.pick("# Yeni Belge\n", "# New Document\n").utf8)
                } else if contentText.contains("<title>Yeni Sayfa</title>") || contentText.contains("<title>New Page</title>") {
                    preferences.templates[idx].content = Data(
                        lang.pick(
                            "<!doctype html>\n<html lang=\"tr\"><head><meta charset=\"utf-8\"><title>Yeni Sayfa</title></head><body></body></html>\n",
                            "<!doctype html>\n<html lang=\"en\"><head><meta charset=\"utf-8\"><title>New Page</title></head><body></body></html>\n"
                        ).utf8
                    )
                }
            }
        }
    }
}
