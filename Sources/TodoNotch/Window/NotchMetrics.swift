import AppKit
import Foundation

struct NotchMetrics: Equatable {
    let screenFrame: CGRect
    let hasPhysicalNotch: Bool
    let physicalNotchWidth: CGFloat
    let collapsedWidth: CGFloat
    let collapsedHeight: CGFloat
    let expandedWidth: CGFloat
    let expandedHeight: CGFloat

    /// Extra horizontal room for top concave ears and drop shadow
    let earRadius: CGFloat = 14
    let shadowPaddingBottom: CGFloat = 24

    var collapsedPanelWidth: CGFloat { collapsedWidth + earRadius * 2 + 8 }
    var collapsedPanelHeight: CGFloat { collapsedHeight + 10 }

    var expandedPanelWidth: CGFloat { expandedWidth + earRadius * 2 + 24 }
    var expandedPanelHeight: CGFloat { expandedHeight + shadowPaddingBottom }

    func panelFrame(expanded: Bool) -> CGRect {
        let w = expanded ? expandedPanelWidth : collapsedPanelWidth
        let h = expanded ? expandedPanelHeight : collapsedPanelHeight
        let x = screenFrame.midX - w / 2
        let y = screenFrame.maxY - h
        return CGRect(x: round(x), y: round(y), width: round(w), height: round(h))
    }

    static func detect(for screen: NSScreen? = nil) -> NotchMetrics {
        let targetScreen = screen ?? NSScreen.main ?? NSScreen.screens.first
        guard let targetScreen else {
            return NotchMetrics(
                screenFrame: CGRect(x: 0, y: 0, width: 1440, height: 900),
                hasPhysicalNotch: false,
                physicalNotchWidth: 0,
                collapsedWidth: 204,
                collapsedHeight: 32,
                expandedWidth: 424,
                expandedHeight: 500
            )
        }

        let frame = targetScreen.frame
        let safeTop = targetScreen.safeAreaInsets.top
        let hasNotch = safeTop > 0

        let physicalWidth: CGFloat
        if hasNotch,
           let left = targetScreen.auxiliaryTopLeftArea,
           let right = targetScreen.auxiliaryTopRightArea {
            physicalWidth = max(140, frame.width - left.width - right.width)
        } else {
            physicalWidth = 0
        }

        let collapsedW: CGFloat = hasNotch ? (physicalWidth + 88) : 204
        let collapsedH: CGFloat = hasNotch ? max(32, safeTop) : 32
        let expandedW: CGFloat = min(432, max(380, frame.width * 0.30))
        let expandedH: CGFloat = min(520, max(440, frame.height * 0.56))

        return NotchMetrics(
            screenFrame: frame,
            hasPhysicalNotch: hasNotch,
            physicalNotchWidth: physicalWidth,
            collapsedWidth: round(collapsedW),
            collapsedHeight: round(collapsedH),
            expandedWidth: round(expandedW),
            expandedHeight: round(expandedH)
        )
    }
}
