//
//  SettingsTableViewController.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 19/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

class SettingsTableViewController: RootTableViewController {
    
    @IBOutlet weak var navBarItem: UINavigationItem!
    
    @IBOutlet weak var userNameLabel: UILabel!
    
    @IBOutlet weak var accountLabel: UILabel!
    @IBOutlet weak var logOutLabel: UILabel!
    
    @IBOutlet weak var countryLabel: UILabel!
    @IBOutlet weak var countryNameLabel: UILabel!
    
    @IBOutlet weak var storeHoursLabel: UILabel!
    @IBOutlet weak var templateRepliesLabel: UILabel!
    
    @IBOutlet weak var gnockLabel: UILabel!
    @IBOutlet weak var privacyPolicyLabel: UILabel!
    @IBOutlet weak var termsOfUseLabel: UILabel!
    @IBOutlet weak var supportLabel: UILabel!
    
    @IBOutlet weak var accountNameBackView: UIView!
    @IBOutlet weak var logoutButtonBackView: UIView!
    
    @IBOutlet weak var storeHoursBackView: UIView!
    @IBOutlet weak var templateRepliesBackView: UIView!
    
    @IBOutlet weak var defaultCameraLabel: UILabel!
    @IBOutlet weak var defaultCameraSwitcher: UISwitch!
    
    @IBOutlet weak var privacyPolicyButtonBackView: UIView!
    @IBOutlet weak var termsOfUseButtonBackView: UIView!
    @IBOutlet weak var supportButtonBackView: UIView!
    
    let disposeBag = DisposeBag()
    
    var viewModel: SettingsViewModel!
    
    let appVersion = Bundle.main.infoDictionary!["CFBundleShortVersionString"]
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupInterface()
        
        viewModel = SettingsViewModel()
        
        viewModel.logOutEvents
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { _ in
                UserStore.shared.user.accept(nil)
            })
            .subscribe()
            .disposed(by: disposeBag)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        logEvents(ScreenSettings)
        if WidgetVersionManager.shared.isNewWidget {
            navigationController?.navigationBar.topItem?.title = "settings".localizedFromJSON
            navigationController?.setNavigationBarHidden(false, animated: true)
        } else {
            navigationController?.setNavigationBarHidden(false, animated: true)
        }
    }
    
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }
    
    func setupInterface() {
        navBarItem.title = "settings".localizedFromJSON
        
        let barFont = [NSAttributedString.Key.font: R.font.montserratSemiBold(size: 17.0)!]
        
        self.navigationController?.navigationBar.titleTextAttributes = barFont
        
        accountLabel.text = "account".localizedFromJSON
        countryLabel.text = "country".localizedFromJSON
        
        guard let countryName = HostConfigurer.selectedCountryRelay.value?.title else { return }
        countryNameLabel.text = countryName
        
        guard let userName = UserStore.shared.user.value?.fullName else { return }
        userNameLabel.text = userName
        
        logOutLabel.text = "logOut".localizedFromJSON
        
        storeHoursLabel.text = "storeHours".localizedFromJSON
        templateRepliesLabel.text = "templateReplies".localizedFromJSON
        defaultCameraLabel.text = "defaultCamera".localizedFromJSON
        
        gnockLabel.text = "gnock".localizedFromJSON
        privacyPolicyLabel.text = "privacyPolicy".localizedFromJSON
        termsOfUseLabel.text = "termsOfUse".localizedFromJSON
        supportLabel.text = "support".localizedFromJSON
        defaultCameraSwitcher.isOn = UserStore.shared.isFrontCameraByDefault
        
        defaultCameraSwitcher.rx.isOn
            .changed
            .subscribe(onNext: { isOn in
                UserStore.shared.isFrontCameraByDefault = isOn
            })
            .disposed(by: disposeBag)
    }
    
    override func numberOfSections(in tableView: UITableView) -> Int {
        return 3
    }
    
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch section {
        case 0:
            return 3
        case 1:
            return WidgetVersionManager.shared.isNewWidget ? 2 : 3
        case 2:
            return 4
        default:
            return 0
        }
    }
    
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell: UITableViewCell
        if WidgetVersionManager.shared.isNewWidget {
            switch indexPath.section {
            case 1:
                let row = indexPath.row == 3 ? indexPath.row + 3 : indexPath.row + 1
                cell = super.tableView(tableView, cellForRowAt: IndexPath(row: row, section: 1))
            default:
                cell = super.tableView(tableView, cellForRowAt: indexPath)
            }
        } else {
            cell = super.tableView(tableView, cellForRowAt: indexPath)
        }
        cell.accessoryView?.backgroundColor = .white
        return cell
    }
    
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        switch (indexPath.section, indexPath.row) {
        case (0, 2):
            logoutActionAlert()
        case (1, 0):
            logEvents(ScreenWorkingHours)
        case (1, 1):
            logEvents(ScreenAnswerTemplates)
        case (2, 0):
            openLink(WidgetVersionManager.shared.isNewWidget ? "gnockLink2.0".localizedFromJSON : "gnockLink".localizedFromJSON)
        case (2, 1):
            openLink("privacyPolicyLink".localizedFromJSON)
        case (2, 2):
            openLink("termsOfUseLink".localizedFromJSON)
        case (2, 3):
            openLink("supportLink".localizedFromJSON)
        default:
            break
        }
        tableView.deselectRow(at: indexPath, animated: true)
    }
    
    func logoutActionAlert() {
        AlertViewController.showAlert(
            firstAction: (
                action: {
                },
                title: "cancel".localizedFromJSON,
                comleteAction: true,
                style: .normal
            ),
            secondAction: (
                action: {
                    self.presentLoading()
                    self.viewModel.logout {
                        self.preventLoading()
                    }
                    logEvents(ActionLogOut)
                },
                title: "yesLeave".localizedFromJSON,
                style: .destructive
            ),
            title: "logoutAlertTitle".localizedFromJSON,
            text: "logoutAlertSubtitle".localizedFromJSON
        )
    }
    
    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch section {
        case 0:
            return "account".localizedFromJSON
        case 1:
            return "settings".localizedFromJSON
        case 2:
            return "information".localizedFromJSON
        default:
            return ""
        }
    }
    
    func version() -> String {
        let dictionary = Bundle.main.infoDictionary!
        if let version = dictionary["CFBundleShortVersionString"] as? String {
            if let build = dictionary["CFBundleVersion"] as? String {
                return "\nEyezon Business " + "for".localizedFromJSON + " IOS - " + "currentVersionHint".localizedFromJSON + " v\(version)" + "(\(build)). " + "lastVersionHint".localizedFromJSON + " " + "releasedAppVersion".localizedFromJSON
            }
        }
        return ""
    }
    
    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        switch section {
        case 2:
            return version()
        default:
            return ""
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        print("----SETTINGS----DEINIT-----")
    }
}
