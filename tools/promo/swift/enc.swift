// enc <frames %04d.jpg dir> <n> <wav> <out.mp4> <bitrate Mbps>
import AVFoundation
import AppKit
let a=CommandLine.arguments; let n=Int(a[2])!; let W=1920,H=1080; let out=URL(fileURLWithPath:a[4]); try? FileManager.default.removeItem(at:out)
let w=try! AVAssetWriter(outputURL:out,fileType:.mp4); w.shouldOptimizeForNetworkUse=true
let vi=AVAssetWriterInput(mediaType:.video,outputSettings:[AVVideoCodecKey:AVVideoCodecType.h264,AVVideoWidthKey:W,AVVideoHeightKey:H,AVVideoColorPropertiesKey:[AVVideoColorPrimariesKey:AVVideoColorPrimaries_ITU_R_709_2,AVVideoTransferFunctionKey:AVVideoTransferFunction_ITU_R_709_2,AVVideoYCbCrMatrixKey:AVVideoYCbCrMatrix_ITU_R_709_2],AVVideoCompressionPropertiesKey:[AVVideoAverageBitRateKey:Int(Double(a[5])!*1e6),AVVideoProfileLevelKey:AVVideoProfileLevelH264HighAutoLevel,AVVideoMaxKeyFrameIntervalKey:30]])
let ad=AVAssetWriterInputPixelBufferAdaptor(assetWriterInput:vi,sourcePixelBufferAttributes:[kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_32BGRA,kCVPixelBufferWidthKey as String:W,kCVPixelBufferHeightKey as String:H])
let ai=AVAssetWriterInput(mediaType:.audio,outputSettings:[AVFormatIDKey:kAudioFormatMPEG4AAC,AVSampleRateKey:48000,AVNumberOfChannelsKey:2,AVEncoderBitRateKey:256000])
w.add(vi); w.add(ai); w.startWriting(); w.startSession(atSourceTime:.zero)
let aa=AVURLAsset(url:URL(fileURLWithPath:a[3])); let ar=try! AVAssetReader(asset:aa); let ao=AVAssetReaderTrackOutput(track:aa.tracks(withMediaType:.audio)[0],outputSettings:[AVFormatIDKey:kAudioFormatLinearPCM,AVLinearPCMBitDepthKey:16,AVLinearPCMIsFloatKey:false,AVLinearPCMIsBigEndianKey:false,AVLinearPCMIsNonInterleaved:false]); ar.add(ao); ar.startReading()
let cs=CGColorSpace(name:CGColorSpace.sRGB)!; let g=DispatchGroup(); g.enter(); g.enter(); var i=0
vi.requestMediaDataWhenReady(on:DispatchQueue(label:"v")){ while vi.isReadyForMoreMediaData { if i>=n { vi.markAsFinished(); g.leave(); return }
 autoreleasepool { let src=CGImageSourceCreateWithURL(URL(fileURLWithPath:a[1]+String(format:"/%04d.jpg",i)) as CFURL,nil)!; let im=CGImageSourceCreateImageAtIndex(src,0,nil)!; var pb:CVPixelBuffer?; CVPixelBufferPoolCreatePixelBuffer(nil,ad.pixelBufferPool!,&pb); CVPixelBufferLockBaseAddress(pb!,[])
 let c=CGContext(data:CVPixelBufferGetBaseAddress(pb!),width:W,height:H,bitsPerComponent:8,bytesPerRow:CVPixelBufferGetBytesPerRow(pb!),space:cs,bitmapInfo:CGImageAlphaInfo.premultipliedFirst.rawValue|CGBitmapInfo.byteOrder32Little.rawValue)!; c.draw(im,in:CGRect(x:0,y:0,width:W,height:H)); CVPixelBufferUnlockBaseAddress(pb!,[]); ad.append(pb!,withPresentationTime:CMTime(value:Int64(i),timescale:30)); i+=1 } } }
ai.requestMediaDataWhenReady(on:DispatchQueue(label:"a")){ while ai.isReadyForMoreMediaData { if let s=ao.copyNextSampleBuffer() { ai.append(s) } else { ai.markAsFinished(); g.leave(); return } } }
g.wait(); let s=DispatchSemaphore(value:0); w.finishWriting{ s.signal() }; s.wait(); print(w.status.rawValue, w.error as Any)
