//
//  StoreViewController.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 17/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa
import RxDataSources

class StoreViewController: RootViewController {
    
    // MARK: Outlets
    @IBOutlet weak var storeTableView: UITableView!
    @IBOutlet weak var storePlaceholder: UILabel!
    
    @IBOutlet weak var doneNotificationView: UIView!
    @IBOutlet weak var doneTitleLabel: UILabel!
    
    // MARK: Variables
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }
    
    let disposeBag = DisposeBag()
    
    var viewModel: StoreViewModel!
    var dataSource: RxTableViewSectionedReloadDataSourceWithReloadSignal<AnimatableSectionModel<String, StoreCellModel>>!
    
    // MARK: Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupInterface()
        
        viewModel = StoreViewModel()
        
        storeTableView.rx.setDelegate(self)
            .disposed(by: disposeBag)
        
        dataSource = RxTableViewSectionedReloadDataSourceWithReloadSignal<AnimatableSectionModel<String, StoreCellModel>>(configureCell: { (_, table, _, storeCellModel) -> UITableViewCell in
            return self.createCell(with: storeCellModel.item, from: table)
        }, canEditRowAtIndexPath: { _, _ in
            return false
        })
        
        dataSource.animationConfiguration = AnimationConfiguration(insertAnimation: .bottom,
                                                                   reloadAnimation: .fade,
                                                                   deleteAnimation: .fade)
        viewModel.errors
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] error in
                guard let strongSelf = self else { return }
                strongSelf.storePlaceholder.isHidden = false
                strongSelf.preventLoading()
                switch error {
                case let .Error(code: code, type: _, message: message):
                    if code == "500", message == "Not enough money" {
                        strongSelf.showErrorAlert("notEnoughMoney".localizedFromJSON)
                    } else {
                        strongSelf.showErrorAlert("connectingError".localizedFromJSON)
                    }
                default:
                    strongSelf.showErrorAlert("connectingError".localizedFromJSON)
                }
            })
            .subscribe()
            .disposed(by: disposeBag)
        
        viewModel.items
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] sectionModels in
                guard let strongSelf = self else { return }
                strongSelf.storePlaceholder.isHidden = false
                strongSelf.preventLoading()
                if sectionModels.isEmpty || (sectionModels.first != nil && sectionModels.first?.items.isEmpty ?? false) {
                    strongSelf.storeTableView.isHidden = true
                } else {
                    strongSelf.storeTableView.isHidden = false
                }
            })
            .bind(to: storeTableView.rx.items(dataSource: dataSource))
            .disposed(by: disposeBag)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        logEvents(ScreenMarket)
        self.storePlaceholder.isHidden = true
        self.presentLoading()
        viewModel.loadData(delay: .milliseconds(0))
    }
    
    func setupInterface() {
        storePlaceholder.text = "storePlaceholder".localizedFromJSON
        doneTitleLabel.text = "couponPurchased".localizedFromJSON
        showDoneNotification(false)
    }
    
    func showDoneNotification(_ show: Bool) {
        UIView.animate(withDuration: 0.25) {
            self.doneNotificationView.alpha = show ? 1 : 0
        }
    }
    
    // MARK: Methods
    private func createCell(with marketItem: MarketItem, from table: UITableView) -> UITableViewCell {
        guard let cell = table.dequeueReusableCell(withIdentifier: R.reuseIdentifier.storeId.identifier) as? StoreTableViewCell else {
            return UITableViewCell.init()
        }
        cell.configure(marketItem: marketItem)
        return cell
    }
    
    deinit {
        print("----STORE----DEINIT-----")
    }
}

extension StoreViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard let cell = storeTableView.dataSource?.tableView(storeTableView, cellForRowAt: indexPath) as? StoreTableViewCell else {
            return
        }
        logEvents(ActionCouponMarketClick)
        guard let item = cell.marketItem else {
            return
        }
        
        AlertViewController.showAlert(
            firstAction: (
                action: {  },
                title: "no".localizedFromJSON,
                comleteAction: true,
                style: .normal
            ),
            secondAction: (
                action: {
                    logEvents(ActionCouponMarketBuy)
                    self.viewModel.buy(marketItemId: item._id)
                    self.showDoneNotification(true)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                        self.showDoneNotification(false)
                    }
                },
                title: "yes".localizedFromJSON,
                style: .destructive
            ),
            title: "buyCoupon".localizedFromJSON + " «\(item.name)»?",
            text: item.description
        )
        tableView.deselectRow(at: indexPath, animated: true)
    }
    
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        return UIView()
    }
    
    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        return 11
    }
    
    func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        return UIView()
    }
    
    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        return 11
    }
}
