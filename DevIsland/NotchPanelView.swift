import SwiftUI

struct NotchPanelView: View {
    @ObservedObject var gitService: GitStatusService
    @State private var l10n = LocalizationManager.shared
    @State private var currentIndex: Int = 0
    @State private var showingSettings = false
    @State private var slideDirection: SlideDirection = .none

    private enum SlideDirection {
        case none, leading, trailing
    }

    var body: some View {
        VStack(spacing: 0) {
            headerRow
                .padding(.bottom, 14)

            if showingSettings {
                inlineSettingsView
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                statusView
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }

            pageIndicator
                .padding(.top, 14)
        }
        .padding(.horizontal, 24)
        .padding(.top, 14)
        .padding(.bottom, 16)
        .frame(width: 300)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: showingSettings)
    }

    // MARK: - Header

    private var headerRow: some View {
        HStack {
            if showingSettings {
                gearButton(icon: "chevron.left", action: { showingSettings = false })
            }
            Spacer()
            if !showingSettings {
                gearButton(icon: "gearshape.fill", action: { showingSettings = true })
            }
        }
    }

    private func gearButton(icon: String, action: @escaping () -> Void) -> some View {
        GearIconButton(icon: icon, action: action)
    }

    // MARK: - Status View

    @ViewBuilder
    private var statusView: some View {
        if gitService.statuses.isEmpty {
            Text("Loading...", bundle: l10n.bundle)
                .font(.system(.caption))
                .foregroundStyle(.white.opacity(0.4))
                .frame(height: 50)
        } else {
            cardContent
        }
    }

    // MARK: - Card

    @ViewBuilder
    private var cardContent: some View {
        let status = gitService.statuses[safe: currentIndex] ?? gitService.statuses[0]

        VStack(spacing: 10) {
            repoTitle(status)
            if let error = status.error {
                Text(error)
                    .font(.system(.caption))
                    .foregroundStyle(.red.opacity(0.8))
            } else {
                badgeRow(status)
            }
        }
        .id(currentIndex)
        .transition(cardTransition)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: currentIndex)
    }

    private func repoTitle(_ status: RepoStatus) -> some View {
        HStack(spacing: 0) {
            if gitService.statuses.count > 1 {
                navButton(systemName: "chevron.left", enabled: currentIndex > 0) {
                    navigate(-1)
                }
            }

            Spacer(minLength: 4)

            Text("\(status.name) · \(status.branch)")
                .font(.system(.title3, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(1)

            Spacer(minLength: 4)

            if gitService.statuses.count > 1 {
                navButton(systemName: "chevron.right",
                          enabled: currentIndex < gitService.statuses.count - 1) {
                    navigate(1)
                }
            }
        }
    }

    private func navButton(systemName: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(enabled ? .white.opacity(0.6) : .white.opacity(0.15))
            .frame(width: 20, height: 20)
            .contentShape(Rectangle())
            .onTapGesture { if enabled { action() } }
    }

    private func badgeRow(_ status: RepoStatus) -> some View {
        HStack(spacing: 8) {
            pushBadge(status)
            commitBadge(status)
        }
    }

    private func pushBadge(_ status: RepoStatus) -> some View {
        Group {
            if let count = status.unpushedCount {
                StatusBadge(
                    icon: "arrow.up.circle.fill",
                    text: "\(count)",
                    color: count > 0 ? .orange : .green
                )
            } else {
                StatusBadge(
                    icon: "arrow.up.circle",
                    text: l10n.localized("No upstream"),
                    color: .gray
                )
            }
        }
    }

    private func commitBadge(_ status: RepoStatus) -> some View {
        Group {
            if status.hasUncommitted {
                StatusBadge(
                    icon: "pencil.circle.fill",
                    text: l10n.localized("Uncommitted"),
                    color: .orange,
                    pulse: true
                )
            } else {
                StatusBadge(
                    icon: "checkmark.circle.fill",
                    text: l10n.localized("Clean"),
                    color: .green
                )
            }
        }
    }

    // MARK: - Inline Settings

    private var inlineSettingsView: some View {
        VStack(spacing: 12) {
            Text("Language", bundle: l10n.bundle)
                .font(.system(.subheadline, weight: .medium))
                .foregroundStyle(.white.opacity(0.5))

            HStack(spacing: 8) {
                languageChip("English", tag: "en")
                languageChip("中文", tag: "zh-Hans")
            }
        }
        .frame(height: 50)
    }

    private func languageChip(_ label: String, tag: String) -> some View {
        let isSelected = l10n.language == tag
        return Text(label)
            .font(.system(.caption, weight: .medium))
            .foregroundStyle(isSelected ? .black : .white.opacity(0.7))
            .padding(.horizontal, 14)
            .padding(.vertical, 5)
            .background(
                Capsule().fill(isSelected ? .white : .white.opacity(0.1))
            )
            .contentShape(Capsule())
            .onTapGesture {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    l10n.setLanguage(tag)
                }
            }
    }

    // MARK: - Page Indicator

    private var pageIndicator: some View {
        HStack(spacing: 5) {
            if !showingSettings, gitService.statuses.count > 1 {
                ForEach(0..<gitService.statuses.count, id: \.self) { i in
                    Circle()
                        .fill(i == currentIndex ? Color.white.opacity(0.9) : Color.white.opacity(0.2))
                        .frame(width: 5, height: 5)
                        .animation(.easeInOut(duration: 0.25), value: currentIndex)
                }
            }
        }
        .frame(height: 8)
    }

    // MARK: - Navigation

    private var cardTransition: AnyTransition {
        switch slideDirection {
        case .trailing:
            return .asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)
            )
        case .leading:
            return .asymmetric(
                insertion: .move(edge: .leading).combined(with: .opacity),
                removal: .move(edge: .trailing).combined(with: .opacity)
            )
        case .none:
            return .opacity
        }
    }

    private func navigate(_ delta: Int) {
        let newIndex = currentIndex + delta
        guard newIndex >= 0, newIndex < gitService.statuses.count else { return }
        slideDirection = delta > 0 ? .trailing : .leading
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            currentIndex = newIndex
        }
    }
}

// MARK: - Gear Icon Button (pure SwiftUI)

private struct GearIconButton: View {
    let icon: String
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.white.opacity(isHovering ? 0.7 : 0.35))
            .frame(width: 24, height: 24)
            .background(
                Circle()
                    .fill(.white.opacity(isHovering ? 0.12 : 0))
            )
            .contentShape(Circle())
            .onHover { isHovering = $0 }
            .onTapGesture { action() }
            .animation(.easeInOut(duration: 0.15), value: isHovering)
    }
}

// MARK: - Status Badge

private struct StatusBadge: View {
    let icon: String
    let text: String
    let color: Color
    var pulse: Bool = false

    @State private var isPulsing = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .semibold))
                .scaleEffect(pulse && isPulsing ? 1.08 : 1.0)
                .animation(
                    pulse
                        ? .easeInOut(duration: 1.6).repeatForever(autoreverses: true)
                        : .default,
                    value: isPulsing
                )

            Text(text)
                .font(.system(size: 10, weight: .medium))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(color.opacity(0.12), in: Capsule())
        .onAppear {
            if pulse { isPulsing = true }
        }
    }
}

// MARK: - Array Safe Subscript

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
