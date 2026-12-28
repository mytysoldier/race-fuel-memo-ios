import Foundation
import Vision
import ImageIO

let bytes = try Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))
guard bytes.starts(with: [137, 80, 78, 71, 13, 10, 26, 10]),
      let source = CGImageSourceCreateWithData(bytes as CFData, nil),
      CGImageSourceGetCount(source) == 1,
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
      image.width == 1080, image.height == 1350 else {
    fatalError("Expected one 1080 × 1350 PNG")
}
let request = VNRecognizeTextRequest()
request.recognitionLanguages = ["en-US"]
try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
let lines = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
let text = lines.joined(separator: " ").lowercased()
guard text.contains("7824"), text.contains("water"), text.contains("warning race"),
      !text.contains("private"), !text.contains("memo") else {
    fatalError("Saved PNG failed draft or privacy check")
}
print("Local Files PNG decoded with draft marker and original race name")
