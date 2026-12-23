import Foundation

enum KeepMode: String, CaseIterable, Identifiable {
    case both = "屏幕与任务"
    case task = "仅保持任务"
    case display = "仅保持屏幕"

    var id: String { rawValue }
}
