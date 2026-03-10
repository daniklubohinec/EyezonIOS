//
//  RecognitionService.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 06.04.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation
import Speech
import RxRelay
import RxSwift

final class RecognitionService {
    
    /// Nested types
    struct RecognitionLanguage: Equatable {
        let code: String
        let name: String
    }
    
    static var recognitionLanguageCodes: [RecognitionLanguage] {
        [
            RecognitionLanguage(code: "ar", name: "Arabic"),
            RecognitionLanguage(code: "es-MX", name: "Spanish (Mexico)"),
            RecognitionLanguage(code: "es-ES", name: "Spanish (Spain)"),
            RecognitionLanguage(code: "de-DE", name: "German (Germany)"),
            RecognitionLanguage(code: "tr-TR", name: "Turkish (Turkey)"),
            RecognitionLanguage(code: "uk-UA", name: "Ukrainian (Ukraine)"),
            RecognitionLanguage(code: "en-US", name: "English"),
            RecognitionLanguage(code: "ru-RU", name: "Русский")
        ]
    }
    
    private let audioEngine = AVAudioEngine()
    private var speechRecognizer: SFSpeechRecognizer?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let transcriptionRelay: BehaviorRelay<String?> = .init(value: nil)
    private var lastTranscriptionDate = Date()
    private var lastTranscriptionString: String?
    private var currentLangCode: String?
    private var timer: Timer?
    
    let transcriptionObservable: Observable<String?>
    
    init() {
        transcriptionObservable = transcriptionRelay.asObservable().share(replay: 1)
    }
    
    func prepareAndStartRecording(for languageCode: String) {
        fetchPermission(for: languageCode)
        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true, block: { [weak self] _ in
            guard let strongSelf = self else {
                return
            }
            let subDates = Date() - strongSelf.lastTranscriptionDate
            if subDates.second ?? 0 >= 5 {
                strongSelf.stopRecording()
                if let currentLangCode = strongSelf.currentLangCode {
                    strongSelf.startRecording(for: currentLangCode)
                    print("Recognized Restart task")
                }
            }
        })
        timer?.fire()
    }
    
    func stopRecording(final: Bool = false) {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        recognitionTask?.cancel()
        recognitionTask?.finish()
        request = nil
        if final {
            timer?.invalidate()
            timer = nil
        }
    }
    
    private func startRecording(for languageCode: String) {
        currentLangCode = languageCode
        speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "\(languageCode)"))
        request = SFSpeechAudioBufferRecognitionRequest()
        
        let node = audioEngine.inputNode
        let format = node.outputFormat(forBus: 0)
        
        node.installTap(
            onBus: 0,
            bufferSize: 1024,
            format: format
        ) { [weak self] buffer, _ in
            self?.request?.append(buffer)
        }
        
        audioEngine.prepare()
        try? audioEngine.start()
        
        startTask()
    }
    
    private func startTask() {
        guard let request = request else {
            return
        }
        recognitionTask = speechRecognizer?.recognitionTask(with: request, resultHandler: { [weak self] result, error in
            guard let strongSelf = self,
                  error == nil,
                  let transcription = result?.bestTranscription else {
                return
            }
            if let lastTranscriptionString = strongSelf.lastTranscriptionString, lastTranscriptionString != transcription.formattedString {
                strongSelf.transcriptionRelay.accept(transcription.formattedString)
            }
            strongSelf.lastTranscriptionDate = Date()
            strongSelf.lastTranscriptionString = transcription.formattedString
        })
    }
    
    private func fetchPermission(for languageCode: String) {
        SFSpeechRecognizer.requestAuthorization { [weak self] authStatus in
            switch authStatus {
            case .authorized:
                self?.startRecording(for: languageCode)
            case .denied:
                print("Speech recognition authorization denied")
            case .restricted:
                print("Not available on this device")
            case .notDetermined:
                print("Not determined")
            default:
                break
            }
        }
    }
}
