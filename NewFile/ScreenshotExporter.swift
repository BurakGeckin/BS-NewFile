import AppKit
import SwiftUI

enum ScreenshotExporter {
    @MainActor
    static func exportAll(to directoryPath: String) {
        let outDir = URL(fileURLWithPath: directoryPath, isDirectory: true)
        try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

        // Ensure crisp AppIcon is loaded even when binary is invoked directly from CLI
        let resolvedAppIcon: NSImage? = {
            if let named = NSImage(named: "AppIcon") {
                return named
            }
            if let icnsURL = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
               let fromURL = NSImage(contentsOf: icnsURL) {
                return fromURL
            }
            let workspaceIcon = URL(fileURLWithPath: directoryPath)
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .appendingPathComponent("Resources/AppIcon.icns")
            if let fallback = NSImage(contentsOf: workspaceIcon) {
                return fallback
            }
            return NSApp.applicationIconImage
        }()

        if let resolvedAppIcon {
            NSApp.applicationIconImage = resolvedAppIcon
        }

        NSApp.appearance = NSAppearance(named: .darkAqua)

        var cleanPrefs = Preferences(
            language: .tr,
            appearanceMode: .dark,
            colorTheme: .multicolor,
            autoCheckUpdates: true,
            v1IntroductionShown: true
        )
        BuiltinTemplateLocalization.localizeDefaults(in: &cleanPrefs, to: .tr)
        let model = SettingsModel(previewPreferences: cleanPrefs)
        let updater = UpdateChecker()

        // 0. GitHub Hero Banner
        captureHostingViewPNG(
            view: GitHubHeroBannerView(prefs: cleanPrefs, iconImage: resolvedAppIcon)
                .environment(\.colorScheme, .dark),
            size: CGSize(width: 1280, height: 420),
            to: outDir.appendingPathComponent("hero-banner.png")
        )

        // 1. Tab 1: General & Themes
        captureWindowFramePNG(
            title: "BS: New File v1.0 — Ayarlar",
            content: PreferencesView(
                model: model,
                updater: updater,
                initialTab: .general,
                previewFinderEnabled: true
            ),
            size: CGSize(width: 980, height: 760),
            to: outDir.appendingPathComponent("01-general-themes.png")
        )

        // 2. Tab 2: File Types & Starter Content Editor
        captureWindowFramePNG(
            title: "BS: New File v1.0 — Dosya Türleri ve Şablonlar",
            content: PreferencesView(
                model: model,
                updater: updater,
                initialTab: .templates,
                initialSelectedTemplateID: "builtin.markdown",
                previewFinderEnabled: true
            ),
            size: CGSize(width: 980, height: 700),
            to: outDir.appendingPathComponent("02-file-types.png")
        )

        // 3. Tab 3: Finder & Live Right-Click Menu Preview
        captureWindowFramePNG(
            title: "BS: New File v1.0 — Finder Sağ Tık Ayarları",
            content: PreferencesView(
                model: model,
                updater: updater,
                initialTab: .finder,
                previewFinderEnabled: true
            ),
            size: CGSize(width: 980, height: 670),
            to: outDir.appendingPathComponent("03-finder-preview.png")
        )

        // 4. Tab 4: Behavior & Smart Placeholders
        captureWindowFramePNG(
            title: "BS: New File v1.0 — Çalışma Davranışı ve Otomasyon",
            content: PreferencesView(
                model: model,
                updater: updater,
                initialTab: .behavior,
                previewFinderEnabled: true
            ),
            size: CGSize(width: 980, height: 720),
            to: outDir.appendingPathComponent("04-behavior-variables.png")
        )

        // 5. Tab 5: About, GitHub Updates & Contact
        captureWindowFramePNG(
            title: "BS: New File v1.0 — Hakkında ve Güncellemeler",
            content: PreferencesView(
                model: model,
                updater: updater,
                initialTab: .about,
                previewFinderEnabled: true
            ),
            size: CGSize(width: 980, height: 730),
            to: outDir.appendingPathComponent("05-about-updates.png")
        )

        // 6. Welcome Tour Card
        captureWindowFramePNG(
            title: "BS: New File v1.0 — Karşılama Rehberi",
            content: OnboardingView(model: model, onComplete: {}),
            size: CGSize(width: 780, height: 555),
            to: outDir.appendingPathComponent("06-welcome-tour.png")
        )
    }

    @MainActor
    private static func captureWindowFramePNG<V: View>(
        title: String,
        content: V,
        size: CGSize,
        to url: URL
    ) {
        let totalSize = CGSize(width: size.width + 48, height: size.height + 84)
        let framed = MacWindowFrameWrapper(title: title) {
            content
                .frame(width: size.width, height: size.height)
        }
        .environment(\.colorScheme, .dark)
        .tint(AppColorTheme.multicolor.primaryColor)

        captureHostingViewPNG(view: framed, size: totalSize, to: url)
    }

    @MainActor
    private static func captureHostingViewPNG<V: View>(
        view: V,
        size: CGSize,
        to url: URL
    ) {
        let offscreenWindow = NSWindow(
            contentRect: NSRect(origin: NSRect(x: -10000, y: -10000, width: size.width, height: size.height).origin, size: size),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        offscreenWindow.appearance = NSAppearance(named: .darkAqua)
        offscreenWindow.isOpaque = false
        offscreenWindow.backgroundColor = .clear

        let hosting = NSHostingView(
            rootView: view.frame(width: size.width, height: size.height)
        )
        hosting.frame = NSRect(origin: .zero, size: size)
        hosting.appearance = NSAppearance(named: .darkAqua)
        offscreenWindow.contentView = hosting

        // Lay out all AppKit-backed subviews (NSScrollView, NSTextView, NSSwitch, NSTextField)
        hosting.layoutSubtreeIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.15))
        hosting.layoutSubtreeIfNeeded()

        let bounds = hosting.bounds
        let scale: CGFloat = 2.0
        let pixelW = Int(bounds.width * scale)
        let pixelH = Int(bounds.height * scale)

        if let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pixelW,
            pixelsHigh: pixelH,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) {
            rep.size = bounds.size
            hosting.cacheDisplay(in: bounds, to: rep)
            if let png = rep.representation(using: .png, properties: [:]) {
                try? png.write(to: url, options: .atomic)
            }
        }

        offscreenWindow.orderOut(nil)
    }
}

private struct MacWindowFrameWrapper<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.06, green: 0.09, blue: 0.16),
                    Color(red: 0.09, green: 0.13, blue: 0.22),
                    Color(red: 0.05, green: 0.08, blue: 0.14)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(spacing: 0) {
                ZStack {
                    HStack(spacing: 8) {
                        Circle().fill(Color(red: 1.0, green: 0.37, blue: 0.34)).frame(width: 12, height: 12)
                        Circle().fill(Color(red: 1.0, green: 0.74, blue: 0.18)).frame(width: 12, height: 12)
                        Circle().fill(Color(red: 0.16, green: 0.78, blue: 0.25)).frame(width: 12, height: 12)
                        Spacer()
                    }
                    .padding(.horizontal, 16)

                    Text(title)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(.white.opacity(0.78))
                }
                .frame(height: 36)
                .background(Color(red: 0.14, green: 0.15, blue: 0.18))

                Divider().overlay(Color.white.opacity(0.08))

                content()
                    .background(Color(red: 0.11, green: 0.12, blue: 0.14))
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.white.opacity(0.16), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.55), radius: 22, x: 0, y: 12)
            .padding(24)
        }
    }
}

private struct GitHubHeroBannerView: View {
    let prefs: Preferences
    let iconImage: NSImage?

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.08, blue: 0.16),
                    Color(red: 0.08, green: 0.16, blue: 0.32),
                    Color(red: 0.06, green: 0.11, blue: 0.22)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [Color(red: 0.20, green: 0.56, blue: 1.0).opacity(0.28), .clear],
                center: .topLeading,
                startRadius: 10,
                endRadius: 520
            )

            RadialGradient(
                colors: [Color(red: 0.12, green: 0.78, blue: 0.56).opacity(0.22), .clear],
                center: .bottomTrailing,
                startRadius: 10,
                endRadius: 480
            )

            HStack(alignment: .center, spacing: 36) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 10) {
                        Text("BURAK SOFTWARE  •  OPEN SOURCE FOR MACOS")
                            .font(.system(size: 11.5, weight: .bold))
                            .tracking(1.4)
                            .foregroundColor(Color(red: 0.38, green: 0.74, blue: 1.0))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(
                                Capsule()
                                    .fill(Color(red: 0.22, green: 0.56, blue: 0.98).opacity(0.18))
                            )
                            .overlay(
                                Capsule()
                                    .stroke(Color(red: 0.38, green: 0.74, blue: 1.0).opacity(0.35), lineWidth: 1)
                            )
                    }

                    HStack(spacing: 20) {
                        if let appIcon = iconImage ?? NSApp.applicationIconImage {
                            Image(nsImage: appIcon)
                                .resizable()
                                .frame(width: 92, height: 92)
                                .shadow(color: .blue.opacity(0.45), radius: 16, x: 0, y: 6)
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            HStack(alignment: .firstTextBaseline, spacing: 12) {
                                Text("BS: New File")
                                    .font(.system(size: 46, weight: .heavy))
                                    .foregroundColor(.white)

                                Text("v1.0")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(Color(red: 0.20, green: 0.56, blue: 0.98)))
                            }

                            Text("macOS Finder Sağ Tık & Üst Menüden Hızlı Yeni Dosya Oluşturucu")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundColor(.white.opacity(0.88))
                        }
                    }

                    Text("Word, Excel, PDF, Markdown, JSON ve kod şablonları • Panodan TXT/PNG kaydı • 6 renk teması • Türkçe & İngilizce")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.68))

                    HStack(spacing: 10) {
                        heroTag(icon: "contextualmenu.and.cursorarrow", text: "Finder Sağ Tık")
                        heroTag(icon: "menubar.rectangle", text: "Üst Menü Çubuğu")
                        heroTag(icon: "paintpalette.fill", text: "6 Renk Teması")
                        heroTag(icon: "globe", text: "TR / EN")
                        heroTag(icon: "lock.shield.fill", text: "%100 Yerel & MIT")
                    }
                }

                Spacer(minLength: 8)

                ThemedContextMenuPreview(
                    menuTitle: "Yeni Dosya",
                    templates: prefs.templates,
                    theme: .multicolor,
                    lang: .tr
                )
                .scaleEffect(1.08)
                .padding(.trailing, 14)
            }
            .padding(.horizontal, 52)
        }
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.14), lineWidth: 1.5)
        )
    }

    private func heroTag(icon: String, text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundColor(Color(red: 0.38, green: 0.74, blue: 1.0))
            Text(text)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white.opacity(0.9))
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.white.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
    }
}
