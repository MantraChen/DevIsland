import SwiftUI
import DynamicNotchKit

@MainActor
final class NotchController {
    let gitService = GitStatusService()
    private var notch: DynamicNotch<NotchPanelView, EmptyView, EmptyView>?
    private var mouseMonitor: Any?
    private var hideTask: Task<Void, Never>?
    private var isExpanded = false

    func start() {
        notch = DynamicNotch(
            hoverBehavior: [.keepVisible, .hapticFeedback, .increaseShadow],
            style: .auto
        ) { [gitService] in
            NotchPanelView(gitService: gitService)
        }

        startMouseMonitoring()
    }

    func stop() {
        if let monitor = mouseMonitor {
            NSEvent.removeMonitor(monitor)
            mouseMonitor = nil
        }
        hideTask?.cancel()
        Task {
            await notch?.hide()
        }
    }

    func toggle() {
        Task {
            if isExpanded {
                await notch?.hide()
                isExpanded = false
            } else {
                await notch?.expand()
                isExpanded = true
            }
        }
    }

    private func startMouseMonitoring() {
        mouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] event in
            Task { @MainActor [weak self] in
                self?.handleMouseMove(event)
            }
        }
    }

    private func handleMouseMove(_ event: NSEvent) {
        guard let screen = NSScreen.main else { return }

        let mouseLocation = NSEvent.mouseLocation
        let notchRect = notchHitArea(on: screen)

        if notchRect.contains(mouseLocation) {
            hideTask?.cancel()
            hideTask = nil
            if !isExpanded {
                isExpanded = true
                Task { await notch?.expand(on: screen) }
            }
        } else if isExpanded {
            if hideTask == nil {
                hideTask = Task {
                    try? await Task.sleep(for: .seconds(0.5))
                    guard !Task.isCancelled else { return }
                    if notch?.isHovering == true { return }
                    await notch?.hide()
                    isExpanded = false
                    hideTask = nil
                }
            }
        }
    }

    private func notchHitArea(on screen: NSScreen) -> NSRect {
        let midX = screen.frame.midX
        let topY = screen.frame.maxY
        let width: CGFloat = 300
        let height: CGFloat = 38
        return NSRect(
            x: midX - width / 2,
            y: topY - height,
            width: width,
            height: height
        )
    }
}
