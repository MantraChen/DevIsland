import Foundation

struct RepoConfig: Identifiable, Sendable {
    let id = UUID()
    let name: String
    let path: String
}

extension RepoConfig {
    nonisolated static let defaults: [RepoConfig] = [
    RepoConfig(name: "MyApp", path: "/Users/yourname/Projects/MyApp"),
    RepoConfig(name: "AnotherRepo", path: "/Users/yourname/Projects/AnotherRepo"),
]
}
