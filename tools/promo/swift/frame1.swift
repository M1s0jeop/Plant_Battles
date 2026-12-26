// frame1 <video> t1 name1 t2 name2 ... : full-size PNG frames
import AVFoundation
import AppKit
let a=CommandLine.arguments
let asset=AVURLAsset(url:URL(fileURLWithPath:a[1]))
let g=AVAssetImageGenerator(asset:asset); g.requestedTimeToleranceBefore = .zero; g.requestedTimeToleranceAfter = .zero
var i=2
while i+1<a.count { if let im=try? g.copyCGImage(at:CMTime(seconds:Double(a[i])!,preferredTimescale:6000),actualTime:nil){ let r=NSBitmapImageRep(cgImage:im); try! r.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:a[i+1])) } else {print("fail",a[i])}; i+=2 }
