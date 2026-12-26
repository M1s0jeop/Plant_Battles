// frames <video> <out.jpg> <t0> <t1> <count> <cols> : contact sheet
import AVFoundation
import AppKit
let a=CommandLine.arguments
let asset=AVURLAsset(url:URL(fileURLWithPath:a[1]))
let g=AVAssetImageGenerator(asset:asset); g.requestedTimeToleranceBefore = .zero; g.requestedTimeToleranceAfter = .zero
let dur=CMTimeGetSeconds(asset.duration); let t0=Double(a[3])!, t1=min(Double(a[4])!,dur-0.02), n=Int(a[5])!, cols=Int(a[6])!
var ims:[CGImage]=[]
for i in 0..<n { let t=t0+(t1-t0)*Double(i)/Double(max(1,n-1)); if let im=try? g.copyCGImage(at:CMTime(seconds:t,preferredTimescale:600),actualTime:nil){ims.append(im)} }
if a.count>7 { let r=a[7].split(separator:",").map{Double($0)!}; ims=ims.map{ $0.cropping(to:CGRect(x:r[0]*Double($0.width),y:r[1]*Double($0.height),width:r[2]*Double($0.width),height:r[3]*Double($0.height)))! } }
guard let f=ims.first else {print("no frames",dur);exit(1)}
let w=1560/cols, h=w*f.height/f.width, rows=(ims.count+cols-1)/cols
let ctx=CGContext(data:nil,width:w*cols,height:h*rows,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
for (i,im) in ims.enumerated(){ ctx.draw(im,in:CGRect(x:(i%cols)*w,y:(rows-1-i/cols)*h,width:w-3,height:h-3)) }
let rep=NSBitmapImageRep(cgImage:ctx.makeImage()!); try! rep.representation(using:.jpeg,properties:[.compressionFactor:0.8])!.write(to:URL(fileURLWithPath:a[2]))
print("dur",dur,f.width,f.height)
