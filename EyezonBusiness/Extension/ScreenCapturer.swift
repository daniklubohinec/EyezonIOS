//
//  ScreenCapturer.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 18.01.2022.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation
import WebRTC
import ReplayKit
import Alamofire

final class ScreenCapturer: RTCVideoCapturer {
    let kNanosecondsPerSecond = 1000000000
    
    func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        switch sampleBufferType {
        case RPSampleBufferType.video:
            // Handle video sample buffer
            if CMSampleBufferGetNumSamples(sampleBuffer) != 1 || !CMSampleBufferIsValid(sampleBuffer) ||
                !CMSampleBufferDataIsReady(sampleBuffer) {
                return
            }
            
            let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer)
            if pixelBuffer == nil {
                return
            }
            
            let rtcPixelBuffer = RTCCVPixelBuffer(pixelBuffer: pixelBuffer!)
            let timeStampNs = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sampleBuffer)) *
            Float64(self.kNanosecondsPerSecond)
            
            let videoFrame = RTCVideoFrame(buffer: rtcPixelBuffer,
                                           rotation: ._0,
                                           timeStampNs: Int64(timeStampNs))
            self.delegate?.capturer(self, didCapture: videoFrame)
        case RPSampleBufferType.audioApp:
            // Handle audio sample buffer for app audio
            break
        case RPSampleBufferType.audioMic:
            // Handle audio sample buffer for mic audio
            break
        @unknown default:
            // Handle other sample buffer types
            fatalError("Unknown type of sample buffer")
        }
    }
}

final class StreamInjectService {
    static let shared = StreamInjectService()
    private var streamContainerName: String!
    private var userDefaults: UserDefaults {
        UserDefaults(suiteName: "group.eyezon") ?? .standard
    }
    private var urlServer: String!
    var publishingStreamURL: String {
        guard let data = userDefaults.data(forKey: "selectedCountry"),
              let country = try? JSONDecoder().decode(Country.self, from: data) else {
            return ""
        }
        return "https://records\(country.server).eyezon.online"
    }
    
    private init() { }
    
    func setStreamContainerName(_ value: String) {
        streamContainerName = value
    }
    
    func injectStream(injectingStreamName: String, completion: @escaping (Error?) -> Void) {
        guard let streamContainerName = streamContainerName else {
            return
        }
        let urlServer = publishingStreamURL.appending("/rest-api/stream/inject/startup")
        let params = [
            "localStreamName": streamContainerName,
            "remoteStreamName": injectingStreamName
        ]
        AF.request(
            urlServer,
            method: .post,
            parameters: params,
            encoding: JSONEncoding.default
        ).response { response in
            guard response.error == nil else {
                completion(response.error! as Error)
                return
            }
            print("!STREAM INJECT \(String(describing: response.response?.statusCode)) DATA \(String(describing: try? response.result.get()))")
            guard let data = try? response.result.get() else {
                completion(nil)
                return
            }
            print("!STREAM \(#function) \(String(describing: String(data: data, encoding: .utf8)))")
        }
    }
    
    func terminateMixer() {
        let urlServer = publishingStreamURL.appending("/rest-api/mixer/terminate")
        let params = [
            "uri": "mixer://mixer1"
        ]
        userDefaults.set(nil, forKey: "mixerStreamName")
        AF.request(
            urlServer,
            method: .post,
            parameters: params,
            encoding: JSONEncoding.default
        ).response { response in
            guard response.error == nil else {
                return
            }
            print("!STREAM TERMINATE MIXER \(String(describing: response.response?.statusCode)) DATA \(String(describing: try? response.result.get()))")
            guard let data = try? response.result.get() else {
                return
            }
            print("!STREAM \(#function) \(String(describing: String(data: data, encoding: .utf8)))")
        }
    }
    
    func createMixer(completion: @escaping (Error?) -> Void) {
        let urlServer = publishingStreamURL.appending("/rest-api/mixer/startup")
        let streamName = UUID().uuidString
        userDefaults.set(streamName, forKey: "mixerStreamName")
        let params: [String: Any] = [
            "uri": "mixer://mixer1",
            "localStreamName": streamName,
            "record": true,
            "mixerAppName": "defaultApp",
            "hasVideo": "true",
            "hasAudio": "true",
            "mixerVideoWidth": 720,
            "mixerVideoHeight": 1280,
            "mixerVideoLayoutDesktopKeyWord": "desktop",
            "mixerVideoDesktopFullscreen": true,
            "mixerShowSeparateAudioFrame": false,
            "mixerVideoQuality": 6,
            "mixerVideoStableFpsThreshold": 10,
            "mixerOutBufferPollingTime": 20,
            "mixerVideoBitrateKbps": 500,
            "mixerVideoProfileLevel": "42c02a"
        ]
        AF.request(
            urlServer,
            method: .post,
            parameters: params,
            encoding: JSONEncoding.default
        ).response { response in
            guard response.error == nil else {
                completion(response.error! as Error)
                return
            }
            print("!STREAM CREATE MIXER \(String(describing: response.response?.statusCode)) DATA \(String(describing: try? response.result.get()))")
            guard let data = try? response.result.get() else {
                completion(nil)
                return
            }
            print("!STREAM \(#function) \(String(describing: String(data: data, encoding: .utf8)))")
        }
    }
    
    func addStreamToMixer(streamName: String, hasVideo: String = "false", completion: @escaping (Error?) -> Void) {
        let urlServer = publishingStreamURL.appending("/rest-api/mixer/add")
        let params: [String: Any] = [
            "uri": "mixer://mixer1",
            "remoteStreamName": streamName,
            "hasVideo": hasVideo,
            "hasAudio": "true"
        ]
        AF.request(
            urlServer,
            method: .post,
            parameters: params,
            encoding: JSONEncoding.default
        ).response { response in
            guard response.error == nil else {
                completion(response.error! as Error)
                return
            }
            print("!STREAM ADD TO MIXER \(String(describing: response.response?.statusCode)) DATA \(String(describing: try? response.result.get()))")
            guard let data = try? response.result.get() else {
                completion(nil)
                return
            }
            print("!STREAM \(#function) \(String(describing: String(data: data, encoding: .utf8)))")
        }
    }
}
