import Foundation

enum TripTiming {
    static func arrival(plannedDeparture: Date, confirmedStart: Date?, duration: TimeInterval, arrivedAt: Date?, now: Date = Date()) -> Date {
        if let arrivedAt { return arrivedAt }
        let safeDuration = duration.isFinite ? max(0, duration) : 0
        return (confirmedStart ?? max(now, plannedDeparture)).addingTimeInterval(safeDuration)
    }
}
