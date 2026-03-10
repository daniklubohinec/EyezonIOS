//
//  LogInViewController.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 12/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa
import RxKeyboard

// swiftlint:disable function_body_length
class LogInViewController: RootViewController, UITextFieldDelegate {
    
    @IBOutlet weak var eyezonLogo: UIImageView!
    @IBOutlet weak var welcomeLabel: UILabel!
    @IBOutlet weak var agreementsLabel: UILabel!
    
    @IBOutlet weak var emailTextField: UITextField!
    @IBOutlet weak var passTextField: UITextField!
    @IBOutlet weak var showPasswordButton: UIButton!
    
    @IBOutlet weak var countryNameLabel: UILabel!
    @IBOutlet weak var chooseCountryButton: UIButton!
    
    @IBOutlet weak var widgetVersionLabel: UILabel!
    @IBOutlet weak var chooseWidgetButton: UIButton!
    
    @IBOutlet weak var agreementsCheckmarkButton: UIButton!
    @IBOutlet weak var logInButton: UIButton!
    
    @IBOutlet weak var centerConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var adminLoginButton: UIButton!
    
    @IBAction func tapLabel(gesture: UITapGestureRecognizer) {
        let text = (agreementsLabel.text)!
        let privacyRange = (text as NSString).range(of: "agreementsPrivacyPolicy".localizedFromJSON)
        let termsRange = (text as NSString).range(of: "agreementsTermsOfUse".localizedFromJSON)
        
        if gesture.didTapAttributedTextInLabel(label: agreementsLabel, inRange: privacyRange) {
            openLink("privacyPolicyLink".localizedFromJSON)
        } else if gesture.didTapAttributedTextInLabel(label: agreementsLabel, inRange: termsRange) {
            openLink("termsOfUseLink".localizedFromJSON)
        }
    }
    
    let disposeBag = DisposeBag()
    let langCode = Locale.current.languageCode
    
    var viewModel: LogInViewModel!
    var agreementsTapped = BehaviorRelay<Bool>(value: false)
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupIterface()
        bindButtons()
        
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillShow), name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillHide), name: UIResponder.keyboardWillHideNotification, object: nil)
        
        // Gesture recognisers
        let swipeRight = UISwipeGestureRecognizer(target: self, action: #selector(self.logoSwiped(gesture:)))
        swipeRight.direction = UISwipeGestureRecognizer.Direction.right
        self.eyezonLogo.addGestureRecognizer(swipeRight)
        
        // Text field delegates
        emailTextField.delegate = self
        passTextField.delegate = self
        
        let loginText = emailTextField.rx.text.trimmed.asObservable()
        let passwordText = passTextField.rx.text.trimmed.asObservable()
        
        viewModel = LogInViewModel(login: loginText, password: passwordText, agreements: agreementsTapped.asObservable())
        
        // Hide keyboard when tap any place
        hideKeyboardWhenTappedAround(self.view)
        
        logInButton.isHidden = false
        eyezonLogo.alpha = 1
        
        Observable.combineLatest(viewModel.payloadIsValid, viewModel.inProgress, viewModel.isCountrySelected, viewModel.isVersionSelected)
            .map { payloadIsValid, inProgress, countrySelected, versionSelecetd -> Bool in
                return payloadIsValid && !inProgress && countrySelected && versionSelecetd
            }
            .bind(to: logInButton.rx.isEnabledOpacity)
            .disposed(by: disposeBag)
        
        HostConfigurer.selectedCountryRelay
            .asObservable()
            .observe(on: MainScheduler.asyncInstance)
            .subscribe(onNext: { [weak self] country in
                guard let strongSelf = self else { return }
                guard let country = country else { return }
                strongSelf.countryNameLabel.textColor = .white
                strongSelf.countryNameLabel.text = country.localizedName()
                strongSelf.chooseCountryButton.setTitle("change".localizedFromJSON, for: .normal)
                strongSelf.viewModel.isCountrySelected.accept(true)
            })
            .disposed(by: self.disposeBag)
        
        WidgetVersionManager.selectedVersionRelay
            .asObservable()
            .observe(on: MainScheduler.asyncInstance)
            .subscribe(onNext: { [weak self] version in
                guard let strongSelf = self, let version = version else {
                    return
                }
                strongSelf.widgetVersionLabel.textColor = .white
                strongSelf.widgetVersionLabel.text = version.title
                strongSelf.chooseWidgetButton.setTitle("change".localizedFromJSON, for: .normal)
                strongSelf.viewModel.isVersionSelected.accept(true)
            })
            .disposed(by: disposeBag)
    }
    
    @objc func logoSwiped(gesture: UISwipeGestureRecognizer) {
        switch gesture.direction {
        case UISwipeGestureRecognizer.Direction.right:
            // set the sandbox server
            HostConfigurer.setChoosenCountry(onlyServerCode: "sandbox")
        default:
            break
        }
    }
    
    func login() {
        self.presentLoading()
        viewModel.login()
            .observe(on: MainScheduler.asyncInstance)
            .subscribe { [weak self] _ in
                self?.preventLoading()
                self?.updatePushToken()
            } onFailure: { error in
                print("updateTokenError: \(error)")
                self.preventLoading()
            }
            .disposed(by: disposeBag)
    }
    
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }
    
    func updatePushToken() {
        if let delegate = UIApplication.shared.delegate as? AppDelegate {
            if let token = delegate.pushToken {
                DispatchQueue.global().asyncAfter(deadline: .now() + 3) {
                    AuthApi.shared.updatePushToken(token: token)
                        .do(onCompleted: {
                        })
                        .subscribe()
                        .disposed(by: ProfileNetwork.shared.pushRequestDisposeBag)
                }
            }
        }
    }
    
    // Change active textField with Done button
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField == emailTextField {
            passTextField.becomeFirstResponder()
        } else if textField == passTextField {
            textField.resignFirstResponder()
        }
        return true
    }
    
    // Change elemnts position when keyboard isActive
    @objc func keyboardWillShow(notification: NSNotification) {
        if let keyboardSize = (notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue {
            let keyboardHeight = Int(keyboardSize.height + 20)
            let bottomY = Int(view.frame.height - (passTextField.frame.origin.y + passTextField.frame.height))
            let difference = keyboardHeight - bottomY
            UIView.animate(withDuration: 0.25) {
                self.eyezonLogo.alpha = 0
                self.logInButton.isHidden = true
                self.centerConstraint.constant -= CGFloat(difference)
                self.view.layoutIfNeeded()
            }
        }
    }
    
    @objc func keyboardWillHide(notification: Notification) {
        UIView.animate(withDuration: 0.25) {
            self.eyezonLogo.alpha = 1
            self.logInButton.isHidden = false
            self.centerConstraint.constant = 0
            self.view.layoutIfNeeded()
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        print("----LOGIN----DEINIT-----")
    }
}
