//
//  IncomingViewController.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 16.05.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa
import RxDataSources

class IncomingViewController: RootViewController {
    
    @IBOutlet weak var activeTableView: UITableView!
    @IBOutlet weak var placeholderImageView: UIImageView!
    @IBOutlet weak var placeholderLabel: UILabel!
    
    let disposeBag = DisposeBag()
    
    var dataSource: RxTableViewSectionedReloadDataSourceWithReloadSignal<AnimatableSectionModel<String, CellModel>>!
    var viewModel: IncomingViewModel!
    
    var dialogIdFromPush: String?
    var refreshControl = UIRefreshControl()
    private var isAppearance = false
    private var oldUserState: UserState?
    private var isLoadingNow: Bool = false
    
    override func viewDidLoad() {
        super.viewDidLoad()
        oldUserState = UserStore.shared.user.value?.state
        viewModel = IncomingViewModel()
        
        dataSource = RxTableViewSectionedReloadDataSourceWithReloadSignal<AnimatableSectionModel<String, CellModel>>(configureCell: { [weak self] (_, table, _, item) -> UITableViewCell in
            guard let strongSelf = self else {
                return .init()
            }
            switch item {
            case .Active(let dialog):
                return strongSelf.createCell(with: dialog, from: table)
            default:
                return UITableViewCell()
            }
        })
        
        dataSource.animationConfiguration = AnimationConfiguration(insertAnimation: .fade,
                                                                   reloadAnimation: .fade,
                                                                   deleteAnimation: .fade)
        
        activeTableView.rx.setDelegate(self)
            .disposed(by: disposeBag)
        
        activeTableView.rx.itemDeleted
            .subscribe { [weak self] in
                guard let strongSelf = self else {
                    return
                }
                strongSelf.viewModel.removeItem(at: $0.element!)
            }
            .disposed(by: disposeBag)
        
        activeTableView.rx.itemInserted
            .subscribe { [weak self] in
                guard let indexPath = $0.element, let strongSelf = self else {
                    return
                }
                if strongSelf.viewModel.getDialog(at: indexPath).status != .Accepted {
                    strongSelf.viewModel.acceptDialog(at: indexPath)
                } else {
                    strongSelf.tableView(strongSelf.activeTableView, didSelectRowAt: indexPath)
                }
            }
            .disposed(by: disposeBag)
        
        viewModel.errors
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] error in
                guard let strongSelf = self else { return }
                strongSelf.refreshControl.endRefreshing()
                strongSelf.showPlaceholder(true)
                strongSelf.preventLoading()
                if case .Error(_, _, let message) = error, message == "Provided refresh token is not valid" {
                    return
                }
                strongSelf.showErrorAlert("connectingError".localizedFromJSON)
            })
            .subscribe()
            .disposed(by: disposeBag)
        
        viewModel.totalCountObserve
                .asObservable()
                .subscribe(onNext: { [weak self] (count) in
                    guard let strongSelf = self else { return }
                    if count >= 0 {
                        DispatchQueue.main.async {
                            strongSelf.showPlaceholder(true)
                            strongSelf.preventLoading()
                            if let homePageVC = self?.parent as? HomePageViewController {
                                var countString = "\(count)"
                                if count >= 20, count % 10 == 0 {
                                    countString.append("+")
                                }
                                homePageVC.homeViewController?.requestCountLabel.text = countString
                                if homePageVC.homeViewController?.selectedIndex == 0 {
                                    homePageVC.homeViewController?.requestCountLabel.isHidden = count == 0 ? true : false
                                } else {
                                    homePageVC.homeViewController?.requestCountLabel.isHidden = true
                                }
                            }
                        }
                    }
                })
                .disposed(by: disposeBag)
                
                viewModel.isNeedReload
                .asObservable()
                .observe(on: MainScheduler.asyncInstance)
                .subscribe(onNext: { [weak self] (isNeedReload) in
                    if isNeedReload {
                        self?.preventLoading()
                        self?.activeTableView.reloadData()
                    }
                }).disposed(by: disposeBag)
                
                _ = NotificationCenter.default.addObserver(forName: NSNotification.Name("statusChanged"), object: nil, queue: .main) { [weak self] _ in
                    guard let strongSelf = self else { return }
                    if UserStore.shared.user.value?.state != strongSelf.oldUserState {
                        strongSelf.oldUserState = UserStore.shared.user.value?.state
                        strongSelf.viewModel.resetLimit()
                        strongSelf.viewModel.loadData(delay: .milliseconds(0))
                    }
                }
        
        setupDialogs()
        setupInterface()
        showPlaceholder(false)
        self.presentLoading()
        viewModel.loadData(delay: .milliseconds(0))
        bindOnNotificationAction()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        logEvents(ScreenDialogsActive)
        viewModel.updatePushIfNeeded()
        StreamAlertManager.shared.showAlert()
        showPlaceholder(true)
        
        _ = NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: nil) { [weak self] _ in
            guard let strongSelf = self else {
                return
            }
            if let mainVC = UIApplication.shared.windows.first?.topViewController() as? MainViewController,
               mainVC.currentTab() != 0 {
                return
            } else if let mainVC = UIApplication.shared.windows.first?.topViewController() as? MainViewController,
                      let homeVC = (mainVC.children.first as? MainPageViewController)?.orderedViewControllers[safe: 0] as? HomeViewController,
                      homeVC.selectedIndex != 0 {
                return
            }
            strongSelf.methodOfUpdateOnAppActivate()
        }
    }
    
    func methodOfUpdateOnAppActivate() {
        guard !isLoadingNow else {
            return
        }
        print("REQUEST WITH TYPE FIRED")
        isLoadingNow =  true
        DispatchQueue.global(qos: .utility).asyncAfter(
            deadline: .now() + 0.2,
            execute: {
                DispatchQueue.main.async {
                    self.presentLoading()
                }
                self.viewModel.resetLimit()
                self.viewModel.loadData(delay: .milliseconds(60), isNeedReload: true)
                self.isLoadingNow = false
            })
    }
    
    func setupInterface() {
        refreshControl.tintColor = UIColor.white
        refreshControl.addTarget(self, action: #selector(refresh(sender:)), for: UIControl.Event.valueChanged)
        activeTableView.addSubview(refreshControl)
    }
    
    func showPlaceholder(_ show: Bool) {
        guard let state = UserStore.shared.user.value?.state else { return }
        if state == .Active {
            placeholderLabel.text = "dontHaveRequests".localizedFromJSON
        } else {
            placeholderLabel.text = "incomingRequestAwayPlaceholder".localizedFromJSON
        }
        placeholderImageView.isHidden = !show
        placeholderLabel.isHidden = !show
    }
    
    @objc func refresh(sender: AnyObject) {
        viewModel.resetLimit()
        showPlaceholder(false)
        self.presentLoading()
        viewModel.loadData(delay: .milliseconds(500), isNeedReload: true)
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        print("----INCOMING----DEINIT-----")
    }
    
    private func bindOnNotificationAction() {
        NotificationToastController.shared.acceptedDialogIdObservable
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] dialog in
                guard let self = self,
                      let indexPath = self.viewModel.getDialogIndexPath(dialog: dialog) else {
                    return
                }
                AlertViewController.showAlert(
                    firstAction: (
                        action: {
                        },
                        title: "no".localizedFromJSON,
                        comleteAction: true,
                        style: .destructive
                    ),
                    secondAction: (
                        action: {
                            self.viewModel.acceptDialog(at: indexPath) { [weak self] in
                                logEvents(ActionDialogAccept)
                                self?.dialogAcceptedSomeoneElse()
                            }
                        },
                        title: "yes".localizedFromJSON,
                        style: .normal
                    ),
                    title: "replyDialogTitle".localizedFromJSON,
                    text: dialog.title
                )
            })
            .subscribe()
            .disposed(by: disposeBag)
    }
}
