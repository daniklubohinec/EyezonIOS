//
//  LogInViewControllerExtension.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 23.02.23.
//  Copyright © 2023 Eyezon. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

extension LogInViewController {
    func setupIterface() {
        welcomeLabel.text = "welcomeBack".localizedFromJSON
        emailTextField.placeholder = "email".localizedFromJSON
        passTextField.placeholder = "password".localizedFromJSON
        countryNameLabel.text = "chooseCountryPlaceholder".localizedFromJSON
        widgetVersionLabel.text = "appVersionTitle".localizedFromJSON
        logInButton.setTitle("login".localizedFromJSON, for: .normal)
        
        let logoPlacehloderDifferences = welcomeLabel.frame.origin.y - (eyezonLogo.frame.origin.y + eyezonLogo.frame.height)
        
        eyezonLogo.isHidden = logoPlacehloderDifferences < 20 ? true : false
        welcomeLabel.isHidden = welcomeLabel.frame.origin.y < 20 ? true : false
        
        agreementsCheckmarkButton.setImage(R.image.pinkEmptyCheckmark(), for: .normal)
        
        if langCode == "ar" {
            emailTextField.textAlignment = .right
            passTextField.textAlignment = .right
        }
        
        agreementsLabel.text = "agreementsText".localizedFromJSON
        let text = (agreementsLabel.text)!
        let underlineAttriString = NSMutableAttributedString(string: text)
        let range1 = (text as NSString).range(of: "agreementsPrivacyPolicy".localizedFromJSON)
        underlineAttriString.addAttribute(NSAttributedString.Key.underlineStyle, value: NSUnderlineStyle.single.rawValue, range: range1)
        underlineAttriString.addAttribute(NSAttributedString.Key.foregroundColor, value: UIColor.white, range: range1)
        let range2 = (text as NSString).range(of: "agreementsTermsOfUse".localizedFromJSON)
        underlineAttriString.addAttribute(NSAttributedString.Key.underlineStyle, value: NSUnderlineStyle.single.rawValue, range: range2)
        underlineAttriString.addAttribute(NSAttributedString.Key.foregroundColor, value: UIColor.white, range: range2)
        agreementsLabel.attributedText = underlineAttriString
        
        let adminLoginAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont(name: "Montserrat", size: 13) ?? UIFont.systemFont(ofSize: 13),
            .foregroundColor: UIColor.white,
            .underlineStyle: NSUnderlineStyle.single.rawValue
        ]
        
        let attributeString = NSMutableAttributedString(
            string: "adminLogin".localizedFromJSON,
            attributes: adminLoginAttributes
        )
        adminLoginButton.setAttributedTitle(attributeString, for: .normal)
    }
    
    func bindButtons() {
        showPasswordButton.rx.tap
            .asObservable()
            .bind { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.passTextField.isSecureTextEntry.toggle()
                
                strongSelf.showPasswordButton.tintColor = strongSelf.passTextField.isSecureTextEntry ? R.color.cEBEBF5o60() : R.color.c38383a()
            }
            .disposed(by: disposeBag)
        
        chooseCountryButton.rx.tap
            .asObservable()
            .bind { [weak self] _ in
                ItemPickerViewController.showActionSheet(
                    title: "chooseCountryAlertTitle".localizedFromJSON,
                    subtitle: "chooseCountryAlertSubtitle".localizedFromJSON,
                    pickerType: .country,
                    items: CustomLocalize.shared.countries,
                    confirmAction: ({ _ in
                    }, "save".localizedFromJSON),
                    cancelAction: ({ }, "cancel".localizedFromJSON),
                    onViewController: self)
            }
            .disposed(by: disposeBag)
        
        chooseWidgetButton.rx.tap
            .asObservable()
            .bind { [weak self] in
                ItemPickerViewController.showActionSheet(
                    title: "chooseVersionAlertTitle".localizedFromJSON,
                    subtitle: "chooseVersionAlertSubtitle".localizedFromJSON,
                    pickerType: .version,
                    items: WidgetVersion.allCases.map({ WidgetActionSheetItem(from: $0) }),
                    confirmAction: ({ _ in
                    },
                                    "save".localizedFromJSON),
                    cancelAction: ({ },
                                   "cancel".localizedFromJSON),
                    onViewController: self)
            }
            .disposed(by: disposeBag)
        
        agreementsCheckmarkButton.rx.tap
            .asObservable()
            .bind { [weak self] _ in
                guard let strongSelf = self else { return }
                if strongSelf.agreementsCheckmarkButton.currentImage == R.image.pinkEmptyCheckmark() {
                    strongSelf.agreementsTapped.accept(true)
                    strongSelf.agreementsCheckmarkButton.setImage(R.image.pinkCheckmark(), for: .normal)
                } else {
                    strongSelf.agreementsTapped.accept(false)
                    strongSelf.agreementsCheckmarkButton.setImage(R.image.pinkEmptyCheckmark(), for: .normal)
                }
            }
            .disposed(by: disposeBag)
        
        adminLoginButton.rx.tap
            .asDriver()
            .drive(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.openLink("adminLoginLink".localizedFromJSON)
            })
            .disposed(by: disposeBag)
        
        logInButton.rx.tap
            .throttle(.nanoseconds(1000000), scheduler: MainScheduler.asyncInstance)
            .asObservable()
            .bind { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.login()
            }
            .disposed(by: disposeBag)
    }
}
