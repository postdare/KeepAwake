import Foundation

enum KeepDuration: CaseIterable, Identifiable {
    case h1, h2, h4, h8, h12, forever

    var id: String { label }

    var label: String {
        switch self {
        case .h1: "1h"
        case .h2: "2h"
        case .h4: "4h"
        case .h8: "8h"
        case .h12: "12h"
        case .forever: "∞"
        }
    }

    var seconds: TimeInterval? {
        switch self {
        case .h1: 3600
        case .h2: 7200
        case .h4: 14400
        case .h8: 28800
        case .h12: 43200
        case .forever: nil
        }
    }
}
