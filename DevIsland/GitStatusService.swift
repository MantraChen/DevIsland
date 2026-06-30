import Foundation
import Combine

struct RepoStatus: Identifiable {
    let id: UUID
    let name: String
    let path: String
    var branch: String
    var unpushedCount: Int?
    var hasUncommitted: Bool
    var error: String?
}

@MainActor
final class GitStatusService: ObservableObject {
    @Published var statuses: [RepoStatus] = []

    private let repos: [RepoConfig]
    private var timer: Timer?

    init(repos: [RepoConfig] = RepoConfig.defaults) {
        self.repos = repos
        refreshAll()
        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refreshAll()
            }
        }
    }

    deinit {
        timer?.invalidate()
    }

    func refreshAll() {
        Task {
            let results = await withTaskGroup(of: RepoStatus.self, returning: [RepoStatus].self) { group in
                for repo in repos {
                    group.addTask { await self.fetchStatus(for: repo) }
                }
                var collected: [RepoStatus] = []
                for await result in group {
                    collected.append(result)
                }
                return collected
            }
            let order = repos.map(\.id)
            statuses = results.sorted { a, b in
                (order.firstIndex(of: a.id) ?? 0) < (order.firstIndex(of: b.id) ?? 0)
            }
        }
    }

    private func fetchStatus(for repo: RepoConfig) async -> RepoStatus {
        let fm = FileManager.default
        guard fm.fileExists(atPath: repo.path) else {
            return RepoStatus(id: repo.id, name: repo.name, path: repo.path,
                              branch: "-", unpushedCount: nil, hasUncommitted: false,
                              error: "Path not found")
        }

        let branch = (try? await runGit(repo.path, "branch", "--show-current")) ?? "unknown"

        let unpushedCount: Int?
        if let output = try? await runGit(repo.path, "rev-list", "@{u}..", "--count"),
           let count = Int(output) {
            unpushedCount = count
        } else {
            unpushedCount = nil
        }

        let porcelain = (try? await runGit(repo.path, "status", "--porcelain")) ?? ""
        let hasUncommitted = !porcelain.isEmpty

        return RepoStatus(id: repo.id, name: repo.name, path: repo.path,
                          branch: branch, unpushedCount: unpushedCount,
                          hasUncommitted: hasUncommitted)
    }

    private func runGit(_ repoPath: String, _ args: String...) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                let pipe = Pipe()
                process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
                process.arguments = ["-C", repoPath] + args
                process.standardOutput = pipe
                process.standardError = pipe
                do {
                    try process.run()
                    process.waitUntilExit()
                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    let output = String(data: data, encoding: .utf8)?
                        .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    if process.terminationStatus == 0 {
                        continuation.resume(returning: output)
                    } else {
                        continuation.resume(throwing: NSError(domain: "git", code: Int(process.terminationStatus),
                                                              userInfo: [NSLocalizedDescriptionKey: output]))
                    }
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}
