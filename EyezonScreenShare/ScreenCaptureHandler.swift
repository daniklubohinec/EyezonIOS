//
//  SampleHandler.swift
//  EyezonScreenShare
//
//  Created by Denis Borodavchenko on 18.01.2022.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import ReplayKit
import WebRTC
//import FPWCSApi2

final class ScreenCaptureHandler: RPBroadcastSampleHandler {
    private let streamName = String(describing: ScreenCaptureHandler.self)
    private var streamContainerName: String?
    private var userDefaults: UserDefaults {
        UserDefaults(suiteName: "group.eyezon") ?? .standard
    }
    private var publishStream: FPWCSApi2Stream?
    private var session: FPWCSApi2Session?
    private var refreshed = false
    
    private var capturer: ScreenCapturer = ScreenCapturer()
    private var urlServer: String? {
        guard let urlServer = userDefaults.string(forKey: "urlServer") else {
            return nil
        }
        return urlServer
    }
    
    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        if let streamContainerName = userDefaults.string(forKey: "streamContainerName") {
            StreamInjectService.shared.setStreamContainerName(streamContainerName)
            self.streamContainerName = streamContainerName
        }
        guard let urlServer = self.urlServer else {
            return
        }
        
        if session == nil {
            let options = FPWCSApi2SessionOptions()
            options.urlServer = urlServer
            options.appKey = "defaultApp"
            session = try? FPWCSApi2.createSession(options)
            session?.on(.fpwcsSessionStatusEstablished, callback: { [weak self] _ in
                guard let strongSelf = self,
                      let session = strongSelf.session else {
                          return
                      }
                do {
                    try strongSelf.create(from: session)
                } catch {
                    print(error)
                }
            })
            
            session?.on(.fpwcsSessionStatusDisconnected, callback: { _ in
                self.onDisconnected()
            })
            
            session?.on(.fpwcsSessionStatusFailed, callback: { _ in
                self.onDisconnected()
            })
            session?.connect()
        }
    }
    
    private func create(from session: FPWCSApi2Session) throws {
        let options = FPWCSApi2StreamOptions()
        options.transport = .fpwcsTransportTCP
        options.name = session.getID()
        options.record = true
        options.constraints = FPWCSApi2MediaConstraints(audio: false, videoCapturer: capturer)
        try publishStream = session.createStream(options)
        
        publishStream?.on(.fpwcsStreamStatusPublishing, callback: { [weak self] _ in
            self?.userDefaults.set(options.name!, forKey: "shareLocalStreamName")
            StreamInjectService.shared.createMixer(completion: { _ in
                StreamInjectService.shared.addStreamToMixer(streamName: options.name, hasVideo: "true", completion: { _ in })
            })
        })
        
        publishStream?.on(.fpwcsStreamStatusUnpublished, callback: { [weak self] _ in
            self?.onDisconnected()
        })
        
        publishStream?.on(.fpwcsStreamStatusFailed, callback: { [weak self] _ in
            self?.onDisconnected()
        })
        try publishStream?.publish()
    }
    
    func onDisconnected() {
        session?.disconnect()
        try? publishStream?.stop()
        session = nil
        publishStream = nil
    }
    
    override func broadcastPaused() {
        publishStream?.muteAudio()
        publishStream?.muteVideo()
    }
    
    override func broadcastResumed() {
        publishStream?.unmuteAudio()
        publishStream?.unmuteVideo()
    }
    
    override func broadcastFinished() {
        onDisconnected()
    }
    
    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        capturer.processSampleBuffer(sampleBuffer, with: sampleBufferType)
    }
}
