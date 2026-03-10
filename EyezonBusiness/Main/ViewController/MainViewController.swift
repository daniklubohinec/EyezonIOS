//
//  MainViewController.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 12/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

protocol SwitchStateProtocol: AnyObject {
    func stateChanged()
}

class MainViewController: RootViewController {
    
    @IBOutlet weak var switchBackView: UIView!
    @IBOutlet weak var switchLabel: UILabel!
    @IBOutlet weak var homeButton: UIButton!
    @IBOutlet weak var profileButton: UIButton!
    @IBOutlet weak var switchButton: UIButton!
    @IBOutlet weak var switchLabelTrailingConstraint: NSLayoutConstraint!
    @IBOutlet weak var switchLabelLeadingConstraint: NSLayoutConstraint!
    private weak var delegate: SwitchStateProtocol?
    
    let disposeBag = DisposeBag()
    
    var viewModel: MainViewModel!
    
    var isOn: Bool!
    
    var dialogIdFromPush: String?
    
    public let tabBar = PublishSubject<Int>.init()
    private var tabs: [UIButton] = []
    var currentIndex: Int = 0 {
        didSet {
            setCurrentTab(currentIndex)
        }
    }
    private var statusChanged: Bool! {
        didSet(newValue) {
            guard statusChanged != newValue else {
                return
            }
            switchIsOn(statusChanged)
        }
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        viewModel = MainViewModel()
        _ = NotificationToastController.shared
        
        viewModel.errors
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.preventLoading()
                strongSelf.showErrorAlert("connectingError".localizedFromJSON)
            })
            .subscribe()
            .disposed(by: disposeBag)
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(self.checkUserStatusOnLoadData(notification:)),
            name: Notification.Name("checkUserStatus"),
            object: nil
        )
        
        viewModel.stateUpdated
            .subscribe(onNext: { [weak self] in
                DispatchQueue.main.async {
                    self?.preventLoading()
                    NotificationCenter.default.post(name: NSNotification.Name("statusChanged"), object: nil)
                }
            }, onError: { [weak self] _ in
                self?.preventLoading()
            })
            .disposed(by: disposeBag)
        
        switchButton.rx.tap
            .asDriver()
            .do(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.presentLoading()
                logEvents(ActionSwitchMainWindow)
                if strongSelf.isOn == false {
                    strongSelf.switchIsOn(true, withAnimation: true)
                } else if strongSelf.isOn == true {
                    strongSelf.switchIsOn(false, withAnimation: true)
                }
                strongSelf.delegate?.stateChanged()
            })
            .debounce(.milliseconds(500))
            .drive(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.viewModel.changeButtonState(to: strongSelf.isOn ? UserState.Active : UserState.Away)
            })
            .disposed(by: disposeBag)
        
                profileButton.rx.tap
                .asDriver()
                .drive(onNext: { [weak self] _ in
                    guard let strongSelf = self else { return }
                    if WidgetVersionManager.shared.isNewWidget {
                        strongSelf.navigationController?.setNavigationBarHidden(false, animated: false)
                    } else {
                        strongSelf.navigationController?.setNavigationBarHidden(true, animated: false)
                    }
                })
                .disposed(by: disposeBag)
                
                homeButton.rx.tap
                .asDriver()
                .drive(onNext: { [weak self] _ in
                    guard let strongSelf = self else { return }
                    if WidgetVersionManager.shared.isNewWidget {
                        strongSelf.navigationController?.setNavigationBarHidden(true, animated: false)
                    }
                })
                .disposed(by: disposeBag)
                
                homeButton.isUserInteractionEnabled = false
                profileButton.isUserInteractionEnabled = true
                
                tabs = [homeButton, profileButton]
                bindButtons()
                
                checkForTheNewAppStoreVersion()
                //        showPrivacyPolicyUpdateAlert()
                _ = NotificationCenter.default.addObserver(forName: ChangeStatusFromAlert, object: nil, queue: nil, using: { [weak self] _ in
                    guard let strongSelf = self else {
                        return
                    }
                    DispatchQueue.main.async {
                        strongSelf.viewModel.changeButtonState(to: .Active)
                        strongSelf.presentLoading()
                        logEvents(ActionSwitchMainWindow)
                        strongSelf.switchIsOn(true, withAnimation: true)
                    }
                })
                
                // Current user state
                if let state = UserStore.shared.user.value?.state {
                    isOn = state == .Active
                } else {
                    isOn = false
                }
        
        switchIsOn(isOn)
    }
    
    @objc func checkUserStatusOnLoadData(notification: Notification) {
        viewModel.stateUpdated
            .subscribe(onNext: { [weak self] in
                DispatchQueue.main.async {
                    self?.preventLoading()
                }
            }, onError: { [weak self] _ in
                self?.preventLoading()
            })
            .disposed(by: disposeBag)
        
        viewModel.checkStatus()
        viewModel.statusValueObservable
            .subscribe(onNext: { [weak self] isOn in
                guard let strongSelf = self else {
                    return
                }
                DispatchQueue.main.async {
                    strongSelf.statusChanged = isOn
                }
            })
            .disposed(by: disposeBag)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: true)
        viewModel.updateLocale()
    }
    
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }
    
    // Switch on/off animation
    func switchIsOn(_ on: Bool, withAnimation: Bool = false) {
        if withAnimation {
            UIView.animate(withDuration: 0.2) {
                self.setupSwitch(on)
            }
        } else {
            setupSwitch(on)
        }
    }
    
    private func setupSwitch(_ on: Bool) {
        let langCode = Locale.current.languageCode
        if langCode == "ar" {
            switchButton.contentHorizontalAlignment = on ? .left : .right
        } else {
            switchButton.contentHorizontalAlignment = on ? .right : .left
        }
        switchLabelTrailingConstraint.constant = on ? 52 : 16
        switchLabelLeadingConstraint.constant = on ? 16 : 52
        isOn = on
        switchBackView.backgroundColor = on ? R.color.cFF2D55() : R.color.c9F9F9F()
        switchLabel.text = on ? "available".localizedFromJSON : "unavailable".localizedFromJSON
        switchButton.setImage(on ? R.image.switchOn() : R.image.switchOff(), for: .normal)
        view.layoutIfNeeded()
    }
    
    // In a storyboard-based application, you will often want to do a little preparation before navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard let mainPageViewController = segue.destination as? MainPageViewController else { return }
        mainPageViewController.mainViewController = self
        mainPageViewController.parentVC = self
        delegate = mainPageViewController.getDelegate()
    }
    
    func combineTapAndReference(_ button: UIButton) -> Observable<(Void, UIButton)> {
        return Observable.combineLatest(button.rx.tap, Observable.just(button))
    }
    
    // Change tabBar button color at active tab
    public func setCurrentTab(_ tab: Int) {
        let selectedButton = self.tabs[tab]
        selectedButton.tintColor = .white
        tabBar.onNext(tab)
        
        for button in self.tabs where button != selectedButton {
            button.tintColor = R.color.c656565()
        }
        
        if homeButton.tintColor == .white {
            homeButton.isUserInteractionEnabled = false
            profileButton.isUserInteractionEnabled = true
        } else {
            homeButton.isUserInteractionEnabled = true
            profileButton.isUserInteractionEnabled = false
        }
    }
    
    private func bindButtons() {
        Observable
            .from(tabs)
            .map { self.combineTapAndReference($0) }
            .merge()
            .subscribe(onNext: { [weak self] button in
                guard let strongSelf = self else { return }
                strongSelf.setCurrentTab(strongSelf.tabs.firstIndex(of: button.1) ?? 0)
            })
            .disposed(by: disposeBag)
    }
    
    func currentTab() -> Int {
        return profileButton.isUserInteractionEnabled ? 0 : 1
    }
    
    func showPrivacyPolicyUpdateAlert() {
        guard !UserDefaults.standard.bool(forKey: "privacyPolicyUpdateAlertShown") else { return }
        self.privacyPolicyUpdateAlert()
        UserDefaults.standard.set(true, forKey: "privacyPolicyUpdateAlertShown")
    }
    
    func checkForTheNewAppStoreVersion() {
        let releasedVersion = "releasedAppVersion".localizedFromJSON
        let supportedVersion = "supportedAppVersion".localizedFromJSON
        guard let info = Bundle.main.infoDictionary,
              let currentVersion = info["CFBundleShortVersionString"] as? String
        else { return }
        if currentVersion <= supportedVersion {
            self.unsupportedAppUpdateAlert()
        } else {
            if currentVersion < releasedVersion {
                if newAppStoreVersionAlertShown == false {
                    self.appUpdateAlert()
                    newAppStoreVersionAlertShown = true
                }
            }
        }
    }
}
