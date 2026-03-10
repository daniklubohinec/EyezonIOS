//
//  ActiveViewController.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 16.05.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa
import RxDataSources

class ActiveViewController: RootViewController {
    
    @IBOutlet weak var acceptedTableView: UITableView!
    @IBOutlet weak var placeholderImageView: UIImageView!
    @IBOutlet weak var placeholderLabel: UILabel!
    
    let disposeBag = DisposeBag()
    
    var dataSource: RxTableViewSectionedReloadDataSourceWithReloadSignal<AnimatableSectionModel<String, CellModel>>!
    var viewModel: ActiveViewModel!
    
    var dialogIdFromPush: String?
    var refreshControl = UIRefreshControl()
    var isEditState = false
    private var longTap: UILongPressGestureRecognizer {
        UILongPressGestureRecognizer(target: self, action: #selector(startSelect))
    }
    
    // swiftlint:disable function_body_length
    override func viewDidLoad() {
        super.viewDidLoad()
        
        viewModel = ActiveViewModel()
        
        dataSource = RxTableViewSectionedReloadDataSourceWithReloadSignal<AnimatableSectionModel<String, CellModel>>(configureCell: { (_, table, _, item) -> UITableViewCell in
            switch item {
            case .Accepted(let dialog):
                return self.createCell(with: dialog, from: table)
            default:
                return UITableViewCell()
            }
        })
        
        dataSource.animationConfiguration = AnimationConfiguration(insertAnimation: .fade,
                                                                   reloadAnimation: .fade,
                                                                   deleteAnimation: .fade)
        
        acceptedTableView.rx.setDelegate(self)
            .disposed(by: disposeBag)
        
        acceptedTableView.rx.itemDeleted
            .subscribe {
                self.viewModel.removeItem(at: $0.element!)
            }
            .disposed(by: disposeBag)
        
        //        acceptedTableView.rx.itemInserted
        //            .subscribe {
        //                 guard let indexPath = $0.element else { return }
        //                 self.tableView(self.acceptedTableView, didSelectRowAt: indexPath)
        //            }
        //            .disposed(by: disposeBag)
        
        viewModel.errors
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.refreshControl.endRefreshing()
                strongSelf.showPlaceholder(true)
                strongSelf.preventLoading()
                strongSelf.showErrorAlert("connectingError".localizedFromJSON)
            })
            .subscribe()
            .disposed(by: disposeBag)
        
                viewModel.totalCountObserve
                .asObservable()
                .subscribe(onNext: { [weak self] (count) in
                    if count >= 0 {
                        DispatchQueue.main.async {
                            self?.showPlaceholder(true)
                            self?.preventLoading()
                        }
                    }
                })
                .disposed(by: disposeBag)
                
                viewModel.isNeedReload
                .asObservable()
                .observe(on: MainScheduler.asyncInstance)
                .subscribe(onNext: { [weak self] (isNeedReload) in
                    if isNeedReload {
                        self?.acceptedTableView.reloadData()
                    }
                }).disposed(by: disposeBag)
                
                _ = NotificationCenter.default.addObserver(forName: NSNotification.Name("statusChanged"), object: nil, queue: .main) { [weak self] _ in
                    guard let strongSelf = self else { return }
                    strongSelf.viewModel.loadData(delay: .milliseconds(0))
                }
        
        viewModel.eventObservable.subscribe(onNext: { [weak self] event in
            guard let strongSelf = self else { return }
            switch event {
            case .delete:
                strongSelf.multipleDialogDeletionAlert()
            case .select(let index, let totalCount):
                guard let index = index else {
                    return
                }
                strongSelf.acceptedTableView.reloadRows(at: [IndexPath(row: index, section: 0)], with: .none)
                (strongSelf.parent as? HomePageViewController)?.changeSelectedCount(totalCount)
            }
        }).disposed(by: disposeBag)
        
        viewModel.stateObservable.subscribe(onNext: { [weak self] state in
            guard let strongSelf = self else {
                return
            }
            strongSelf.longTap.isEnabled = state == .initial
            strongSelf.isEditState = state == .selecting
            switch state {
            case .initial:
                strongSelf.acceptedTableView.addSubview(strongSelf.refreshControl)
                (strongSelf.parent as? HomePageViewController)?.setActions(cancelSelecting: nil, endDialogs: nil)
                strongSelf.acceptedTableView.reloadData()
            case .selecting:
                strongSelf.refreshControl.removeFromSuperview()
                (strongSelf.parent as? HomePageViewController)?.setActions(
                    cancelSelecting: {
                        strongSelf.cancelSelecting()
                    },
                    endDialogs: {
                        strongSelf.viewModel.endSelect()
                    }
                )
            }
            (strongSelf.parent as? HomePageViewController)?.setSelectingState(strongSelf.isEditState)
        }).disposed(by: disposeBag)
        setupDialogs()
        setupInterface()
        
        acceptedTableView.addGestureRecognizer(longTap)
        
    }
    
    func multipleDialogDeletionAlert() {
        AlertViewController.showAlert(
            firstAction: (
                action: {
                },
                title: "no".localizedFromJSON,
                comleteAction: true,
                style: .normal
            ),
            secondAction: (
                action: {
                    self.viewModel.endDialogs()
                },
                title: "yes".localizedFromJSON,
                style: .destructive
            ),
            title: "multipleDeletionTitle".localizedFromJSON,
            text: ""
        )
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        logEvents(ScreenDialogsAccepted)
        refresh(sender: self)
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        viewModel.cancelSelecting()
    }
    
    func setupInterface() {
        refreshControl.tintColor = UIColor.white
        refreshControl.addTarget(self, action: #selector(refresh(sender:)), for: UIControl.Event.valueChanged)
        acceptedTableView.addSubview(refreshControl)
    }
    
    func showPlaceholder(_ show: Bool) {
        placeholderLabel.text = "dontHaveRequests".localizedFromJSON
        placeholderImageView.isHidden = !show
        placeholderLabel.isHidden = !show
    }
    
    @objc func refresh(sender: AnyObject) {
        viewModel.resetLimit()
        self.showPlaceholder(false)
        self.presentLoading()
        viewModel.loadData(delay: .milliseconds(500), isNeedReload: true)
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        print("----ACTIVE----DEINIT-----")
    }
    
    @objc
    private func cancelSelecting() {
        viewModel.cancelSelecting()
    }
    
    @objc
    private func startSelect(sender: UIGestureRecognizer) {
        if !isEditState {
            let location = sender.location(in: acceptedTableView)
            if let tapIndex = acceptedTableView.indexPathForRow(at: location),
               let cell = acceptedTableView.cellForRow(at: tapIndex) as? ActiveTableViewCell {
                viewModel.startSelecting(from: cell.dialog)
            }
        }
    }
}

extension ActiveViewController: ReturnDelegate {
    func reloadAfterReturn() {
        refresh(sender: self)
    }
}
