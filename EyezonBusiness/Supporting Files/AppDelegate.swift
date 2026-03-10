//
//  AppDelegate.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 12/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa
import Firebase

@UIApplicationMain
class AppDelegate: UIResponder, UIApplicationDelegate {
    
    var window: UIWindow?
    var pushToken: String?
    
    let disposeBag = DisposeBag()
    let loginSwitcher = LoginSwitcher()
    private var appFinishLaunch = false
    var background = false
    private let authApi: AuthApiProtocol? = AuthApi.shared
    private let pushNotificationHandler = PushNotificationHandler.shared
    
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // Override point for customization after application launch.
        _ = HostConfigurer()
        FirebaseApp.configure()
        registerForPushNotifications()
        return true
    }
    
    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        let tokenChars = (deviceToken as NSData).bytes.assumingMemoryBound(to: CChar.self)
        var tokenString = ""
        for i in 0..<deviceToken.count {
            tokenString += String(format: "%02.2hhx", arguments: [tokenChars[i]])
        }
        self.pushToken = tokenString
        authApi?.updatePushToken(token: tokenString)
            .subscribe()
            .disposed(by: disposeBag)
        print("Device Token: \(tokenString)")
    }
    
    func applicationDidEnterBackground(_ application: UIApplication) {
        background = true
    }
    
    func applicationWillEnterForeground(_ application: UIApplication) {
        background = false
    }
    
    func applicationWillResignActive(_ application: UIApplication) {
    }
    
    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error) {
            print("Failed to register: \(error)")
        }
    
    func registerForPushNotifications() {
        UNUserNotificationCenter.current().delegate = self
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] granted, _ in
                print("Permission granted: \(granted)")
                guard granted else { return }
                self?.getNotificationSettings()
            }
    }
    
    func getNotificationSettings() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized else {
                return
            }
            DispatchQueue.main.async {
                UIApplication.shared.registerForRemoteNotifications()
            }
            print("Notification settings: \(settings)")
        }
    }
}

extension AppDelegate: UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        let userInfo = response.notification.request.content.userInfo
        pushNotificationHandler.handle(userInfo: userInfo)
        completionHandler()
    }
    
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        let options = pushNotificationHandler.handleInApp(userInfo: notification.request.content.userInfo)
        completionHandler(options)
    }
    
    func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any], fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        pushNotificationHandler.handleSilent(userInfo: userInfo) {
            completionHandler(.noData)
        }
    }
}
