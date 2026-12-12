import AppKit
import CoreGraphics
import Foundation

final class WindowEnumerator: WindowEnumerating {
    private static let floatingLayerRange =
        Int(CGWindowLevelForKey(.normalWindow) + 1) ..< Int(CGWindowLevelForKey(.dockWindow))
    private static let pipAgentOwnerName = "PIPAgent"

    private let ownPID = ProcessInfo.processInfo.processIdentifier
    private let isRegularApp: (pid_t) -> Bool

    init(isRegularApp: @escaping (pid_t) -> Bool = { pid in
        NSRunningApplication(processIdentifier: pid)?.activationPolicy == .regular
    }) {
        self.isRegularApp = isRegularApp
    }

    func visibleWindows() -> [WindowInfo] {
        guard let windowList = CGWindowListCopyWindowInfo(
            [.optionOnScreenOnly, .excludeDesktopElements],
            kCGNullWindowID
        ) as? [[CFString: Any]] else {
            return []
        }

        return windowList.compactMap { dict in
            parseWindowInfo(from: dict)
        }
    }

    func parseWindowInfo(from dict: [CFString: Any]) -> WindowInfo? {
        guard
            let windowID = dict[kCGWindowNumber] as? CGWindowID,
            let ownerPID = dict[kCGWindowOwnerPID] as? pid_t,
            let layer = dict[kCGWindowLayer] as? Int,
            ownerPID != ownPID
        else {
            return nil
        }

        let ownerName = dict[kCGWindowOwnerName] as? String ?? ""

        guard let boundsDict = dict[kCGWindowBounds] as? [String: CGFloat],
              let bounds = CGRect(dictionaryRepresentation: boundsDict as CFDictionary) else {
            return nil
        }

        let alpha = dict[kCGWindowAlpha] as? CGFloat ?? 1.0
        let isOnScreen = (dict[kCGWindowIsOnscreen] as? Bool) ?? true

        guard layer == 0 || isAlwaysOnTopWindow(
            layer: layer,
            ownerPID: ownerPID,
            ownerName: ownerName,
            bounds: bounds,
            alpha: alpha
        ) else {
            return nil
        }

        return WindowInfo(
            windowID: windowID,
            ownerPID: ownerPID,
            ownerName: ownerName,
            bounds: bounds,
            layer: layer,
            alpha: alpha,
            isOnScreen: isOnScreen
        )
    }

    private func isAlwaysOnTopWindow(
        layer: Int,
        ownerPID: pid_t,
        ownerName: String,
        bounds: CGRect,
        alpha: CGFloat
    ) -> Bool {
        guard alpha > 0, bounds.width > 1, bounds.height > 1 else {
            return false
        }
        if ownerName == Self.pipAgentOwnerName {
            return layer > 0
        }
        return Self.floatingLayerRange.contains(layer) && isRegularApp(ownerPID)
    }
}
