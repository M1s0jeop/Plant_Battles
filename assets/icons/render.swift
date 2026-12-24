// swift render.swift <svg folder> <png folder>  -> 512px PNGs + _sheet.png preview
import AppKit
let a = CommandLine.arguments, fm = FileManager.default
try! fm.createDirectory(atPath: a[2], withIntermediateDirectories: true)
func canvas(_ w: Int, _ h: Int, _ draw: () -> Void) -> Data {
  let r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: r)
  NSGraphicsContext.current!.imageInterpolation = .high
  draw(); NSGraphicsContext.restoreGraphicsState()
  return r.representation(using: .png, properties: [:])!
}
let names = try! fm.contentsOfDirectory(atPath: a[1]).filter { $0.hasSuffix(".svg") }.sorted()
let imgs = names.map { NSImage(contentsOfFile: a[1] + "/" + $0)! }
for (n, i) in zip(names, imgs) {
  let d = canvas(512, 512) { i.draw(in: NSRect(x: 0, y: 0, width: 512, height: 512)) }
  try! d.write(to: URL(fileURLWithPath: a[2] + "/" + n.replacingOccurrences(of: ".svg", with: ".png")))
}
let H = CGFloat((imgs.count + 6) / 7 * 235)
let sheet = canvas(1260, Int(H)) {
  NSColor(red: 0.35, green: 0.67, blue: 0.47, alpha: 1).setFill(); NSRect(x: 0, y: 0, width: 1260, height: H).fill()
  for (k, i) in imgs.enumerated() {
    let x = CGFloat(k % 7) * 180, y = H - CGFloat(k / 7 + 1) * 235
    i.draw(in: NSRect(x: x + 8, y: y + 50, width: 164, height: 164))
    i.draw(in: NSRect(x: x + 70, y: y + 8, width: 32, height: 32))
  }
}
try! sheet.write(to: URL(fileURLWithPath: a[2] + "/_sheet.png"))
