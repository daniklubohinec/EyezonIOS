//
//  UIViewController.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 13/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa
import SafariServices

extension UIViewController {
    func topViewController() -> UIViewController {
        var topController = self
        while let presentedViewController = topController.presentedViewController {
            topController = presentedViewController
        }
        return topController
    }
    
    func present(_ viewControllerToPresent: UIViewController?, animated flag: Bool, completion: (() -> Void)? = nil) {
        guard let viewController = viewControllerToPresent else {
            return
        }
        self.present(viewController, animated: flag, completion: completion)
    }
    
    // Hide keyboard when tapped arround textField
    func hideKeyboardWhenTappedAround(_ viewForTap: UIView) {
        let tap: UITapGestureRecognizer = UITapGestureRecognizer(target: self, action: #selector(UIViewController.dismissKeyboard))
        tap.cancelsTouchesInView = false
        viewForTap.addGestureRecognizer(tap)
    }
    
    @objc func dismissKeyboard() {
        view.endEditing(true)
    }
    
    // Open link in Safari extension
    func openLink(_ link: String) {
        guard let url = URL(string: link) else { return }
        if url.isValid == true {
            let svc = SFSafariViewController(url: url)
            svc.preferredBarTintColor = R.color.c101010()
            svc.preferredControlTintColor = R.color.cFF2D55()
            self.present(svc, animated: true, completion: nil)
        } else {
            showErrorAlert("invalidURL".localizedFromJSON)
        }
    }
    
    func showErrorAlert(_ text: String) {
        AlertViewController.showAlert(
            firstAction: (
                action: {
                },
                title: "close".localizedFromJSON,
                comleteAction: true,
                style: .destructive
            ),
            secondAction: (
                action: nil,
                title: "",
                style: .normal
            ),
            title: "error".localizedFromJSON,
            text: text
        )
    }
    
    static func showErrorAlert(with text: String) {
        AlertViewController.showAlert(
            firstAction: (
                action: {
                },
                title: "close".localizedFromJSON,
                comleteAction: true,
                style: .destructive
            ),
            secondAction: (
                action: nil,
                title: "",
                style: .normal
            ),
            title: "error".localizedFromJSON,
            text: text
        )
    }
    
    // Check new AppStore version of app
    func appUpdateAlert() {
        AlertViewController.showAlert(
            firstAction: (
                action: {
                },
                title: "afterUpdateAlertFirstAction".localizedFromJSON,
                comleteAction: true,
                style: .normal
            ),
            secondAction: (
                action: {
                    if let url = URL(string: "itms-apps://apple.com/app/id1482251586") {
                        UIApplication.shared.open(url)
                    }
                },
                title: "update".localizedFromJSON,
                style: .destructive
            ),
            title: "appUpdateTitle".localizedFromJSON,
            text: "appUpdateSubtitle".localizedFromJSON,
            isVertical: true
        )
    }
    
    func unsupportedAppUpdateAlert() {
        AlertViewController.showAlert(
            firstAction: (
                action: {
                    if let url = URL(string: "itms-apps://apple.com/app/id1482251586") {
                        UIApplication.shared.open(url)
                    }
                },
                title: "update".localizedFromJSON,
                comleteAction: false,
                style: .destructive
            ),
            title: "unsupportedAppUpdateTitle".localizedFromJSON,
            text: "unsupportedAppUpdateSubtitle".localizedFromJSON,
            isVertical: true
        )
    }
    
    enum VersionError: Error {
        case invalidResponse, invalidBundleInfo
    }
    
    // update of Privacy Policy
    func privacyPolicyUpdateAlert() {
        AlertViewController.showAlert(
            firstAction: (
                action: {
                },
                title: "acquainted".localizedFromJSON,
                comleteAction: true,
                style: .destructive
            ),
            title: "privacyPolicyUpdateTitle".localizedFromJSON,
            text: "privacyPolicyUpdateSubtitle".localizedFromJSON,
            isVertical: true
        )
    }
    
    func roundDate(_ value: Int, _ datePicker: UIDatePicker) {
        let calendar = Calendar.current
        let rightNow = Date()
        let interval = value
        let nextDiff = interval - calendar.component(.minute, from: rightNow) % interval
        let nextDate = calendar.date(byAdding: .minute, value: nextDiff, to: rightNow) ?? Date()
        datePicker.date = nextDate
    }
    
//    private static var loader: UIView?
//    func showLoading() {
//        hideLoading()
//        let newLoader = LoadingView()
//        guard let keyWindow = UIApplication.shared.windows.filter({ $0.isKeyWindow }).first else {
//            return
//        }
//        let view = UIView()
//        view.translatesAutoresizingMaskIntoConstraints = false
//        view.backgroundColor = R.color.c000000o60()
//        view.frame = keyWindow.frame
//        view.addSubview(newLoader)
//        newLoader.pin(to: view)
//        keyWindow.addSubview(view)
//        keyWindow.bringSubviewToFront(view)
//        if let topVCView = keyWindow.topViewController()?.view {
//            view.pin(to: keyWindow, topOffset: topVCView.frame.origin.y)
//        } else {
//            view.pin(to: keyWindow)
//        }
//        // newLoader.startLoading()
//        UIViewController.loader = view
//    }
    
//    func hideLoading() {
//        DispatchQueue.main.async {
//            UIViewController.loader?.removeFromSuperview()
//        }
//    }
}

extension AlertViewController {
    @IBAction func privacyPolicyAction(gesture: UITapGestureRecognizer) {
        let text = (subtitleLabel.text)!
        let privacyRange = (text as NSString).range(of: "privacyPolicyUpdateLinkButton".localizedFromJSON)
        
        if gesture.didTapAttributedTextInLabel(label: subtitleLabel, inRange: privacyRange) {
            openLink("privacyPolicyLink".localizedFromJSON)
        }
    }
    
    func setupPrivacyPolicyUpdate() {
        let text = (subtitleLabel.text)!
        let underlineAttriString = NSMutableAttributedString(string: text)
        let range1 = (text as NSString).range(of: "privacyPolicyUpdateLinkButton".localizedFromJSON)
        underlineAttriString.addAttribute(NSAttributedString.Key.underlineStyle, value: NSUnderlineStyle.single.rawValue, range: range1)
        underlineAttriString.addAttribute(NSAttributedString.Key.foregroundColor, value: R.color.cFF2D55() ?? .systemPink, range: range1)
        subtitleLabel.attributedText = underlineAttriString
    }
}
