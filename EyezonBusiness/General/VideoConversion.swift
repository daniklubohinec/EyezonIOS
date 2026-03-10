//
// Created by Pavel Kuhayeu on 10/24/19.
// Copyright (c) 2019 Eyezon. All rights reserved.
//

import Foundation
import AVFoundation
import UIKit
import Alamofire
import CoreImage

// MARK: encode video from url and create thumbnail
func encodeVideo(videoURL: URL, completion: @escaping (_ result: URL?, _ image: UIImage) -> Void) {
    
    let avAsset = AVURLAsset(url: videoURL)
    let exportSession = AVAssetExportSession(asset: avAsset, presetName: AVAssetExportPresetMediumQuality)
    let orientation = avAsset.videoOrientation().orientation
    let imgGenerator = AVAssetImageGenerator(asset: avAsset)
    var cgImage: CGImage!
    
    do {
        cgImage = try imgGenerator.copyCGImage(at: CMTimeMake(value: 0, timescale: 1), actualTime: nil)
    } catch let error {
        print(error)
    }
    
    var uiImage: UIImage = UIImage()
    
    if cgImage != nil {
        if orientation == .portrait {
            uiImage = UIImage(cgImage: cgImage, scale: CGFloat(1.0), orientation: .right)
        } else if orientation == .landscapeLeft {
            uiImage = UIImage(cgImage: cgImage, scale: CGFloat(1.0), orientation: .left)
        } else if orientation == .landscapeRight {
            uiImage = UIImage(cgImage: cgImage, scale: CGFloat(1.0), orientation: .left)
        } else {
            uiImage = UIImage(cgImage: cgImage)
        }
    }
    
    let docDir = FileManager.default.temporaryDirectory
    let myDocPath = NSURL(fileURLWithPath: docDir.path).appendingPathComponent("temp.mp4")?.absoluteString
    
    let docDir2 = FileManager.default.temporaryDirectory
    
    let filePath = docDir2.appendingPathComponent("rendered-Video.mp4")
    deleteFile(filePath)
    
    if FileManager.default.fileExists(atPath: myDocPath!) {
        do {
            try FileManager.default.removeItem(atPath: myDocPath!)
        } catch let error {
            print(error)
        }
    }
    
    exportSession?.outputURL = filePath
    exportSession?.outputFileType = AVFileType.mp4
    exportSession?.shouldOptimizeForNetworkUse = true
    
    let start = CMTimeMakeWithSeconds(0.0, preferredTimescale: 0)
    let range = CMTimeRange(start: start, duration: avAsset.duration)
    exportSession?.timeRange = range
    
    exportSession?.exportAsynchronously { () -> Void in
        do {
            try FileManager.default.removeItem(atPath: videoURL.path)
        } catch let error {
            print(error)
        }
        switch exportSession!.status {
        case .failed:
            completion(nil, uiImage)
        case .cancelled:
            completion(nil, uiImage)
        case .completed:
            completion(exportSession?.outputURL, uiImage)
        default:
            break
        }
    }
}

func encodeAudio(audioURL: URL, completion: @escaping (_ result: URL?) -> Void) {
    
    let asset = AVAsset.init(url: audioURL)
    
    let exportSession = AVAssetExportSession.init(asset: asset, presetName: AVAssetExportPresetHighestQuality)
    
    let docDir2 = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0] as NSURL
    
    let filePath = docDir2.appendingPathComponent("rendered-Sound.mp4")
    
    deleteFile(filePath!)
    
    exportSession?.outputFileType = AVFileType.mp4
    
    exportSession?.outputURL = filePath
    
    exportSession?.metadata = asset.metadata
    
    exportSession?.exportAsynchronously(completionHandler: {
        switch exportSession!.status {
        case .failed:
            completion(nil)
        case .cancelled:
            completion(nil)
        case .completed:
            completion(exportSession?.outputURL)
        default:
            break
        }
    })
}

// MARK: delete file with url
func deleteFile(_ filePath: URL) {
    guard FileManager.default.fileExists(atPath: filePath.path) else {
        return
    }
    do {
        try FileManager.default.removeItem(atPath: filePath.path)
    } catch {
        fatalError("unableDelete".localizedFromJSON + "\(error) : \(#function).")
    }
}

// detect video orientaation
extension AVAsset {
    func videoOrientation() -> (orientation: UIInterfaceOrientation, device: AVCaptureDevice.Position) {
        var orientation: UIInterfaceOrientation = .unknown
        var device: AVCaptureDevice.Position = .unspecified
        
        let tracks: [AVAssetTrack] = self.tracks(withMediaType: AVMediaType.video)
        if let videoTrack = tracks.first {
            
            let t = videoTrack.preferredTransform
            
            if t.a == 0 && t.b == 1.0 && t.d == 0 {
                orientation = .portrait
                
                if t.c == 1.0 {
                    device = .front
                } else if t.c == -1.0 {
                    device = .back
                }
            } else if t.a == 0 && t.b == -1.0 && t.d == 0 {
                orientation = .portraitUpsideDown
                
                if t.c == -1.0 {
                    device = .front
                } else if t.c == 1.0 {
                    device = .back
                }
            } else if t.a == 1.0 && t.b == 0 && t.c == 0 {
                orientation = .landscapeRight
                
                if t.d == -1.0 {
                    device = .front
                } else if t.d == 1.0 {
                    device = .back
                }
            } else if t.a == -1.0 && t.b == 0 && t.c == 0 {
                orientation = .landscapeLeft
                
                if t.d == 1.0 {
                    device = .front
                } else if t.d == -1.0 {
                    device = .back
                }
            }
        }
        return (orientation, device)
    }
}

/// Загрузчик видео в рамках поиска бага с гличем при просмотре видео в чате
final class VideoDownloader {
    static let shared = VideoDownloader()
    
    private init() { }
    
    func loadVideo(url: URL?, completion: @escaping (URL?, NSError?) -> Void) {
        guard let url = url else {
            return
        }
        let request = URLRequest(url: url)
        AF.request(request).responseData { [weak self] response in
            guard response.error == nil else {
                completion(nil, response.error! as NSError)
                return
            }
            guard let data = try? response.result.get() else {
                completion(nil, nil)
                return
            }
            let url = self?.saveFile(name: url.lastPathComponent, data: data)
            completion(url, nil)
        }
    }
    
    private func saveFile(name: String, data: Data) -> URL? {
        let fileManager = FileManager.default
        let name = name.replacingOccurrences(of: ".mp4", with: "")
        guard let tmpDirURL = try? fileManager.url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true) else {
            return nil
        }
        let outputURL = tmpDirURL.appendingPathComponent(name).appendingPathExtension(".mp4")
        if fileManager.fileExists(atPath: outputURL.path) {
            return outputURL
        } else if fileManager.createFile(atPath: outputURL.path, contents: data) {
            return outputURL
        }
        return outputURL
    }
}
