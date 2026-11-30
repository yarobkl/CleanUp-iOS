import Foundation

enum MediaCategory: String, CaseIterable, Identifiable, Sendable {
    case screenshots, similar, largeVideos

    var id: String { rawValue }
    var title: String {
        switch self {
        case .screenshots: "Captures d’écran"
        case .similar: "Photos similaires"
        case .largeVideos: "Vidéos volumineuses"
        }
    }
    var symbol: String {
        switch self {
        case .screenshots: "rectangle.on.rectangle"
        case .similar: "photo.on.rectangle.angled"
        case .largeVideos: "play.rectangle"
        }
    }
    var subtitle: String {
        switch self {
        case .screenshots: "Des plus anciennes aux plus récentes"
        case .similar: "Comparez avant de choisir"
        case .largeVideos: "Fichiers vidéo locaux de 100 Mo ou plus"
        }
    }
    var detail: String {
        switch self {
        case .screenshots: "Les documents détectés ne peuvent pas être supprimés ici."
        case .similar: "Suggestions visuelles sur 600 photos récentes au maximum. Une référence est conservée pour chaque paire."
        case .largeVideos: "Seules les vidéos dont le fichier local est mesurable sont incluses. Les vidéos uniquement sur iCloud ne sont pas téléchargées."
        }
    }
}

enum MediaRules {
    static let minimumLargeVideoBytes: Int64 = 100_000_000
    static let maxSimilarityPhotos = 600
    static let similarityTimeWindow: TimeInterval = 20

    /// A reported local file size, not an estimate derived from duration or resolution.
    static func isLargeVideo(byteCount: Int64) -> Bool { byteCount >= minimumLargeVideoBytes }

    /// The scaled image is 9×8 RGB, animated/live media is filtered by the caller.
    struct Fingerprint {
        let color: [UInt8]
        let edges: UInt64

        init?(_ color: [UInt8]) {
            guard color.count == 9 * 8 * 3 else { return nil }
            var brightness = [Int]()
            brightness.reserveCapacity(color.count / 3)
            for offset in stride(from: 0, to: color.count, by: 3) {
                let red: Int = Int(color[offset]) * 3
                let green: Int = Int(color[offset + 1]) * 6
                let blue: Int = Int(color[offset + 2])
                let weighted: Int = red + green + blue
                brightness.append(weighted / 10)
            }
            guard (brightness.max() ?? 0) - (brightness.min() ?? 0) > 24 else { return nil }
            var hash: UInt64 = 0
            for y in 0..<8 {
                for x in 0..<8 {
                    if brightness[y * 9 + x] > brightness[y * 9 + x + 1] {
                        hash |= UInt64(1) << (y * 8 + x)
                    }
                }
            }
            self.color = color
            edges = hash
        }

        func closelyMatches(_ other: Fingerprint, secondsApart: TimeInterval, dimensionsRatio: Double) -> Bool {
            guard secondsApart.isFinite, abs(secondsApart) <= MediaRules.similarityTimeWindow,
                  dimensionsRatio.isFinite, abs(dimensionsRatio - 1) <= 0.035,
                  (edges ^ other.edges).nonzeroBitCount <= 5 else { return false }
            let distance = zip(color, other.color).reduce(0) { $0 + abs(Int($1.0) - Int($1.1)) }
            return distance <= 8 * color.count
        }
    }
}
