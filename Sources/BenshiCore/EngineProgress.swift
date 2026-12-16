import FluidAudio
import Foundation

enum EngineProgress {
    static func text(_ model: String, _ progress: DownloadProgress) -> String {
        let percent = Int((progress.fractionCompleted * 100).rounded())
        switch progress.phase {
        case .listing:
            return "Checking \(model)…"
        case .downloading(let completed, let total):
            if total > 0 {
                return "Downloading \(model) · \(completed)/\(total) files · \(percent)%"
            }
            return "Downloading \(model)… \(percent)%"
        case .compiling(let modelName):
            return "Compiling \(modelName)…"
        }
    }
}
