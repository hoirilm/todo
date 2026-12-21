import SwiftUI

/// Dynamic Island / MacBook Notch silhouette with outward concave top ears
/// and rounded bottom corners so it blends cleanly into the top screen bezel.
struct NotchSilhouetteShape: Shape {
    var topEarRadius: CGFloat
    var bottomCornerRadius: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(topEarRadius, bottomCornerRadius) }
        set {
            topEarRadius = newValue.first
            bottomCornerRadius = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let ear = min(topEarRadius, rect.width / 4)
        let br = min(bottomCornerRadius, rect.height / 2, (rect.width - ear * 2) / 2)

        var path = Path()
        // Start at top-left outer ear tip
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))

        // Concave curve inward on top-left
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + ear, y: rect.minY + ear),
            control: CGPoint(x: rect.minX + ear, y: rect.minY)
        )

        // Left vertical edge down to bottom-left corner
        path.addLine(to: CGPoint(x: rect.minX + ear, y: rect.maxY - br))

        // Bottom-left rounded corner
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + ear + br, y: rect.maxY),
            control: CGPoint(x: rect.minX + ear, y: rect.maxY)
        )

        // Bottom horizontal edge
        path.addLine(to: CGPoint(x: rect.maxX - ear - br, y: rect.maxY))

        // Bottom-right rounded corner
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - ear, y: rect.maxY - br),
            control: CGPoint(x: rect.maxX - ear, y: rect.maxY)
        )

        // Right vertical edge up to top-right ear
        path.addLine(to: CGPoint(x: rect.maxX - ear, y: rect.minY + ear))

        // Concave curve outward on top-right
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY),
            control: CGPoint(x: rect.maxX - ear, y: rect.minY)
        )

        path.closeSubpath()
        return path
    }
}

extension Color {
    static let googleBlue = Color(red: 0.259, green: 0.522, blue: 0.957)      // #4285F4
    static let googleBlueLight = Color(red: 0.541, green: 0.706, blue: 0.973) // #8AB4F8
    static let googleStar = Color(red: 0.984, green: 0.737, blue: 0.016)      // #FBBC04
    static let googleGreen = Color(red: 0.204, green: 0.659, blue: 0.325)     // #34A853
    static let googleRed = Color(red: 0.949, green: 0.545, blue: 0.510)       // #F28B82
    static let notchSurface = Color(red: 0.055, green: 0.059, blue: 0.075)
    static let notchCard = Color(red: 0.115, green: 0.122, blue: 0.145)

    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: Double
        if cleaned.count == 6 {
            r = Double((int >> 16) & 0xFF) / 255.0
            g = Double((int >> 8) & 0xFF) / 255.0
            b = Double(int & 0xFF) / 255.0
        } else {
            r = 0.259; g = 0.522; b = 0.957
        }
        self.init(red: r, green: g, blue: b)
    }
}

enum TaskDateFormatter {
    static func label(for date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Today" }
        if calendar.isDateInTomorrow(date) { return "Tomorrow" }
        if calendar.isDateInYesterday(date) { return "Yesterday" }

        let formatter = DateFormatter()
        let sameYear = calendar.component(.year, from: date) == calendar.component(.year, from: Date())
        formatter.dateFormat = sameYear ? "EEE, MMM d" : "MMM d, yyyy"
        return formatter.string(from: date)
    }
}
