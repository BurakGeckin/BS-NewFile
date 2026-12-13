import AppKit
import Combine
import Foundation

struct GitHubReleaseInfo: Equatable {
    let version: String
    let title: String
    let notes: String
    let releasePageURL: URL
    let directDownloadURL: URL?
    let publishedAt: String?
}

enum UpdateCheckState: Equatable {
    case idle
    case checking
    case upToDate(checkedAt: Date)
    case updateAvailable(GitHubReleaseInfo)
    case failed(String)

    var availableRelease: GitHubReleaseInfo? {
        if case .updateAvailable(let info) = self {
            return info
        }
        return nil
    }
}

final class UpdateChecker: ObservableObject {
    static let shared = UpdateChecker()

    @Published private(set) var state: UpdateCheckState = .idle

    private let lastAutoCheckKey = "local.burak.NewFile.lastAutoUpdateCheck"
    private let autoCheckInterval: TimeInterval = 6 * 60 * 60 // 6 hours

    private struct GitHubAssetDTO: Decodable {
        let name: String
        let browser_download_url: String
    }

    private struct GitHubReleaseDTO: Decodable {
        let tag_name: String
        let name: String?
        let body: String?
        let html_url: String
        let draft: Bool?
        let prerelease: Bool?
        let published_at: String?
        let assets: [GitHubAssetDTO]?
    }

    func checkIfNeededOnLaunch(enabled: Bool, lang: AppLanguage) {
        guard enabled else { return }
        let lastTimestamp = UserDefaults.standard.double(forKey: lastAutoCheckKey)
        if lastTimestamp > 0, Date().timeIntervalSince1970 - lastTimestamp < autoCheckInterval {
            return
        }
        checkForUpdates(userInitiated: false, lang: lang)
    }

    func checkForUpdates(userInitiated: Bool, lang: AppLanguage) {
        if state == .checking { return }
        state = .checking

        var request = URLRequest(url: AppMetadata.githubLatestReleaseAPI)
        request.timeoutInterval = 12
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("BS-NewFile/\(AppMetadata.version)", forHTTPHeaderField: "User-Agent")

        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                guard let self else { return }

                if let error {
                    if userInitiated {
                        self.state = .failed(
                            lang.pick(
                                "GitHub bağlantı hatası: \(error.localizedDescription)",
                                "GitHub connection error: \(error.localizedDescription)"
                            )
                        )
                    } else {
                        self.state = .idle
                    }
                    return
                }

                let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0

                // 404 means repository has no published GitHub Release yet -> current v1.0 is the latest version
                if statusCode == 404 {
                    UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: self.lastAutoCheckKey)
                    self.state = .upToDate(checkedAt: Date())
                    return
                }

                guard (200...299).contains(statusCode), let data else {
                    if userInitiated {
                        self.state = .failed(
                            lang.pick(
                                "GitHub sürüm bilgisi alınamadı (HTTP \(statusCode)).",
                                "Could not fetch GitHub release info (HTTP \(statusCode))."
                            )
                        )
                    } else {
                        self.state = .idle
                    }
                    return
                }

                do {
                    let release = try JSONDecoder().decode(GitHubReleaseDTO.self, from: data)
                    UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: self.lastAutoCheckKey)

                    if release.draft == true || release.prerelease == true {
                        self.state = .upToDate(checkedAt: Date())
                        return
                    }

                    let remoteVersion = Self.cleanVersion(release.tag_name)
                    if Self.isVersion(remoteVersion, newerThan: AppMetadata.version) {
                        let pageURL = URL(string: release.html_url) ?? AppMetadata.githubReleasesURL
                        let preferredAsset = release.assets?.first(where: {
                            let lower = $0.name.lowercased()
                            return lower.hasSuffix(".dmg") || lower.hasSuffix(".pkg") || lower.hasSuffix(".zip")
                        })
                        let downloadURL = preferredAsset.flatMap { URL(string: $0.browser_download_url) }

                        let info = GitHubReleaseInfo(
                            version: remoteVersion,
                            title: (release.name?.isEmpty == false) ? release.name! : "v\(remoteVersion)",
                            notes: (release.body ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
                            releasePageURL: pageURL,
                            directDownloadURL: downloadURL,
                            publishedAt: release.published_at
                        )
                        self.state = .updateAvailable(info)
                    } else {
                        self.state = .upToDate(checkedAt: Date())
                    }
                } catch {
                    if userInitiated {
                        self.state = .failed(
                            lang.pick(
                                "Sürüm verisi okunamadı.",
                                "Could not parse release response."
                            )
                        )
                    } else {
                        self.state = .idle
                    }
                }
            }
        }.resume()
    }

    func openUpdate(_ info: GitHubReleaseInfo) {
        NSWorkspace.shared.open(info.directDownloadURL ?? info.releasePageURL)
    }

    func openReleasesPage() {
        NSWorkspace.shared.open(AppMetadata.githubReleasesURL)
    }

    static func cleanVersion(_ raw: String) -> String {
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        while cleaned.hasPrefix("v") || cleaned.hasPrefix("V") {
            cleaned.removeFirst()
        }
        if let dashIndex = cleaned.firstIndex(of: "-") {
            cleaned = String(cleaned[..<dashIndex])
        }
        return cleaned.isEmpty ? "0" : cleaned
    }

    static func isVersion(_ remote: String, newerThan current: String) -> Bool {
        let remoteParts = cleanVersion(remote).split(separator: ".").map { Int($0) ?? 0 }
        let currentParts = cleanVersion(current).split(separator: ".").map { Int($0) ?? 0 }
        let count = max(remoteParts.count, currentParts.count)

        for i in 0..<count {
            let r = i < remoteParts.count ? remoteParts[i] : 0
            let c = i < currentParts.count ? currentParts[i] : 0
            if r != c {
                return r > c
            }
        }
        return false
    }
}
