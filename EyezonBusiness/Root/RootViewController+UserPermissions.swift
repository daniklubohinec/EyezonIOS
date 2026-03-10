//
//  RootViewController+UserPermissions.swift
//  EyezonBusiness
//
//  Created by Ivan Shokurov on 12/2/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation
import AVKit

extension RootViewController: UserPermissions {
    
    // MARK: – Public API
    func requestCameraPermissionIfNeeded(_ completion: @escaping UserPermissionResult) {
        self.requestPermission(for: .video, andThenCallCompletion: completion)
    }
    
    func requestMicrophonePermissionIfNeeded(_ completion: @escaping UserPermissionResult) {
        self.requestPermission(for: .audio, andThenCallCompletion: completion)
    }
    
    // MARK: – Private API
    private enum AlertCaseAboutUnablePermission {
        
        case noCameraPermission
        case noMicrophonePermission
        case undefined
        
        init(byMediaType type: AVMediaType) {
            switch type {
            case .audio:
                self = .noMicrophonePermission
            case .video:
                self = .noCameraPermission
            default:
                self = .undefined
            }
        }
        
        var title: String {
            switch self {
            case .noCameraPermission:
                return "cameraAccessDenied".localizedFromJSON
            case .noMicrophonePermission:
                return "microphoneAccessDenied".localizedFromJSON
            case .undefined:
                return "unknownError".localizedFromJSON
            }
        }
    }
    
    final private func requestPermission(for mediaType: AVMediaType, andThenCallCompletion completion: @escaping UserPermissionResult) {
        let authStatus = AVCaptureDevice.authorizationStatus(for: mediaType)
        switch authStatus {
        case .authorized:
            completion(true)
        case .denied:
            AVCaptureDevice.requestAccess(for: mediaType, completionHandler: { userHasGranted in
                DispatchQueue.main.async {
                    if !userHasGranted {
                        self.presentAlert(when: AlertCaseAboutUnablePermission(byMediaType: mediaType))
                    }
                    completion(userHasGranted)
                }
            })
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: mediaType, completionHandler: { userHasGranted in
                completion(userHasGranted)
            })
        default:
            AVCaptureDevice.requestAccess(for: mediaType, completionHandler: { userHasGranted in
                DispatchQueue.main.async {
                    if !userHasGranted {
                        self.presentAlert(when: AlertCaseAboutUnablePermission(byMediaType: mediaType))
                    }
                    completion(userHasGranted)
                }
            })
        }
    }
    
    final private func presentAlert(when alertCase: AlertCaseAboutUnablePermission) {
        let title = alertCase.title
        // let message = alertCase.message
        AlertViewController.showAlert(
            firstAction: (
                action: {  },
                title: "cancel".localizedFromJSON,
                comleteAction: true,
                style: .normal
            ),
            secondAction: (
                action: {
                    guard let settingsUrl = URL(string: UIApplication.openSettingsURLString) else {
                        return
                    }
                    if UIApplication.shared.canOpenURL(settingsUrl) {
                        UIApplication.shared.open(settingsUrl, completionHandler: { _ in })
                    }
                },
                title: "settings".localizedFromJSON,
                style: .destructive
            ),
            title: title,
            text: ""
        )
    }
}
