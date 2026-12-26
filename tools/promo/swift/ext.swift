// ext <video> <outprefix> <n> <t0> <dt> [w h] : n frames cropped to 16:9 as jpg, sequential decode
import AVFoundation
import AppKit
let a=CommandLine.arguments; let n=Int(a[3])!, t0=Double(a[4])!, dt=Double(a[5])!; let W=a.count>7 ? Int(a[6])! : 1920, H=a.count>7 ? Int(a[7])! : 1080
let asset=AVURLAsset(url:URL(fileURLWithPath:a[1])); let tr=asset.tracks(withMediaType:.video)[0]
let r=try! AVAssetReader(asset:asset); let o=AVAssetReaderTrackOutput(track:tr,outputSettings:[kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_32BGRA])
r.timeRange=CMTimeRange(start:CMTime(seconds:max(0,t0-0.1),preferredTimescale:6000),duration:CMTime(seconds:dt*Double(n)+0.6,preferredTimescale:6000)); r.add(o); r.startReading()
let cx=CIContext(); let cs=CGColorSpace(name:CGColorSpace.sRGB)!; var i=0; var prev:CIImage?=nil
func out(_ im:CIImage){ let s=CGFloat(H)/im.extent.height; let c=im.transformed(by:CGAffineTransform(scaleX:s,y:s)); let x=(c.extent.width-CGFloat(W))/2
 let k=c.cropped(to:CGRect(x:x,y:0,width:CGFloat(W),height:CGFloat(H))).transformed(by:CGAffineTransform(translationX:-x,y:0))
 try! cx.writeJPEGRepresentation(of:k,to:URL(fileURLWithPath:a[2]+String(format:"%03d.jpg",i)),colorSpace:cs,options:[kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption:0.96]) }
while i<n, let sb=o.copyNextSampleBuffer() { let t=CMSampleBufferGetPresentationTimeStamp(sb).seconds; guard let pb=CMSampleBufferGetImageBuffer(sb) else {continue}
 autoreleasepool { let im=CIImage(cvPixelBuffer:pb); while i<n && t>=t0+dt*Double(i)-0.004 { out(im); i+=1 }; prev=im } }
while i<n, let p=prev { out(p); i+=1 }
