import AppKit
import FinderSync
import ServiceManagement
import SwiftUI

// MARK: - Shared Design System & Custom Non-Overflowing Controls

enum FileTypeStyle {
    static func accentColor(for template: FileTemplate, theme: AppColorTheme = .multicolor) -> Color {
        switch theme {
        case .oceanBlue:
            return AppColorTheme.oceanBlue.primaryColor
        case .emerald:
            return AppColorTheme.emerald.primaryColor
        case .royalPurple:
            return AppColorTheme.royalPurple.primaryColor
        case .sunsetAmber:
            return AppColorTheme.sunsetAmber.primaryColor
        case .frostContrast:
            return AppColorTheme.frostContrast.primaryColor
        case .multicolor:
            break
        }

        if template.id == "builtin.word" || template.cleanExtension == "docx" || template.cleanExtension == "doc" {
            return Color(red: 0.18, green: 0.52, blue: 0.98)
        }
        if template.id == "builtin.excel" || template.cleanExtension == "xlsx" || template.cleanExtension == "xls" || template.cleanExtension == "csv" {
            return Color(red: 0.14, green: 0.72, blue: 0.44)
        }
        if template.id == "builtin.pdf" || template.cleanExtension == "pdf" {
            return Color(red: 0.92, green: 0.28, blue: 0.28)
        }

        switch template.cleanExtension {
        case "txt", "log":
            return Color(red: 0.26, green: 0.64, blue: 0.98)
        case "md", "markdown":
            return Color(red: 0.48, green: 0.42, blue: 0.98)
        case "json", "yaml", "yml", "toml", "xml":
            return Color(red: 0.95, green: 0.60, blue: 0.14)
        case "html", "htm", "css", "scss":
            return Color(red: 0.94, green: 0.42, blue: 0.18)
        case "py", "swift", "js", "ts":
            return Color(red: 0.16, green: 0.72, blue: 0.88)
        case "sh", "zsh", "bash":
            return Color(red: 0.22, green: 0.78, blue: 0.54)
        case "rtf":
            return Color(red: 0.68, green: 0.38, blue: 0.94)
        default:
            return theme.primaryColor
        }
    }
}

/// Custom pill segmented control that never suffers from NSPicker's hidden-label offset or right-edge card overflow.
struct ThemedSegmentedPicker<Option: Identifiable & Equatable>: View {
    let options: [Option]
    @Binding var selection: Option
    let accentColor: Color
    let label: (Option) -> String
    var symbol: ((Option) -> String?)? = nil

    var body: some View {
        HStack(spacing: 3) {
            ForEach(options) { option in
                let isSelected = (selection == option)
                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.82)) {
                        selection = option
                    }
                } label: {
                    HStack(spacing: 5) {
                        if let iconName = symbol?(option) {
                            Image(systemName: iconName)
                                .font(.system(size: 11, weight: .semibold))
                        }
                        Text(label(option))
                            .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .foregroundColor(isSelected ? .white : .primary.opacity(0.84))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 5.5)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(isSelected ? accentColor : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Color.primary.opacity(0.07))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .stroke(Color.primary.opacity(0.09), lineWidth: 1)
        )
        .fixedSize(horizontal: true, vertical: false)
    }
}

struct IconBadge: View {
    let symbol: String
    let color: Color
    var size: CGFloat = 30

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [color.opacity(0.94), color.opacity(0.70)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                        .stroke(Color.white.opacity(0.24), lineWidth: 0.8)
                )
                .shadow(color: color.opacity(0.24), radius: 4, x: 0, y: 2)

            Image(systemName: symbol)
                .font(.system(size: size * 0.48, weight: .semibold))
                .foregroundColor(.white)
        }
        .frame(width: size, height: size)
    }
}

struct SurfaceCard<Content: View>: View {
    var tint: Color? = nil
    var padding: CGFloat = 16
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        tint.map { $0.opacity(0.10) }
                            ?? Color(nsColor: .controlBackgroundColor).opacity(0.78)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(
                        tint.map { $0.opacity(0.32) }
                            ?? Color.primary.opacity(0.09),
                        lineWidth: 1
                    )
            )
    }
}

/// High-contrast Finder context menu preview card that adapts cleanly to Dark & Light themes.
struct ThemedContextMenuPreview: View {
    let menuTitle: String
    let templates: [FileTemplate]
    let theme: AppColorTheme
    let lang: AppLanguage
    @Environment(\.colorScheme) private var colorScheme

    private var isDark: Bool {
        colorScheme == .dark
    }

    private var menuSurface: Color {
        isDark ? Color(red: 0.16, green: 0.17, blue: 0.20) : Color(red: 0.97, green: 0.97, blue: 0.98)
    }

    private var menuBorder: Color {
        isDark ? Color.white.opacity(0.16) : Color.black.opacity(0.14)
    }

    private var menuTextColor: Color {
        isDark ? Color.white.opacity(0.94) : Color(red: 0.10, green: 0.11, blue: 0.14)
    }

    private var mutedTextColor: Color {
        isDark ? Color.white.opacity(0.55) : Color.black.opacity(0.48)
    }

    var body: some View {
        let fallback = lang.pick("Yeni Dosya", "New File")
        let resolvedTitle = menuTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? fallback : menuTitle
        let sampleTemplates = Array(templates.filter(\.enabled).prefix(5))

        HStack(alignment: .top, spacing: 8) {
            // Parent context menu
            VStack(alignment: .leading, spacing: 4) {
                previewRow(title: lang.pick("Yeni Klasör", "New Folder"), symbol: nil, iconColor: mutedTextColor, textColor: mutedTextColor)
                previewRow(title: lang.pick("Bilgi Ver", "Get Info"), symbol: nil, iconColor: mutedTextColor, textColor: mutedTextColor)
                Divider().overlay(menuBorder).padding(.vertical, 2)

                HStack(spacing: 6) {
                    Image(systemName: "doc.badge.plus")
                        .font(.system(size: 11.5, weight: .semibold))
                    Text(resolvedTitle)
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                    Spacer(minLength: 6)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9.5, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 9)
                .padding(.vertical, 5.5)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(theme.primaryColor)
                )
            }
            .padding(8)
            .frame(width: 150)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(menuSurface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(menuBorder, lineWidth: 1)
            )
            .shadow(color: .black.opacity(isDark ? 0.36 : 0.14), radius: 10, x: 0, y: 4)

            // Child templates submenu
            VStack(alignment: .leading, spacing: 3) {
                if sampleTemplates.isEmpty {
                    previewRow(
                        title: lang.pick("Boş Dosya…", "Blank File…"),
                        symbol: "doc",
                        iconColor: theme.primaryColor,
                        textColor: menuTextColor
                    )
                } else {
                    ForEach(sampleTemplates) { item in
                        previewRow(
                            title: item.title,
                            symbol: item.symbolName,
                            iconColor: FileTypeStyle.accentColor(for: item, theme: theme),
                            textColor: menuTextColor
                        )
                    }
                    Divider().overlay(menuBorder).padding(.vertical, 1)
                    previewRow(
                        title: lang.pick("Panodan Görsel…", "Save Image…"),
                        symbol: "photo",
                        iconColor: theme.primaryColor,
                        textColor: menuTextColor
                    )
                }
            }
            .padding(8)
            .frame(width: 168)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(menuSurface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(menuBorder, lineWidth: 1)
            )
            .shadow(color: .black.opacity(isDark ? 0.42 : 0.16), radius: 12, x: 0, y: 6)
            .offset(y: 22)
        }
        .padding(.bottom, 20)
    }

    private func previewRow(title: String, symbol: String?, iconColor: Color, textColor: Color) -> some View {
        HStack(spacing: 7) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(iconColor)
                    .frame(width: 15)
            }
            Text(title)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundColor(textColor)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
    }
}

// MARK: - Compact Dismissible First-Launch Welcome Sheet

struct OnboardingView: View {
    @ObservedObject var model: SettingsModel
    var onComplete: () -> Void

    @State private var step: Int = 0
    @State private var finderReady: Bool = FIFinderSyncController.isExtensionEnabled
    @State private var loginEnabled: Bool = (SMAppService.mainApp.status == .enabled)

    private let totalSteps = 3

    private var lang: AppLanguage {
        model.lang
    }

    private var theme: AppColorTheme {
        model.theme
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top bar with Language, Appearance & Close Button
            HStack(spacing: 12) {
                HStack(spacing: 8) {
                    if let appIcon = NSApp.applicationIconImage {
                        Image(nsImage: appIcon)
                            .resizable()
                            .frame(width: 24, height: 24)
                    }
                    Text("\(AppMetadata.appName)  •  v\(AppMetadata.version)")
                        .font(.subheadline.weight(.bold))
                        .fixedSize()
                }

                Spacer()

                ThemedSegmentedPicker(
                    options: AppAppearanceMode.allCases,
                    selection: $model.preferences.appearanceMode,
                    accentColor: theme.primaryColor,
                    label: { $0.title(in: lang) },
                    symbol: { $0.symbol }
                )

                ThemedSegmentedPicker(
                    options: [AppLanguage.tr, AppLanguage.en],
                    selection: Binding(
                        get: { lang.isTurkish ? .tr : .en },
                        set: { model.setLanguage($0) }
                    ),
                    accentColor: theme.primaryColor,
                    label: { $0 == .tr ? "Türkçe" : "English" }
                )

                Button {
                    onComplete()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.cancelAction)
                .help(lang.pick("Kapat ve Ayarlara Geç", "Close and Go to Settings"))
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial)

            Divider()

            // Main Step Content
            ZStack(alignment: .top) {
                LinearGradient(
                    colors: [
                        theme.primaryColor.opacity(0.14),
                        theme.secondaryColor.opacity(0.05),
                        Color.clear
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .frame(height: 220)
                .allowsHitTesting(false)

                Group {
                    switch step {
                    case 0:
                        welcomeStep
                    case 1:
                        templatesStep
                    default:
                        setupStep
                    }
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 20)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }

            Divider()

            // Bottom Navigation Bar
            HStack {
                HStack(spacing: 8) {
                    ForEach(0..<totalSteps, id: \.self) { idx in
                        Capsule()
                            .fill(idx == step ? theme.primaryColor : Color.secondary.opacity(0.28))
                            .frame(width: idx == step ? 22 : 8, height: 8)
                            .animation(.spring(response: 0.3, dampingFraction: 0.78), value: step)
                            .onTapGesture {
                                withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                                    step = idx
                                }
                            }
                    }

                    Text(
                        lang.pick(
                            "Yalnızca ilk açılışta gösterilir.",
                            "Shown only once on first launch."
                        )
                    )
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.leading, 8)
                }

                Spacer()

                if step < totalSteps - 1 {
                    Button(lang.pick("Ayarlara Geç", "Go to Settings")) {
                        onComplete()
                    }
                    .buttonStyle(.bordered)
                    .padding(.trailing, 4)
                }

                if step > 0 {
                    Button(lang.pick("Geri", "Back")) {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                            step -= 1
                        }
                    }
                }

                if step < totalSteps - 1 {
                    Button {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                            step += 1
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(lang.pick("Devam Et", "Continue"))
                            Image(systemName: "arrow.right")
                                .font(.caption.weight(.bold))
                        }
                        .padding(.horizontal, 8)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(theme.primaryColor)
                    .controlSize(.large)
                } else {
                    Button {
                        onComplete()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                            Text(lang.pick("Kullanmaya Başla", "Get Started"))
                        }
                        .padding(.horizontal, 10)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(theme.primaryColor)
                    .controlSize(.large)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .frame(width: 780, height: 555)
        .onAppear {
            refreshSystemStates()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refreshSystemStates()
        }
    }

    // MARK: - Step 1: Welcome & Full-Width Theme Selector (Zero Word Wrapping)

    private var welcomeStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 24) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 14) {
                        if let icon = NSApp.applicationIconImage {
                            Image(nsImage: icon)
                                .resizable()
                                .frame(width: 66, height: 66)
                                .shadow(color: theme.primaryColor.opacity(0.32), radius: 10, x: 0, y: 4)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(lang.pick("HOŞ GELDİNİZ • SÜRÜM 1.0", "WELCOME • VERSION 1.0"))
                                .font(.caption.weight(.bold))
                                .foregroundColor(theme.primaryColor)
                                .tracking(1.0)

                            Text(AppMetadata.appName)
                                .font(.system(size: 28, weight: .bold))
                                .fixedSize()
                        }
                    }

                    Text(
                        lang.pick(
                            "macOS Finder’da eksik olan Sağ Tık → Yeni Dosya özelliğini ve üst menü çubuğundan hızlı dosya oluşturma kolaylığını Mac’inize getirir.",
                            "Brings the missing Right-Click → New File menu and a fast top Menu Bar file launcher natively to your Mac."
                        )
                    )
                    .font(.body)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 12)

                ThemedContextMenuPreview(
                    menuTitle: model.preferences.menuTitle,
                    templates: model.preferences.templates,
                    theme: theme,
                    lang: lang
                )
            }

            // Full-width 3x2 Theme Grid (plenty of horizontal space, zero text squishing)
            SurfaceCard(padding: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(lang.pick("Uygulama ve Sağ Tık Menü Teması", "App & Right-Click Menu Theme"))
                        .font(.caption.weight(.bold))
                        .foregroundColor(.secondary)

                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 8),
                            GridItem(.flexible(), spacing: 8),
                            GridItem(.flexible(), spacing: 8)
                        ],
                        spacing: 8
                    ) {
                        ForEach(AppColorTheme.allCases) { item in
                            let active = (model.preferences.colorTheme == item)
                            Button {
                                withAnimation(.easeInOut(duration: 0.18)) {
                                    model.preferences.colorTheme = item
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    Circle()
                                        .fill(
                                            LinearGradient(
                                                colors: [item.primaryColor, item.secondaryColor],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .frame(width: 13, height: 13)
                                    Text(item.title(in: lang))
                                        .font(.caption.weight(active ? .bold : .medium))
                                        .lineLimit(1)
                                    Spacer(minLength: 0)
                                    if active {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundColor(item.primaryColor)
                                    }
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6.5)
                                .background(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(active ? item.primaryColor.opacity(0.15) : Color.primary.opacity(0.04))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(active ? item.primaryColor : Color.primary.opacity(0.08), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            HStack(spacing: 10) {
                onboardingFeatureCard(
                    symbol: "contextualmenu.and.cursorarrow",
                    color: theme.primaryColor,
                    title: lang.pick("Sağ Tık & Üst Menü", "Right-Click & Menu Bar"),
                    subtitle: lang.pick(
                        "Klasörlerde sağ tıklayın veya üst menü simgesinden tek tıkla dosya oluşturun.",
                        "Right-click inside any folder or create files from the top Menu Bar icon."
                    )
                )

                onboardingFeatureCard(
                    symbol: "doc.richtext.fill",
                    color: Color(red: 0.14, green: 0.72, blue: 0.46),
                    title: lang.pick("Ofis, Metin ve Kod", "Office, Text & Code"),
                    subtitle: lang.pick(
                        "Word, Excel, PDF, Markdown ve kod şablonları hazır gelir; kendi şablonunuzu ekleyin.",
                        "Includes Word, Excel, PDF, Markdown, and code templates plus custom file import."
                    )
                )

                onboardingFeatureCard(
                    symbol: "lock.shield.fill",
                    color: Color(red: 0.62, green: 0.38, blue: 0.96),
                    title: lang.pick("%100 Yerel & Açık Kaynak", "100% Local & Open Source"),
                    subtitle: lang.pick(
                        "Veri toplamaz, mevcut dosyaların üzerine yazmaz; GitHub üzerinden güncellenir.",
                        "Zero telemetry, never overwrites existing files, and updates cleanly via GitHub."
                    )
                )
            }
        }
    }

    private func onboardingFeatureCard(symbol: String, color: Color, title: String, subtitle: String) -> some View {
        SurfaceCard(padding: 12) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    IconBadge(symbol: symbol, color: color, size: 28)
                    Text(title)
                        .font(.subheadline.weight(.bold))
                        .lineLimit(1)
                }
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Step 2: File Types

    private var templatesStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(lang.pick("ADIM 2 / 3", "STEP 2 OF 3"))
                        .font(.caption.weight(.bold))
                        .foregroundColor(theme.primaryColor)
                        .tracking(1.0)
                    Text(lang.pick("Menüde Görmek İstediğiniz Dosya Türlerini Seçin", "Choose File Types for Your Menu"))
                        .font(.title2.bold())
                    Text(
                        lang.pick(
                            "İşaretlediğiniz dosya türleri hem Finder sağ tık menüsünde hem de üst menü çubuğunda listelenir.",
                            "Selected file types appear in both Finder’s right-click menu and your top Menu Bar."
                        )
                    )
                    .font(.callout)
                    .foregroundColor(.secondary)
                }
                Spacer()
                let count = model.preferences.templates.filter(\.enabled).count
                Text(lang.pick("\(count) tür seçili", "\(count) selected"))
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(theme.primaryColor.opacity(0.16)))
                    .foregroundColor(theme.primaryColor)
            }

            ScrollView {
                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 12),
                        GridItem(.flexible(), spacing: 12)
                    ],
                    spacing: 10
                ) {
                    ForEach($model.preferences.templates) { $template in
                        let accent = FileTypeStyle.accentColor(for: template, theme: theme)
                        Button {
                            template.enabled.toggle()
                        } label: {
                            HStack(spacing: 12) {
                                IconBadge(symbol: template.symbolName, color: accent, size: 32)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(template.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundColor(.primary)
                                        .lineLimit(1)

                                    Text(".\(template.cleanExtension)  •  \(template.prefix)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                }

                                Spacer()

                                Image(systemName: template.enabled ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(template.enabled ? theme.primaryColor : .secondary.opacity(0.38))
                            }
                            .padding(11)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(
                                        template.enabled
                                            ? accent.opacity(0.11)
                                            : Color(nsColor: .controlBackgroundColor).opacity(0.7)
                                    )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(
                                        template.enabled ? accent.opacity(0.46) : Color.primary.opacity(0.08),
                                        lineWidth: 1
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    // MARK: - Step 3: Finder & Menu Bar Setup

    private var setupStep: some View {
        VStack(alignment: .leading, spacing: 15) {
            VStack(alignment: .leading, spacing: 4) {
                Text(lang.pick("ADIM 3 / 3", "STEP 3 OF 3"))
                    .font(.caption.weight(.bold))
                    .foregroundColor(theme.primaryColor)
                    .tracking(1.0)
                Text(lang.pick("Finder Eklentisi ve Başlangıç Ayarları", "Finder Extension & Startup Preferences"))
                    .font(.title2.bold())
                Text(
                    lang.pick(
                        "Sağ tık menüsünün çalışması için Finder eklentisinin açık olduğunu doğrulayın.",
                        "Verify that the Finder extension is enabled so the right-click menu appears in Finder."
                    )
                )
                .font(.callout)
                .foregroundColor(.secondary)
            }

            SurfaceCard(tint: finderReady ? .green : .orange, padding: 16) {
                HStack(spacing: 14) {
                    IconBadge(
                        symbol: finderReady ? "checkmark.seal.fill" : "puzzlepiece.extension.fill",
                        color: finderReady ? .green : .orange,
                        size: 42
                    )

                    VStack(alignment: .leading, spacing: 4) {
                        Text(
                            finderReady
                                ? lang.pick("Finder Eklentisi Etkin ve Hazır", "Finder Extension Is Active")
                                : lang.pick("Finder Eklentisini Etkinleştirin", "Enable the Finder Extension")
                        )
                        .font(.headline)

                        Text(
                            finderReady
                                ? lang.pick(
                                    "Herhangi bir klasörde sağ tıklayarak Yeni Dosya menüsünü hemen kullanabilirsiniz.",
                                    "Right-click inside any watched folder in Finder to start creating files immediately."
                                )
                                : lang.pick(
                                    "Sistem Ayarları → Genel → Giriş Öğeleri ve Genişletmeler → Finder bölümünden BS: New File’ı açın.",
                                    "Enable BS: New File under System Settings → General → Login Items & Extensions → Finder."
                                )
                        )
                        .font(.callout)
                        .foregroundColor(.secondary)
                    }

                    Spacer()

                    if finderReady {
                        Button(lang.pick("Yenile", "Refresh")) {
                            refreshSystemStates()
                        }
                    } else {
                        Button(lang.pick("Ayarları Aç…", "Open Settings…")) {
                            NotificationCenter.default.post(name: AppNotifications.openExtensions, object: nil)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(theme.primaryColor)
                    }
                }
            }

            SurfaceCard(padding: 16) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 12) {
                        IconBadge(symbol: "menubar.rectangle", color: theme.primaryColor, size: 32)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(lang.pick("Üst menü çubuğu simgesi", "Top Menu Bar Icon Style"))
                                .font(.subheadline.weight(.semibold))
                            Text(
                                lang.pick(
                                    "Ekranın sağ üst köşesindeki menü çubuğunda nasıl görüneceğini seçin.",
                                    "Choose how BS: New File appears in your macOS top Menu Bar."
                                )
                            )
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }
                        Spacer()

                        ThemedSegmentedPicker(
                            options: MenuBarIconStyle.allCases,
                            selection: $model.preferences.menuBarIconStyle,
                            accentColor: theme.primaryColor,
                            label: { $0.title(in: lang) }
                        )
                    }

                    Divider()

                    HStack(spacing: 12) {
                        IconBadge(symbol: "power.circle.fill", color: .green, size: 32)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(lang.pick("Mac açılışında otomatik başlat", "Launch Automatically at Login"))
                                .font(.subheadline.weight(.semibold))
                            Text(
                                lang.pick(
                                    "Oturum açtığınızda pencere açmadan arka planda hazır başlar.",
                                    "Starts silently in the background when you sign in to your Mac."
                                )
                            )
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }
                        Spacer()
                        Toggle(
                            "",
                            isOn: Binding(
                                get: { loginEnabled },
                                set: { toggleLoginItem($0) }
                            )
                        )
                        .toggleStyle(.switch)
                        .labelsHidden()
                    }

                    Divider()

                    HStack(spacing: 12) {
                        IconBadge(symbol: "arrow.triangle.2.circlepath.circle.fill", color: .purple, size: 32)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(lang.pick("Yeni güncellemeleri otomatik kontrol et", "Check for Updates Automatically"))
                                .font(.subheadline.weight(.semibold))
                            Text(
                                lang.pick(
                                    "GitHub üzerinde yeni bir sürüm yayınlandığında uygulama içinde haber verir.",
                                    "Notifies you inside the app when a newer release is published on GitHub."
                                )
                            )
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }
                        Spacer()
                        Toggle("", isOn: $model.preferences.autoCheckUpdates)
                            .toggleStyle(.switch)
                            .labelsHidden()
                    }
                }
            }
        }
    }

    private func refreshSystemStates() {
        finderReady = FIFinderSyncController.isExtensionEnabled
        let status = SMAppService.mainApp.status
        loginEnabled = (status == .enabled || status == .requiresApproval)
    }

    private func toggleLoginItem(_ enable: Bool) {
        do {
            if enable {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            // Ignored when running outside /Applications during development
        }
        refreshSystemStates()
    }
}
