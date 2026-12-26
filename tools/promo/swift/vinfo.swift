import AVFoundation
let a=AVURLAsset(url:URL(fileURLWithPath:CommandLine.arguments[1]))
let s=DispatchSemaphore(value:0)
Task{ for t in try await a.load(.tracks){ let (n,r,b,f)=try await t.load(.naturalSize,.nominalFrameRate,.estimatedDataRate,.formatDescriptions); print(t.mediaType.rawValue,n,r,b/1e6,f.first!.mediaSubType) }; print(try await a.load(.duration).seconds); s.signal()}
s.wait()
