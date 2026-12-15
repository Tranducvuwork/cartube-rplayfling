import Foundation
import AVFoundation

// DASH adaptive streaming source
class AdaptiveDASHSource: NSObject {
    private let manifestURL: URL
    private var manifest: DASHManifest?
    private var currentRendition: DASHRendition?
    private var hlsProxy: TSHLSRemuxer?

    init(url: URL) {
        manifestURL = url
        super.init()
    }

    func load(completion: @escaping (Result<URL, Error>) -> Void) {
        URLSession.shared.dataTask(with: manifestURL) { [weak self] data, _, error in
            guard let self = self else { return }
            if let error = error {
                completion(.failure(error))
                return
            }
            guard let data = data else {
                completion(.failure(DASHError.invalidManifest))
                return
            }
            do {
                let manifest = try DASHManifest(data: data, baseURL: self.manifestURL)
                self.manifest = manifest
                if let bestRendition = manifest.bestRendition {
                    self.currentRendition = bestRendition
                    completion(.success(bestRendition.url))
                } else {
                    completion(.failure(DASHError.noRenditions))
                }
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }

    func selectRendition(bandwidth: Int) {
        guard let manifest = manifest else { return }
        currentRendition = manifest.rendition(for: bandwidth)
    }

    enum DASHError: Error {
        case invalidManifest
        case noRenditions
    }
}

struct DASHManifest {
    let renditions: [DASHRendition]
    let baseURL: URL

    init(data: Data, baseURL: URL) throws {
        self.baseURL = baseURL
        // Minimal MPD parser
        guard let xml = String(data: data, encoding: .utf8) else {
            throw AdaptiveDASHSource.DASHError.invalidManifest
        }
        self.renditions = DASHManifest.parseRenditions(from: xml, baseURL: baseURL)
    }

    var bestRendition: DASHRendition? {
        renditions.max(by: { $0.bandwidth < $1.bandwidth })
    }

    func rendition(for bandwidth: Int) -> DASHRendition? {
        renditions.filter { $0.bandwidth <= bandwidth }.max(by: { $0.bandwidth < $1.bandwidth })
            ?? renditions.min(by: { $0.bandwidth < $1.bandwidth })
    }

    private static func parseRenditions(from xml: String, baseURL: URL) -> [DASHRendition] {
        var result: [DASHRendition] = []
        // Simple regex-based extraction
        let bandwidthPattern = #"bandwidth="(\d+)""#
        let baseURLPattern = #"<BaseURL>(.*?)</BaseURL>"#
        let bwRegex = try? NSRegularExpression(pattern: bandwidthPattern)
        let urlRegex = try? NSRegularExpression(pattern: baseURLPattern)
        let range = NSRange(xml.startIndex..., in: xml)
        let bwMatches = bwRegex?.matches(in: xml, range: range) ?? []
        let urlMatches = urlRegex?.matches(in: xml, range: range) ?? []
        for (i, match) in bwMatches.enumerated() {
            guard let bwRange = Range(match.range(at: 1), in: xml) else { continue }
            let bw = Int(xml[bwRange]) ?? 0
            var segURL = baseURL
            if i < urlMatches.count, let urlRange = Range(urlMatches[i].range(at: 1), in: xml) {
                let urlStr = String(xml[urlRange])
                segURL = URL(string: urlStr, relativeTo: baseURL)?.absoluteURL ?? baseURL
            }
            result.append(DASHRendition(url: segURL, bandwidth: bw))
        }
        return result
    }
}

struct DASHRendition {
    let url: URL
    let bandwidth: Int
}
