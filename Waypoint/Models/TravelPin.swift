import Foundation

enum TravelPin {
    static func mode(for symbol: String) -> String? {
        switch symbol {
        case "figure.walk": return "Walking"
        case "bicycle": return "Cycling"
        case "car.fill": return "Driving"
        case "bus.fill": return "Transit"
        case "airplane": return "Flight"
        default: return nil
        }
    }
    static func symbol(for mode: String) -> String? {
        switch mode {
        case "Walking": return "figure.walk"
        case "Cycling": return "bicycle"
        case "Driving": return "car.fill"
        case "Transit": return "bus.fill"
        case "Flight": return "airplane"
        default: return nil
        }
    }
}
