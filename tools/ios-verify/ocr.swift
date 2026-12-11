import Foundation
import Vision
import ImageIO
let path = CommandLine.arguments[1]
let url = URL(fileURLWithPath: path)
guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
      let cg = CGImageSourceCreateImageAtIndex(src, 0, nil) else { print("load fail"); exit(1) }
let req = VNRecognizeTextRequest()
req.recognitionLevel = .accurate
req.usesLanguageCorrection = true
req.recognitionLanguages = ["zh-Hans","en-US"]
let handler = VNImageRequestHandler(cgImage: cg, options: [:])
do { try handler.perform([req]) } catch { print("perform error: \(error)"); exit(2) }
let obs = (req.results ?? []).compactMap { $0 as? VNRecognizedTextObservation }
var out: [(Double, Double, String)] = []
for o in obs { if let t = o.topCandidates(1).first { out.append((1 - o.boundingBox.maxY, o.boundingBox.minX, t.string)) } }
out.sort { ($0.0, $0.1) < ($1.0, $1.1) }
for l in out { print(String(format: "y=%.3f x=%.3f  %@", l.0, l.1, l.2)) }
