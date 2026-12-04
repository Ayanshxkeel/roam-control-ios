import Foundation

enum BannerSwipe {
    static let animationSeconds = 0.18
    static func shouldDismiss(x: Double, y: Double, predictedY: Double) -> Bool {
        guard x.isFinite, y.isFinite, predictedY.isFinite, abs(y) > abs(x) else { return false }
        return y < -35 || (y < -10 && predictedY < -100)
    }
    static func dragOffset(y: Double) -> Double { y.isFinite ? min(0, max(-600, y)) : 0 }
    static func exitOffset(height: Double) -> Double { -(height.isFinite ? max(80, height + 16) : 100) }
}
