import AppKit
import FinderSync
import ServiceManagement
import SwiftUI

enum SettingsTab: String, CaseIterable, Identifiable {
    case general
    case templates
    case finder
    case behavior
    case about

    var id: String { rawValue }

    func title(in lang: AppLanguage) -> String {
        switch self {
        case .general:
            return lang.pick("Genel", "General")
        case .templates:
            return lang.pick("Dosya Türleri", "File Types")
        case .finder:
            return "Finder"
        case .behavior:
            return lang.pick("Davranış", "Behavior")
        case .about:
            return lang.pick("Hakkında", "About")
        }
    }

    var symbol: String {
        switch self {
        case .general: return "slider.horizontal.3"
        case .templates: return "doc.badge.plus"
        case .finder: return "folder.fill"
        case .behavior: return "wand.and.stars"
        case .about: return "info.circle.fill"
        }
    }
}

struct PreferencesView: View {
    @ObservedObject var model: SettingsModel
    @ObservedObject var updater: UpdateChecker

    @State private var activeTab: SettingsTab
    @State private var selected: String?
    @State private var finderEnabled: Bool = FIFinderSyncController.isExtensionEnabled
    @State private var loginEnabled: Bool = false
    @State private var copiedToken: String?
    @State private var copiedContactField: String?
    @State private var samplePattern: String = "Not-{{date}}.txt"
    @Namespace private var tabAnimation

    private let isSnapshotPreview: Bool

    init(
        model: SettingsModel,
        updater: UpdateChecker,
        initialTab: SettingsTab = .general,
        initialSelectedTemplateID: String? = nil,
        previewFinderEnabled: Bool? = nil
    ) {
        self.model = model
        self.updater = updater
        self.isSnapshotPreview = (previewFinderEnabled != nil)
        _activeTab = State(initialValue: initialTab)
        _selected = State(initialValue: initialSelectedTemplateID)
        if let previewFinderEnabled {
            _finderEnabled = State(initialValue: previewFinderEnabled)
        }
    }

    private var lang: AppLanguage {
        model.lang
    }

    private var theme: AppColorTheme {
        model.theme
    }

    var body: some View {
        VStack(spacing: 0) {
            topNavigationBar

            Divider()

            Group {
                switch activeTab {
                case .general:
                    generalTab
                case .templates:
                    templatesTab
                case .finder:
                    finderTab
                case .behavior:
                    behaviorTab
                case .about:
                    aboutTab
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if let errorMessage = model.error {
                HStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text(errorMessage)
                        .font(.callout)
                        .textSelection(.enabled)
                    Spacer()
                    Button(lang.pick("Kapat", "Dismiss")) {
                        model.error = nil
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Color.orange.opacity(0.10))
            }

            Divider()

            bottomStatusBar
        }
        .onAppear {
            if !isSnapshotPreview {
                refreshLogin()
                refreshFinder()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refreshLogin()
            refreshFinder()
        }
        .onReceive(NotificationCenter.default.publisher(for: AppNotifications.selectSettingsTab)) { notification in
            if let raw = notification.userInfo?["tab"] as? String,
               let tab = SettingsTab(rawValue: raw) {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                    activeTab = tab
                }
            }
        }
    }

    // MARK: - Top Navigation Bar

    private var topNavigationBar: some View {
        HStack(spacing: 14) {
            Button {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                    activeTab = .about
                }
            } label: {
                HStack(spacing: 9) {
                    if let appIcon = NSApp.applicationIconImage {
                        Image(nsImage: appIcon)
                            .resizable()
                            .frame(width: 28, height: 28)
                    }
                    Text(AppMetadata.appName)
                        .font(.system(size: 14, weight: .bold))
                        .fixedSize()
                }
            }
            .buttonStyle(.plain)

            Spacer(minLength: 8)

            // Animated 5-Tab Segmented Capsule
            HStack(spacing: 3) {
                ForEach(SettingsTab.allCases) { tab in
                    let isSelected = (activeTab == tab)
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                            activeTab = tab
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: tab.symbol)
                                .font(.system(size: 11.5, weight: .semibold))
                            Text(tab.title(in: lang))
                                .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                                .lineLimit(1)
                                .fixedSize()
                        }
                        .foregroundColor(isSelected ? .white : .secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(theme.primaryColor)
                                    .shadow(color: theme.primaryColor.opacity(0.28), radius: 4, x: 0, y: 1)
                                    .matchedGeometryEffect(id: "ActiveTabCapsule", in: tabAnimation)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(
                Capsule()
                    .fill(Color.primary.opacity(0.06))
            )
            .overlay(
                Capsule()
                    .stroke(Color.primary.opacity(0.08), lineWidth: 1)
            )

            Spacer(minLength: 8)

            HStack(spacing: 8) {
                if let release = updater.state.availableRelease {
                    Button {
                        updater.openUpdate(release)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.down.circle.fill")
                                .font(.system(size: 11.5, weight: .semibold))
                            Text("v\(release.version)")
                                .font(.system(size: 11.5, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5.5)
                        .background(Capsule().fill(Color.green))
                    }
                    .buttonStyle(.plain)
                    .help(lang.pick("Yeni güncellemeyi indir", "Download new update"))
                }

                // Quick Top Menu Bar Toggle Pill
                Button {
                    model.preferences.showMenuBarIcon.toggle()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "menubar.rectangle")
                            .font(.system(size: 11.5, weight: .semibold))
                        Circle()
                            .fill(model.preferences.showMenuBarIcon ? Color.green : Color.secondary.opacity(0.4))
                            .frame(width: 6, height: 6)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.primary.opacity(0.07)))
                }
                .buttonStyle(.plain)
                .help(
                    model.preferences.showMenuBarIcon
                        ? lang.pick("Üst menü simgesi açık (gizlemek için tıklayın)", "Top Menu Bar icon is visible (click to hide)")
                        : lang.pick("Üst menüye sabitlemek için tıklayın", "Click to pin to Top Menu Bar")
                )

                // Quick Appearance Cycle Button
                Button {
                    let all = AppAppearanceMode.allCases
                    if let idx = all.firstIndex(of: model.preferences.appearanceMode) {
                        model.preferences.appearanceMode = all[(idx + 1) % all.count]
                    }
                } label: {
                    Image(systemName: model.preferences.appearanceMode.symbol)
                        .font(.system(size: 12, weight: .semibold))
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(Color.primary.opacity(0.07)))
                }
                .buttonStyle(.plain)
                .help(
                    lang.pick(
                        "Görünüm: \(model.preferences.appearanceMode.title(in: lang))",
                        "Appearance: \(model.preferences.appearanceMode.title(in: lang))"
                    )
                )

                // Compact TR / EN Toggle Pill
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        model.setLanguage(lang.isTurkish ? .en : .tr)
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "globe")
                            .font(.system(size: 11.5, weight: .semibold))
                        Text(lang.shortBadge)
                            .font(.system(size: 11.5, weight: .bold))
                    }
                    .foregroundColor(theme.primaryColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(theme.primaryColor.opacity(0.13))
                    )
                }
                .buttonStyle(.plain)
                .help(lang.pick("İngilizceye geç (Switch to English)", "Türkçeye geç (Switch to Turkish)"))
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }

    private var bottomStatusBar: some View {
        let activeCount = model.preferences.templates.filter(\.enabled).count

        return HStack(spacing: 10) {
            Circle()
                .fill(finderEnabled ? Color.green : Color.orange)
                .frame(width: 7, height: 7)

            Text(
                finderEnabled
                    ? lang.pick("Finder eklentisi etkin", "Finder extension active")
                    : lang.pick("Finder eklentisi onay bekliyor", "Finder extension awaiting approval")
            )
            .font(.caption)
            .foregroundColor(.secondary)

            Text("•")
                .font(.caption)
                .foregroundColor(.secondary.opacity(0.5))

            Text(
                model.preferences.showMenuBarIcon
                    ? lang.pick("Üst menüde gösteriliyor", "Pinned to Menu Bar")
                    : lang.pick("Üst menüde gizli", "Hidden from Menu Bar")
            )
            .font(.caption)
            .foregroundColor(.secondary)

            Text("•")
                .font(.caption)
                .foregroundColor(.secondary.opacity(0.5))

            Text(lang.pick("\(activeCount) dosya türü aktif", "\(activeCount) active file types"))
                .font(.caption)
                .foregroundColor(.secondary)

            Spacer()

            HStack(spacing: 5) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 10))
                    .foregroundColor(theme.primaryColor)
                Text(lang.pick("Değişiklikleriniz otomatik kaydedilir.", "Changes are saved automatically."))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 9)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    // MARK: - Tab 1: General (Genel)

    private var generalTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                heroHeaderCard

                if let release = updater.state.availableRelease {
                    updateAvailableBanner(release)
                }

                appearanceAndLanguageCard
                menuBarAndIconsCard
                startupAndUpdatesCard
            }
            .padding(24)
        }
    }

    private var heroHeaderCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            theme.primaryColor.opacity(0.18),
                            theme.secondaryColor.opacity(0.09)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(theme.primaryColor.opacity(0.28), lineWidth: 1)
                )

            HStack(spacing: 18) {
                if let appIcon = NSApp.applicationIconImage {
                    Image(nsImage: appIcon)
                        .resizable()
                        .frame(width: 64, height: 64)
                        .shadow(color: theme.primaryColor.opacity(0.28), radius: 8, x: 0, y: 4)
                }

                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 8) {
                        Text(AppMetadata.appName)
                            .font(.system(size: 22, weight: .bold))

                        Text("v\(AppMetadata.version)")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2.5)
                            .background(Capsule().fill(theme.primaryColor.opacity(0.20)))
                            .foregroundColor(theme.primaryColor)
                    }

                    Text(
                        lang.pick(
                            "Finder’da herhangi bir klasöre sağ tıklayın veya üst menü çubuğunu kullanarak saniyeler içinde yeni dosya oluşturun.",
                            "Right-click inside any folder in Finder or use the top Menu Bar icon to create new files in seconds."
                        )
                    )
                    .font(.callout)
                    .foregroundColor(.secondary)
                }

                Spacer(minLength: 12)

                updateQuickButton
            }
            .padding(18)
        }
    }

    @ViewBuilder
    private var updateQuickButton: some View {
        switch updater.state {
        case .checking:
            HStack(spacing: 7) {
                ProgressView()
                    .controlSize(.small)
                Text(lang.pick("Kontrol ediliyor…", "Checking…"))
                    .font(.caption.weight(.medium))
                    .foregroundColor(.secondary)
            }
        case .upToDate:
            HStack(spacing: 6) {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundColor(.green)
                Text(lang.pick("Güncel Sürüm (v\(AppMetadata.version))", "Up to Date (v\(AppMetadata.version))"))
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(Capsule().fill(Color.green.opacity(0.12)))
        case .updateAvailable(let info):
            Button {
                updater.openUpdate(info)
            } label: {
                Label(
                    lang.pick("v\(info.version) İndir", "Download v\(info.version)"),
                    systemImage: "arrow.down.circle.fill"
                )
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
        case .idle, .failed:
            Button {
                updater.checkForUpdates(userInitiated: true, lang: lang)
            } label: {
                Label(
                    lang.pick("Güncellemeleri Denetle", "Check for Updates"),
                    systemImage: "arrow.triangle.2.circlepath"
                )
            }
            .controlSize(.regular)
        }
    }

    private func updateAvailableBanner(_ release: GitHubReleaseInfo) -> some View {
        SurfaceCard(tint: .green, padding: 14) {
            HStack(spacing: 14) {
                IconBadge(symbol: "sparkles.rectangle.stack.fill", color: .green, size: 36)
                VStack(alignment: .leading, spacing: 3) {
                    Text(
                        lang.pick(
                            "Yeni Güncelleme Mevcut: \(release.title) (v\(release.version))",
                            "New Update Available: \(release.title) (v\(release.version))"
                        )
                    )
                    .font(.subheadline.weight(.bold))

                    if !release.notes.isEmpty {
                        Text(release.notes)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                    }
                }
                Spacer()
                Button(lang.pick("Sürüm Notları", "Release Notes")) {
                    NSWorkspace.shared.open(release.releasePageURL)
                }
                .controlSize(.small)

                Button(lang.pick("Güncellemeyi İndir", "Download Update")) {
                    updater.openUpdate(release)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .controlSize(.small)
            }
        }
    }

    private var appearanceAndLanguageCard: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 14) {
                Text(lang.pick("Dil, Görünüm ve Tema", "Language, Appearance & Theme"))
                    .font(.headline)

                // Language Row
                HStack(spacing: 14) {
                    IconBadge(symbol: "globe", color: theme.primaryColor, size: 32)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(lang.pick("Uygulama Dili", "App Language"))
                            .font(.subheadline.weight(.semibold))
                        Text(
                            lang.pick(
                                "Ayarlar penceresi, üst menü çubuğu ve Finder sağ tık menüsü seçilen dile anında geçer.",
                                "Updates Settings, the top Menu Bar, and Finder’s right-click menu immediately."
                            )
                        )
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }

                    Spacer(minLength: 12)

                    ThemedSegmentedPicker(
                        options: AppLanguage.allCases,
                        selection: Binding(
                            get: { model.preferences.language },
                            set: { model.setLanguage($0) }
                        ),
                        accentColor: theme.primaryColor,
                        label: { $0.displayName(in: lang) }
                    )
                }

                Divider()

                // Appearance Mode Row
                HStack(spacing: 14) {
                    IconBadge(symbol: model.preferences.appearanceMode.symbol, color: .indigo, size: 32)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(lang.pick("Görünüm Modu", "Appearance Mode"))
                            .font(.subheadline.weight(.semibold))
                        Text(
                            lang.pick(
                                "Pencerelerin, dosya kaydetme ekranının ve menülerin açık veya koyu görünümünü belirler.",
                                "Sets Light, Dark, or System appearance across windows, save dialogs, and menus."
                            )
                        )
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }

                    Spacer(minLength: 12)

                    ThemedSegmentedPicker(
                        options: AppAppearanceMode.allCases,
                        selection: $model.preferences.appearanceMode,
                        accentColor: theme.primaryColor,
                        label: { $0.title(in: lang) },
                        symbol: { $0.symbol }
                    )
                }

                Divider()

                // Color & Right-Click Menu Icon Theme Swatches
                VStack(alignment: .leading, spacing: 9) {
                    HStack {
                        Text(lang.pick("Renk ve Sağ Tık Menü Teması", "Accent & Right-Click Menu Theme"))
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Text(
                            lang.pick(
                                "Uygulama vurgularını ve sağ tık menü simgelerini renklendirir",
                                "Styles app accents and Finder right-click menu icons"
                            )
                        )
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }

                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 8),
                            GridItem(.flexible(), spacing: 8),
                            GridItem(.flexible(), spacing: 8)
                        ],
                        spacing: 8
                    ) {
                        ForEach(AppColorTheme.allCases) { item in
                            let isSelected = (model.preferences.colorTheme == item)
                            Button {
                                withAnimation(.easeInOut(duration: 0.18)) {
                                    model.preferences.colorTheme = item
                                }
                            } label: {
                                HStack(spacing: 9) {
                                    Circle()
                                        .fill(
                                            LinearGradient(
                                                colors: [item.primaryColor, item.secondaryColor],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .frame(width: 16, height: 16)

                                    Text(item.title(in: lang))
                                        .font(.caption.weight(isSelected ? .bold : .medium))
                                        .foregroundColor(.primary)
                                        .lineLimit(1)

                                    Spacer(minLength: 0)

                                    if isSelected {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundColor(item.primaryColor)
                                    }
                                }
                                .padding(.horizontal, 11)
                                .padding(.vertical, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(isSelected ? item.primaryColor.opacity(0.14) : Color.primary.opacity(0.04))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .stroke(isSelected ? item.primaryColor : Color.primary.opacity(0.08), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var menuBarAndIconsCard: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(lang.pick("Üst Menü Çubuğu ve Dock Simgesi", "Top Menu Bar & Dock Icon"))
                        .font(.headline)

                    Spacer()

                    if model.preferences.showMenuBarIcon {
                        HStack(spacing: 6) {
                            Text(lang.pick("ÖNİZLEME:", "PREVIEW:"))
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundColor(.secondary)

                            HStack(spacing: 4) {
                                if model.preferences.menuBarIconStyle != .textBadge {
                                    Image(systemName: "doc.badge.plus")
                                        .font(.system(size: 12, weight: .semibold))
                                }
                                if model.preferences.menuBarIconStyle == .iconAndBS {
                                    Text("BS")
                                        .font(.system(size: 11.5, weight: .semibold))
                                } else if model.preferences.menuBarIconStyle == .textBadge {
                                    Text("BS+")
                                        .font(.system(size: 11.5, weight: .bold))
                                }
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3.5)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(Color.primary.opacity(0.09))
                            )
                        }
                    }
                }

                HStack(spacing: 14) {
                    IconBadge(symbol: "menubar.rectangle", color: theme.primaryColor, size: 32)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(lang.pick("Üst menü çubuğunda göster", "Show in Top Menu Bar"))
                            .font(.subheadline.weight(.semibold))
                        Text(
                            lang.pick(
                                "Ekranın sağ üst menü çubuğundan şablonlara, pano kaydına ve ayarlara hızlı erişim sağlar.",
                                "Provides one-click access to templates, clipboard actions, and settings from the macOS Menu Bar."
                            )
                        )
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }

                    Spacer(minLength: 12)

                    if model.preferences.showMenuBarIcon {
                        ThemedSegmentedPicker(
                            options: MenuBarIconStyle.allCases,
                            selection: $model.preferences.menuBarIconStyle,
                            accentColor: theme.primaryColor,
                            label: { $0.title(in: lang) }
                        )
                    }

                    Toggle("", isOn: $model.preferences.showMenuBarIcon)
                        .toggleStyle(.switch)
                        .labelsHidden()
                }

                Divider()

                HStack(spacing: 14) {
                    IconBadge(symbol: "dock.rectangle", color: .teal, size: 32)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(lang.pick("Dock’ta uygulama simgesini göster", "Show App Icon in Dock"))
                            .font(.subheadline.weight(.semibold))
                        Text(
                            lang.pick(
                                "Kapattığınızda, Ayarlar penceresinden çıktığınız an Dock simgesi gizlenir ve kalabalık yapmaz.",
                                "When turned off, the Dock icon hides automatically once you close the Settings window."
                            )
                        )
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }
                    Spacer()
                    Toggle("", isOn: $model.preferences.showDockIcon)
                        .toggleStyle(.switch)
                        .labelsHidden()
                }

                Divider()

                VStack(alignment: .leading, spacing: 10) {
                    Text(
                        lang.pick(
                            "Ayarlara dilediğiniz zaman Finder’da sağ tık → Yeni Dosya → BS: New File Ayarları… yolundan veya Uygulamalar klasöründen yeniden ulaşabilirsiniz.",
                            "You can reopen Settings anytime via Finder right-click → New File → BS: New File Settings… or from your Applications folder."
                        )
                    )
                    .font(.caption)
                    .foregroundColor(.secondary)

                    HStack(spacing: 10) {
                        Button(lang.pick("Yalnızca Üst Menüde Çalıştır", "Run in Menu Bar Only")) {
                            model.preferences.showMenuBarIcon = true
                            model.preferences.showDockIcon = false
                            NotificationCenter.default.post(name: AppNotifications.hideSettings, object: nil)
                        }
                        .controlSize(.small)

                        Button(lang.pick("Simgeleri Gizle ve Pencereyi Kapat", "Hide Icons & Close Window")) {
                            model.preferences.showMenuBarIcon = false
                            model.preferences.showDockIcon = false
                            NotificationCenter.default.post(name: AppNotifications.hideSettings, object: nil)
                        }
                        .controlSize(.small)

                        Spacer()
                    }
                }
            }
        }
    }

    private var startupAndUpdatesCard: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    IconBadge(symbol: "power.circle.fill", color: .green, size: 32)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(lang.pick("Mac açılışında otomatik başlat", "Launch Automatically at Login"))
                            .font(.subheadline.weight(.semibold))
                        Text(localizedLoginStatus)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    Button(lang.pick("Giriş Öğeleri…", "Login Items…")) {
                        SMAppService.openSystemSettingsLoginItems()
                    }
                    .controlSize(.small)

                    Toggle(
                        "",
                        isOn: Binding(
                            get: { loginEnabled },
                            set: { setLogin($0) }
                        )
                    )
                    .toggleStyle(.switch)
                    .labelsHidden()
                }

                Divider()

                HStack(spacing: 14) {
                    IconBadge(symbol: "arrow.triangle.2.circlepath.circle.fill", color: .purple, size: 32)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(
                            lang.pick(
                                "Yeni güncellemeleri otomatik kontrol et",
                                "Check for Updates Automatically"
                            )
                        )
                        .font(.subheadline.weight(.semibold))
                        Text(
                            lang.pick(
                                "Yeni bir güncelleme yayınlandığında uygulama içinde otomatik olarak haber verir.",
                                "Automatically notifies you inside the app when a new release is published on GitHub."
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

    // MARK: - Tab 2: File Types (Dosya Türleri)

    private var templatesTab: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(lang.pick("Dosya Türleri ve Şablonlar", "File Types & Templates"))
                        .font(.title2.bold())
                    Text(
                        lang.pick(
                            "Sağ tık ve üst menüde görmek istediğiniz türleri açın. Başlangıç içeriğini düzenlemek için bir satıra tıklayın.",
                            "Enable the file types you want in your menus. Click any row to customize its starter template."
                        )
                    )
                    .font(.callout)
                    .foregroundColor(.secondary)
                }

                Spacer()

                let enabledCount = model.preferences.templates.filter(\.enabled).count
                Text(lang.pick("\(enabledCount) tür aktif", "\(enabledCount) enabled"))
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(theme.primaryColor.opacity(0.15)))
                    .foregroundColor(theme.primaryColor)
            }

            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Text(lang.pick("Menüde", "Enabled"))
                        .frame(width: 56, alignment: .center)
                    Text(lang.pick("Dosya Türü", "File Type"))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(lang.pick("Varsayılan Dosya Adı", "Default File Name"))
                        .frame(width: 220, alignment: .leading)
                    Text(lang.pick("Uzantı", "Extension"))
                        .frame(width: 96, alignment: .leading)
                }
                .font(.caption.weight(.semibold))
                .foregroundColor(.secondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Color.primary.opacity(0.04))

                Divider()

                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach($model.preferences.templates) { $item in
                            templateRow(for: $item)
                        }
                    }
                    .padding(6)
                }
            }
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor).opacity(0.7))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.primary.opacity(0.09), lineWidth: 1)
            )

            HStack(spacing: 10) {
                Button {
                    addNewTemplate()
                } label: {
                    Label(lang.pick("Yeni Tür Ekle", "Add File Type"), systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                .tint(theme.primaryColor)

                Button {
                    importTemplate()
                } label: {
                    Label(lang.pick("Dosyadan Şablon Ekle…", "Import Template File…"), systemImage: "doc.badge.arrow.up")
                }

                Button {
                    duplicateTemplate()
                } label: {
                    Label(lang.pick("Çoğalt", "Duplicate"), systemImage: "plus.square.on.square")
                }
                .disabled(selected == nil)

                Button(role: .destructive) {
                    removeSelectedTemplate()
                } label: {
                    Label(lang.pick("Sil", "Remove"), systemImage: "trash")
                }
                .disabled(selected == nil)

                Spacer()
            }

            templateInspector
        }
        .padding(24)
    }

    private func templateRow(for item: Binding<FileTemplate>) -> some View {
        let current = item.wrappedValue
        let isSelected = (selected == current.id)
        let accent = FileTypeStyle.accentColor(for: current, theme: theme)
        let rowFill = isSelected ? theme.primaryColor.opacity(0.15) : Color.clear
        let rowStroke = isSelected ? theme.primaryColor.opacity(0.45) : Color.clear

        return HStack(spacing: 12) {
            Toggle(current.title, isOn: item.enabled)
                .toggleStyle(.switch)
                .controlSize(.small)
                .labelsHidden()
                .frame(width: 56, alignment: .center)

            HStack(spacing: 10) {
                IconBadge(symbol: current.symbolName, color: accent, size: 26)
                TextField(lang.pick("Dosya türü adı", "File type name"), text: item.title)
                    .textFieldStyle(.plain)
                    .font(.body.weight(.medium))
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            TextField(lang.pick("Varsayılan ad", "Default name"), text: item.prefix)
                .textFieldStyle(.roundedBorder)
                .frame(width: 220)

            HStack(spacing: 2) {
                Text(".")
                    .foregroundColor(.secondary)
                    .font(.system(.callout, design: .monospaced))
                TextField(lang.pick("uzantı", "ext"), text: item.suffix)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(.callout, design: .monospaced))
            }
            .frame(width: 96)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(rowFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .stroke(rowStroke, lineWidth: 1)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            selected = current.id
        }
    }

    @ViewBuilder
    private var templateInspector: some View {
        if let selectedID = selected,
           let idx = model.preferences.templates.firstIndex(where: { $0.id == selectedID }) {
            let current = model.preferences.templates[idx]
            if current.supportsTextEditing {
                SurfaceCard(padding: 12) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Label(
                                lang.pick(
                                    "Başlangıç İçeriği (\(current.title))",
                                    "Starter Content (\(current.title))"
                                ),
                                systemImage: "text.alignleft"
                            )
                            .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text(
                                lang.pick(
                                    "Boş bırakırsanız boş dosya oluşturulur • {{date}} gibi değişkenler kullanılabilir",
                                    "Leave blank for an empty file • Placeholders like {{date}} are supported"
                                )
                            )
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }

                        TextEditor(text: templateTextBinding(at: idx))
                            .font(.system(.callout, design: .monospaced))
                            .frame(height: 76)
                            .padding(4)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(Color(nsColor: .textBackgroundColor))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(Color.primary.opacity(0.12), lineWidth: 1)
                            )

                        HStack {
                            Toggle(
                                lang.pick(
                                    "Betik dosyalarına otomatik çalıştırma izni ver",
                                    "Make created script files executable automatically"
                                ),
                                isOn: $model.preferences.templates[idx].executable
                            )
                            .toggleStyle(.switch)
                            .controlSize(.small)
                            .font(.callout)

                            Spacer()
                        }
                    }
                }
            } else {
                SurfaceCard(padding: 12) {
                    HStack(spacing: 10) {
                        IconBadge(
                            symbol: current.symbolName,
                            color: FileTypeStyle.accentColor(for: current, theme: theme),
                            size: 28
                        )
                        Text(
                            lang.pick(
                                "Bu tür seçildiğinde, hazır \(current.title) şablonunun birebir kopyası oluşturulur.",
                                "Creating this file type produces an exact copy of the stored \(current.title) template."
                            )
                        )
                        .font(.callout)
                        .foregroundColor(.secondary)
                    }
                }
            }
        } else {
            Text(
                lang.pick(
                    "Word, Excel ve PDF şablonları hazır gelir. Kendi örnek dosyanızı “Dosyadan Şablon Ekle…” ile içeriğiyle birlikte ekleyebilirsiniz.",
                    "Word, Excel, and PDF templates come built-in. Use “Import Template File…” to add any custom document up to 20 MB."
                )
            )
            .font(.caption)
            .foregroundColor(.secondary)
        }
    }

    // MARK: - Tab 3: Finder & Live Right-Click Theme Preview

    private var finderTab: some View {
        let fallbackMenuName = lang.pick("Yeni Dosya", "New File")

        return ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SurfaceCard(tint: finderEnabled ? .green : .orange, padding: 18) {
                    HStack(spacing: 16) {
                        IconBadge(
                            symbol: finderEnabled ? "checkmark.circle.fill" : "exclamationmark.triangle.fill",
                            color: finderEnabled ? .green : .orange,
                            size: 44
                        )

                        VStack(alignment: .leading, spacing: 4) {
                            Text(
                                finderEnabled
                                    ? lang.pick("Finder Eklentisi Kullanıma Hazır", "Finder Extension Is Ready")
                                    : lang.pick("Finder Eklentisini Etkinleştirmeniz Gerekiyor", "Finder Extension Needs to Be Enabled")
                            )
                            .font(.title3.bold())

                            Text(
                                finderEnabled
                                    ? lang.pick(
                                        "Bir klasörün içinde boş alana veya doğrudan klasör simgesine sağ tıklayıp Yeni Dosya menüsünü kullanabilirsiniz.",
                                        "Right-click on empty space inside a folder or directly on a folder icon in Finder to create files."
                                    )
                                    : lang.pick(
                                        "Sistem Ayarları → Genel → Giriş Öğeleri ve Genişletmeler → Finder bölümünden BS: New File eklentisini açın.",
                                        "Open System Settings → General → Login Items & Extensions → Finder and enable BS: New File."
                                    )
                            )
                            .font(.callout)
                            .foregroundColor(.secondary)
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 8) {
                            if !finderEnabled {
                                Button(lang.pick("Eklenti Ayarlarını Aç…", "Open Extension Settings…")) {
                                    NotificationCenter.default.post(name: AppNotifications.openExtensions, object: nil)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(theme.primaryColor)
                            } else {
                                Button(lang.pick("Eklenti Ayarlarını Aç…", "Open Extension Settings…")) {
                                    NotificationCenter.default.post(name: AppNotifications.openExtensions, object: nil)
                                }
                            }

                            Button(lang.pick("Durumu Yenile", "Refresh Status")) {
                                refreshFinder()
                            }
                            .controlSize(.small)
                        }
                    }
                }

                // Menu Title + Full Live Right-Click Submenu Theme Preview
                SurfaceCard {
                    HStack(alignment: .center, spacing: 24) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 12) {
                                IconBadge(symbol: "contextualmenu.and.cursorarrow", color: theme.primaryColor, size: 34)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(lang.pick("Sağ Tık Menüsü Başlığı ve Önizleme", "Right-Click Menu Title & Live Preview"))
                                        .font(.headline)
                                    Text(
                                        lang.pick(
                                            "Finder sağ tık menüsünde görünen başlığı ve simge renk temasını buradan özelleştirebilirsiniz.",
                                            "Customize the title and icon color theme displayed inside Finder’s right-click menu."
                                        )
                                    )
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                }
                            }

                            HStack(spacing: 10) {
                                Text(lang.pick("Menü Başlığı:", "Menu Title:"))
                                    .font(.subheadline.weight(.medium))
                                TextField(fallbackMenuName, text: $model.preferences.menuTitle)
                                    .textFieldStyle(.roundedBorder)
                                    .frame(width: 210)
                            }

                            HStack(spacing: 7) {
                                ForEach(AppColorTheme.allCases) { item in
                                    let active = (model.preferences.colorTheme == item)
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.18)) {
                                            model.preferences.colorTheme = item
                                        }
                                    } label: {
                                        Circle()
                                            .fill(
                                                LinearGradient(
                                                    colors: [item.primaryColor, item.secondaryColor],
                                                    startPoint: .topLeading,
                                                    endPoint: .bottomTrailing
                                                )
                                            )
                                            .frame(width: 20, height: 20)
                                            .overlay(
                                                Circle()
                                                    .stroke(Color.white, lineWidth: active ? 2.2 : 0)
                                            )
                                            .shadow(color: item.primaryColor.opacity(active ? 0.5 : 0), radius: 4)
                                    }
                                    .buttonStyle(.plain)
                                    .help(item.title(in: lang))
                                }

                                Text(theme.title(in: lang))
                                    .font(.caption.weight(.semibold))
                                    .foregroundColor(.secondary)
                                    .padding(.leading, 4)
                            }
                        }

                        Spacer()

                        ThemedContextMenuPreview(
                            menuTitle: model.preferences.menuTitle,
                            templates: model.preferences.templates,
                            theme: theme,
                            lang: lang
                        )
                    }
                }

                // Watched Folders Card
                SurfaceCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(lang.pick("Sağ Tık Menüsünün Etkin Olduğu Klasörler", "Active Folders for Right-Click Menu"))
                                    .font(.headline)
                                Text(
                                    lang.pick(
                                        "Aşağıdaki klasörlerde ve tüm alt klasörlerinde sağ tık menüsü otomatik olarak görünür.",
                                        "The right-click menu is enabled inside all listed folders and their subfolders."
                                    )
                                )
                                .font(.callout)
                                .foregroundColor(.secondary)
                            }

                            Spacer()

                            Button {
                                addFolder()
                            } label: {
                                Label(lang.pick("Klasör Ekle…", "Add Folder…"), systemImage: "folder.badge.plus")
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(theme.primaryColor)
                        }

                        VStack(spacing: 8) {
                            ForEach(model.preferences.folders, id: \.self) { folderPath in
                                HStack(spacing: 12) {
                                    IconBadge(
                                        symbol: folderPath == "/Volumes" ? "externaldrive.fill" : "folder.fill",
                                        color: folderPath == "/Volumes" ? .teal : theme.primaryColor,
                                        size: 30
                                    )

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(folderLabel(folderPath))
                                            .font(.subheadline.weight(.semibold))
                                        Text(folderPath)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                            .textSelection(.enabled)
                                    }

                                    Spacer()

                                    Button {
                                        model.preferences.folders.removeAll { $0 == folderPath }
                                    } label: {
                                        Image(systemName: "minus.circle.fill")
                                            .font(.system(size: 16))
                                            .foregroundColor(.secondary.opacity(0.8))
                                    }
                                    .buttonStyle(.plain)
                                    .help(lang.pick("Listeden çıkar", "Remove from active folders"))
                                }
                                .padding(10)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(Color.primary.opacity(0.04))
                                )
                            }
                        }

                        Text(
                            lang.pick(
                                "Bir klasörü listeden çıkarmak dosyalarınıza dokunmaz. iCloud Drive gibi bulut klasörlerinde Finder araç çubuğu düğmesini veya üst menü simgesini de kullanabilirsiniz.",
                                "Removing a folder here never deletes your files. For iCloud Drive or cloud-synced folders, you can also use the Finder toolbar button or top Menu Bar icon."
                            )
                        )
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }
                }
            }
            .padding(24)
        }
    }

    // MARK: - Tab 4: Behavior (Davranış)

    private var behaviorTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(lang.pick("Çalışma Davranışı ve Otomasyon", "Workflow & Automation"))
                    .font(.title2.bold())

                SurfaceCard {
                    VStack(alignment: .leading, spacing: 14) {
                        Text(lang.pick("Dosya Oluşturulduktan Sonra", "After Creating a File"))
                            .font(.headline)

                        HStack(spacing: 12) {
                            IconBadge(symbol: "magnifyingglass.circle.fill", color: theme.primaryColor, size: 32)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(lang.pick("Oluşturulan dosyayı Finder’da seçili göster", "Reveal Created File in Finder"))
                                    .font(.subheadline.weight(.medium))
                                Text(
                                    lang.pick(
                                        "Kaydedilen dosyayı Finder penceresinde otomatik olarak vurgular.",
                                        "Automatically highlights the newly created file inside Finder."
                                    )
                                )
                                .font(.caption)
                                .foregroundColor(.secondary)
                            }
                            Spacer()
                            Toggle("", isOn: $model.preferences.reveal)
                                .toggleStyle(.switch)
                                .labelsHidden()
                        }

                        Divider()

                        HStack(spacing: 12) {
                            IconBadge(symbol: "arrow.up.forward.app.fill", color: .indigo, size: 32)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(
                                    lang.pick(
                                        "Oluşturulan dosyayı varsayılan uygulamasıyla aç",
                                        "Open Created File in Default App"
                                    )
                                )
                                .font(.subheadline.weight(.medium))
                                Text(
                                    lang.pick(
                                        "Dosyayı kaydettikten hemen sonra düzenleyebilmeniz için ilgili uygulamada açar.",
                                        "Opens the file right away in its default editor after saving."
                                    )
                                )
                                .font(.caption)
                                .foregroundColor(.secondary)
                            }
                            Spacer()
                            Toggle("", isOn: $model.preferences.openAfterCreation)
                                .toggleStyle(.switch)
                                .labelsHidden()
                        }

                        Text(
                            lang.pick(
                                "Üzerine yazma koruması: Klasörde aynı isimde bir dosya varsa mevcut dosyanız korunur ve yeni bir ad seçmeniz istenir.",
                                "Overwrite protection: Existing files with the same name are never overwritten; you will be asked to choose a different name."
                            )
                        )
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }
                }

                SurfaceCard {
                    HStack(spacing: 14) {
                        IconBadge(symbol: "doc.on.clipboard.fill", color: .orange, size: 36)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(lang.pick("Panodan Doğrudan Dosyaya Kaydetme", "Save Clipboard Contents to File"))
                                .font(.headline)
                            Text(
                                lang.pick(
                                    "Kopyaladığınız metni .txt, görseli ise .png dosyası olarak kaydetme seçeneklerini menülere ekler. Pano içeriğiniz yalnızca bu seçeneklere tıkladığınızda okunur.",
                                    "Adds “Save Copied Text (.txt)” and “Save Copied Image (.png)” actions to menus. Your clipboard is read only when you click one of these options."
                                )
                            )
                            .font(.callout)
                            .foregroundColor(.secondary)
                        }

                        Spacer()

                        Toggle("", isOn: $model.preferences.clipboardActions)
                            .toggleStyle(.switch)
                            .labelsHidden()
                    }
                }

                SurfaceCard {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 14) {
                            IconBadge(symbol: "calendar.badge.clock", color: .purple, size: 36)

                            VStack(alignment: .leading, spacing: 4) {
                                Text(
                                    lang.pick(
                                        "Akıllı Tarih ve Metin Değişkenleri",
                                        "Smart Date & Text Placeholders"
                                    )
                                )
                                .font(.headline)
                                Text(
                                    lang.pick(
                                        "Hem Dosya Türleri’ndeki varsayılan adlarda hem de kaydetme penceresinde yazdığınız dosya adında (ör. Not-{{date}} veya Not-{{tarih}}) tarih, saat ve kullanıcı adını otomatik doldurur.",
                                        "Automatically expands date, time, or username both in default template filenames and directly inside the Save dialog (e.g. Note-{{date}})."
                                    )
                                )
                                .font(.callout)
                                .foregroundColor(.secondary)
                            }

                            Spacer()

                            Toggle("", isOn: $model.preferences.expandVariables)
                                .toggleStyle(.switch)
                                .labelsHidden()
                        }

                        Divider()

                        HStack {
                            Text(
                                lang.pick(
                                    "Kullanılabilir değişkenler (kopyalamak için karta tıklayın)",
                                    "Available placeholders (click any card to copy)"
                                )
                            )
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.secondary)

                            Spacer()

                            if let copiedToken {
                                Text(lang.pick("\(copiedToken) kopyalandı!", "\(copiedToken) copied!"))
                                    .font(.caption.weight(.semibold))
                                    .foregroundColor(.green)
                                    .transition(.opacity)
                            }
                        }

                        let sampleDate = Date()
                        let chips: [(token: String, label: String, example: String)] = [
                            ("{{date}}", lang.pick("Günün tarihi", "Current date"), TemplateVariables.expand("{{date}}", date: sampleDate)),
                            ("{{time}}", lang.pick("Anlık saat", "Current time"), TemplateVariables.expand("{{time}}", date: sampleDate)),
                            ("{{year}}", lang.pick("Bulunulan yıl", "Current year"), TemplateVariables.expand("{{year}}", date: sampleDate)),
                            ("{{user}}", lang.pick("Mac kullanıcı adı", "macOS username"), NSUserName()),
                            ("{{uuid}}", lang.pick("Benzersiz kimlik", "Unique ID (UUID)"), String(UUID().uuidString.prefix(8)) + "…"),
                            ("{{filename}}", lang.pick("Dosya adı (şablon içinde)", "File name (in content)"), lang.pick("Notlar.md", "Notes.md"))
                        ]

                        LazyVGrid(
                            columns: [
                                GridItem(.flexible(), spacing: 10),
                                GridItem(.flexible(), spacing: 10),
                                GridItem(.flexible(), spacing: 10)
                            ],
                            spacing: 10
                        ) {
                            ForEach(chips, id: \.token) { chip in
                                Button {
                                    NSPasteboard.general.clearContents()
                                    NSPasteboard.general.setString(chip.token, forType: .string)
                                    withAnimation {
                                        copiedToken = chip.token
                                    }
                                } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack {
                                            Text(chip.token)
                                                .font(.system(.caption, design: .monospaced).weight(.bold))
                                                .foregroundColor(theme.primaryColor)
                                            Spacer()
                                            Image(systemName: "doc.on.doc")
                                                .font(.system(size: 10))
                                                .foregroundColor(.secondary)
                                        }
                                        Text(chip.label)
                                            .font(.caption.weight(.medium))
                                            .foregroundColor(.primary)
                                        Text(lang.pick("Örnek: \(chip.example)", "Example: \(chip.example)"))
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                            .lineLimit(1)
                                    }
                                    .padding(10)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(Color.primary.opacity(0.045))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        // Live Interactive Filename Expansion Preview
                        HStack(spacing: 10) {
                            Text(lang.pick("Canlı Test:", "Live Test:"))
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.secondary)

                            TextField("Not-{{date}}.txt", text: $samplePattern)
                                .textFieldStyle(.roundedBorder)
                                .font(.system(.caption, design: .monospaced))
                                .frame(width: 210)

                            Image(systemName: "arrow.right")
                                .font(.caption.weight(.bold))
                                .foregroundColor(theme.primaryColor)

                            Text(
                                model.preferences.expandVariables
                                    ? TemplateVariables.expand(samplePattern, filename: samplePattern, date: sampleDate)
                                    : samplePattern
                            )
                            .font(.system(.caption, design: .monospaced).weight(.semibold))
                            .foregroundColor(theme.primaryColor)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(theme.primaryColor.opacity(0.12))
                            )
                            .lineLimit(1)

                            Spacer()
                        }

                        Text(
                            lang.pick(
                                "Word, Excel, PDF belgeleri ve panodan kaydedilen görseller orijinal yapıları bozulmadan kaydedilir.",
                                "Word, Excel, PDF documents and saved clipboard images are preserved in their original format."
                            )
                        )
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }
                }
            }
            .padding(24)
        }
    }

    // MARK: - Tab 5: About, GitHub Updates & Contact (Hakkında)

    private var aboutTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // App Identity Hero Card
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    theme.primaryColor.opacity(0.20),
                                    theme.secondaryColor.opacity(0.10)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(theme.primaryColor.opacity(0.26), lineWidth: 1)
                        )

                    HStack(spacing: 20) {
                        if let appIcon = NSApp.applicationIconImage {
                            Image(nsImage: appIcon)
                                .resizable()
                                .frame(width: 76, height: 76)
                                .shadow(color: theme.primaryColor.opacity(0.32), radius: 10, x: 0, y: 4)
                        }

                        VStack(alignment: .leading, spacing: 7) {
                            HStack(spacing: 8) {
                                Text(AppMetadata.appName)
                                    .font(.system(size: 24, weight: .bold))

                                Text("v\(AppMetadata.version)")
                                    .font(.caption.weight(.bold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(theme.primaryColor.opacity(0.22)))
                                    .foregroundColor(theme.primaryColor)

                                Text(lang.pick("MIT Açık Kaynak", "MIT Open Source"))
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(Color.green.opacity(0.16)))
                                    .foregroundColor(.green)
                            }

                            Text(
                                lang.pick(
                                    "macOS için ücretsiz, %100 yerel ve açık kaynaklı Finder sağ tık & üst menü dosya oluşturma aracı.",
                                    "Free, 100% local, open-source Finder right-click and Menu Bar file creation utility for macOS."
                                )
                            )
                            .font(.body)
                            .foregroundColor(.secondary)

                            Text("\(AppMetadata.organization) • \(AppMetadata.developer)")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.secondary)
                        }

                        Spacer()
                    }
                    .padding(20)
                }

                // GitHub Software Update Card
                githubUpdateCard

                // Developer, GitHub & Contact Email Card
                SurfaceCard {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text(lang.pick("Geliştirici ve Açık Kaynak Bağlantıları", "Developer & Open Source Links"))
                                .font(.headline)

                            Spacer()

                            if let copiedContactField {
                                Text(lang.pick("\(copiedContactField) kopyalandı!", "\(copiedContactField) copied!"))
                                    .font(.caption.weight(.semibold))
                                    .foregroundColor(.green)
                            }
                        }

                        HStack(spacing: 14) {
                            IconBadge(symbol: "person.crop.square.fill", color: .indigo, size: 36)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(lang.pick("Geliştirici", "Developer"))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text("\(AppMetadata.developer)  •  \(AppMetadata.organization)")
                                    .font(.subheadline.weight(.semibold))
                            }
                            Spacer()
                            Button {
                                NSWorkspace.shared.open(AppMetadata.githubRepoURL)
                            } label: {
                                Label(lang.pick("Kaynak Kodu (GitHub)", "Source Code (GitHub)"), systemImage: "star")
                            }
                            .controlSize(.small)
                        }

                        Divider()

                        HStack(spacing: 14) {
                            IconBadge(symbol: "chevron.left.forwardslash.chevron.right", color: theme.primaryColor, size: 36)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(lang.pick("GitHub Profili", "GitHub Profile"))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text(AppMetadata.githubProfileURL.absoluteString)
                                    .font(.system(.subheadline, design: .monospaced).weight(.medium))
                                    .textSelection(.enabled)
                            }

                            Spacer()

                            Button {
                                copyContactValue(AppMetadata.githubProfileURL.absoluteString, label: "GitHub")
                            } label: {
                                Label(lang.pick("Kopyala", "Copy"), systemImage: "doc.on.doc")
                            }
                            .controlSize(.small)

                            Button {
                                NSWorkspace.shared.open(AppMetadata.githubProfileURL)
                            } label: {
                                Label(lang.pick("GitHub’ı Aç", "Open GitHub"), systemImage: "arrow.up.right.square")
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(theme.primaryColor)
                            .controlSize(.small)
                        }

                        Divider()

                        HStack(spacing: 14) {
                            IconBadge(symbol: "envelope.fill", color: .purple, size: 36)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(lang.pick("İletişim ve Geri Bildirim", "Contact & Feedback"))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text(AppMetadata.contactEmail)
                                    .font(.system(.subheadline, design: .monospaced).weight(.medium))
                                    .textSelection(.enabled)
                            }

                            Spacer()

                            Button {
                                copyContactValue(
                                    AppMetadata.contactEmail,
                                    label: lang.pick("E-posta adresi", "Email address")
                                )
                            } label: {
                                Label(lang.pick("Kopyala", "Copy"), systemImage: "doc.on.doc")
                            }
                            .controlSize(.small)

                            Button {
                                NSWorkspace.shared.open(AppMetadata.mailtoURL)
                            } label: {
                                Label(lang.pick("E-posta Gönder", "Send Email"), systemImage: "paperplane.fill")
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(theme.primaryColor)
                            .controlSize(.small)
                        }
                    }
                }

                // Diagnostics & Maintenance Card
                SurfaceCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(lang.pick("Sistem Özeti ve Araçlar", "System Summary & Tools"))
                            .font(.headline)

                        HStack(spacing: 12) {
                            diagnosticPill(
                                symbol: finderEnabled ? "checkmark.circle.fill" : "exclamationmark.triangle.fill",
                                color: finderEnabled ? .green : .orange,
                                title: lang.pick("Finder Eklentisi", "Finder Extension"),
                                value: finderEnabled
                                    ? lang.pick("Etkin", "Active")
                                    : lang.pick("Kapalı", "Disabled")
                            )

                            diagnosticPill(
                                symbol: "paintpalette.fill",
                                color: theme.primaryColor,
                                title: lang.pick("Seçili Tema", "Active Theme"),
                                value: theme.title(in: lang)
                            )

                            diagnosticPill(
                                symbol: "globe",
                                color: .teal,
                                title: lang.pick("Uygulama Dili", "Language"),
                                value: lang.isTurkish ? "Türkçe" : "English"
                            )
                        }

                        Divider()

                        HStack(spacing: 10) {
                            if let settingsURL = SettingsStore.url {
                                Button {
                                    let folder = settingsURL.deletingLastPathComponent()
                                    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                                    if FileManager.default.fileExists(atPath: settingsURL.path) {
                                        NSWorkspace.shared.activateFileViewerSelecting([settingsURL])
                                    } else {
                                        NSWorkspace.shared.open(folder)
                                    }
                                } label: {
                                    Label(
                                        lang.pick("Ayar Klasörünü Göster", "Show Settings Folder"),
                                        systemImage: "folder"
                                    )
                                }
                            }

                            Button {
                                NotificationCenter.default.post(name: AppNotifications.replayWelcome, object: nil)
                            } label: {
                                Label(
                                    lang.pick("Karşılama Rehberini Göster", "Show Welcome Guide"),
                                    systemImage: "sparkles"
                                )
                            }

                            Spacer()

                            Button(role: .destructive) {
                                model.resetDefaults()
                            } label: {
                                Label(
                                    lang.pick("Varsayılan Ayarlara Dön", "Reset to Defaults"),
                                    systemImage: "arrow.counterclockwise"
                                )
                            }
                        }
                    }
                }
            }
            .padding(24)
        }
    }

    private var githubUpdateCard: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 14) {
                    IconBadge(symbol: "arrow.triangle.2.circlepath.circle.fill", color: .green, size: 36)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(lang.pick("Yazılım Güncelleme (GitHub)", "Software Updates (GitHub)"))
                            .font(.headline)

                        switch updater.state {
                        case .idle:
                            Text(
                                lang.pick(
                                    "Yüklü sürüm: v\(AppMetadata.version). Yeni sürüm yayınlanıp yayınlanmadığını GitHub üzerinden kontrol edebilirsiniz.",
                                    "Installed version: v\(AppMetadata.version). Check GitHub Releases for newer updates anytime."
                                )
                            )
                            .font(.callout)
                            .foregroundColor(.secondary)

                        case .checking:
                            Text(
                                lang.pick(
                                    "GitHub üzerinden yeni sürüm kontrol ediliyor…",
                                    "Checking GitHub Releases for updates…"
                                )
                            )
                            .font(.callout)
                            .foregroundColor(.secondary)

                        case .upToDate:
                            Text(
                                lang.pick(
                                    "Harika! BS: New File güncel (v\(AppMetadata.version)).",
                                    "BS: New File is up to date (v\(AppMetadata.version))."
                                )
                            )
                            .font(.callout)
                            .foregroundColor(.green)

                        case .updateAvailable(let info):
                            Text(
                                lang.pick(
                                    "Yeni sürüm hazır: v\(info.version) (\(info.title)).",
                                    "New version available: v\(info.version) (\(info.title))."
                                )
                            )
                            .font(.callout.weight(.semibold))
                            .foregroundColor(.green)

                        case .failed(let message):
                            Text(message)
                                .font(.callout)
                                .foregroundColor(.orange)
                        }
                    }

                    Spacer()

                    Button(lang.pick("Tüm Sürümler", "All Releases")) {
                        updater.openReleasesPage()
                    }
                    .controlSize(.small)

                    if let release = updater.state.availableRelease {
                        Button(lang.pick("v\(release.version) İndir", "Download v\(release.version)")) {
                            updater.openUpdate(release)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.green)
                        .controlSize(.small)
                    } else {
                        Button {
                            updater.checkForUpdates(userInitiated: true, lang: lang)
                        } label: {
                            if updater.state == .checking {
                                ProgressView().controlSize(.small)
                            } else {
                                Label(
                                    lang.pick("Şimdi Denetle", "Check Now"),
                                    systemImage: "arrow.clockwise"
                                )
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(theme.primaryColor)
                        .controlSize(.small)
                        .disabled(updater.state == .checking)
                    }
                }
            }
        }
    }

    private func diagnosticPill(symbol: String, color: Color, title: String, value: String) -> some View {
        HStack(spacing: 10) {
            IconBadge(symbol: symbol, color: color, size: 28)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(value)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.primary.opacity(0.04))
        )
    }

    private func copyContactValue(_ value: String, label: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(value, forType: .string)
        withAnimation {
            copiedContactField = label
        }
    }

    // MARK: - Actions & Helpers

    private var localizedLoginStatus: String {
        switch SMAppService.mainApp.status {
        case .enabled:
            return lang.pick(
                "Oturum açtığınızda pencere açmadan arka planda hazır başlar.",
                "Starts silently in the background whenever you sign in."
            )
        case .requiresApproval:
            return lang.pick(
                "Sistem Ayarları → Giriş Öğeleri bölümünde onayınızı bekliyor.",
                "Awaiting your approval under System Settings → Login Items."
            )
        case .notRegistered:
            return lang.pick(
                "Kapalı; yalnızca siz açtığınızda çalışır.",
                "Off; runs only when you open the app."
            )
        case .notFound:
            return lang.pick(
                "Etkinleştirmek için uygulamayı Uygulamalar (/Applications) klasöründen çalıştırın.",
                "Move the app to /Applications and launch it there to enable Login Items."
            )
        @unknown default:
            return lang.pick(
                "Başlangıç durumunu Sistem Ayarları → Giriş Öğeleri’nden yönetebilirsiniz.",
                "Manage startup behavior under System Settings → Login Items."
            )
        }
    }

    private func refreshLogin() {
        let status = SMAppService.mainApp.status
        loginEnabled = (status == .enabled || status == .requiresApproval)
    }

    private func setLogin(_ enable: Bool) {
        let service = SMAppService.mainApp
        do {
            if enable {
                try service.register()
            } else {
                try service.unregister()
            }
            model.error = nil
        } catch {
            model.error = lang.pick(
                "Başlangıç tercihi güncellenemedi. Uygulamayı Uygulamalar klasörüne taşıyıp tekrar deneyin.",
                "Could not update Login Item setting. Make sure the app is inside /Applications and try again."
            )
        }
        refreshLogin()
    }

    private func refreshFinder() {
        finderEnabled = FIFinderSyncController.isExtensionEnabled
        model.persist()
    }

    private func folderLabel(_ path: String) -> String {
        switch path {
        case "/Users":
            return lang.pick("Kullanıcı Klasörleri", "User Folders")
        case "/Volumes":
            return lang.pick("Harici ve Bağlı Diskler", "External & Mounted Drives")
        default:
            let displayName = FileManager.default.displayName(atPath: path)
            return displayName.isEmpty ? URL(fileURLWithPath: path).lastPathComponent : displayName
        }
    }

    private func addFolder() {
        let panel = NSOpenPanel()
        panel.appearance = model.preferences.appearanceMode.nsAppearance
        panel.title = lang.pick("Sağ tık menüsünün etkinleşeceği klasörü seçin", "Choose a Folder for the Right-Click Menu")
        panel.prompt = lang.pick("Klasörü Ekle", "Add Folder")
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = false

        if panel.runModal() == .OK, let folderURL = panel.url {
            let cleanPath = folderURL.standardizedFileURL.path
            if !model.preferences.folders.contains(cleanPath) {
                model.preferences.folders.append(cleanPath)
            }
        }
    }

    private func addNewTemplate() {
        let newTemplate = FileTemplate(
            enabled: true,
            title: lang.pick("Yeni Dosya Türü", "New File Type"),
            prefix: lang.pick("Yeni Dosya", "New File"),
            suffix: "txt",
            executable: false,
            content: Data()
        )
        model.preferences.templates.append(newTemplate)
        selected = newTemplate.id
    }

    private func importTemplate() {
        let panel = NSOpenPanel()
        panel.appearance = model.preferences.appearanceMode.nsAppearance
        panel.title = lang.pick(
            "Şablon olarak kullanılacak örnek dosyayı seçin",
            "Choose a Sample File to Import as a Template"
        )
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false

        guard panel.runModal() == .OK, let sourceURL = panel.url else {
            return
        }

        do {
            let values = try sourceURL.resourceValues(forKeys: [.fileSizeKey])
            if let size = values.fileSize, size > 20 * 1024 * 1024 {
                model.error = lang.pick(
                    "Seçilen dosya çok büyük. Lütfen 20 MB veya daha küçük bir şablon dosyası seçin.",
                    "The selected file is too large. Please choose a template file under 20 MB."
                )
                return
            }

            let fileData = try Data(contentsOf: sourceURL)
            let ext = sourceURL.pathExtension
            let baseName = sourceURL.deletingPathExtension().lastPathComponent
            let cleanBase = baseName.isEmpty ? lang.pick("Yeni Belge", "New Document") : baseName

            let imported = FileTemplate(
                enabled: true,
                title: cleanBase,
                prefix: cleanBase,
                suffix: ext,
                executable: false,
                content: fileData
            )
            model.preferences.templates.append(imported)
            selected = imported.id
            model.error = nil
        } catch {
            model.error = lang.pick(
                "Şablon dosyası içe aktarılamadı. Farklı bir dosya seçip tekrar deneyin.",
                "Could not import template file. Please try selecting another file."
            )
        }
    }

    private func duplicateTemplate() {
        guard let selectedID = selected,
              let index = model.preferences.templates.firstIndex(where: { $0.id == selectedID }) else {
            return
        }
        var copy = model.preferences.templates[index]
        copy.id = UUID().uuidString
        copy.title = lang.pick("\(copy.title) Kopyası", "\(copy.title) Copy")
        model.preferences.templates.insert(copy, at: index + 1)
        selected = copy.id
    }

    private func removeSelectedTemplate() {
        guard let selectedID = selected else { return }
        model.preferences.templates.removeAll { $0.id == selectedID }
        selected = nil
    }

    private func templateTextBinding(at index: Int) -> Binding<String> {
        Binding(
            get: {
                guard model.preferences.templates.indices.contains(index) else { return "" }
                return String(data: model.preferences.templates[index].content, encoding: .utf8) ?? ""
            },
            set: { newText in
                guard model.preferences.templates.indices.contains(index) else { return }
                model.preferences.templates[index].content = Data(newText.utf8)
            }
        )
    }
}
