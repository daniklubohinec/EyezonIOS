//
//  CouponsViewController.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 17/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa
import RxDataSources

class CouponsViewController: RootViewController {
    
    // MARK: Outlets
    @IBOutlet weak var couponsTableView: UITableView!
    @IBOutlet weak var couponsPlaceholder: UILabel!
    
    @IBOutlet weak var doneNotificationView: UIView!
    @IBOutlet weak var doneTitleLabel: UILabel!
    
    // MARK: Variables
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }
    let disposeBag = DisposeBag()
    var viewModel: CouponsViewModel!
    var dataSource: RxTableViewSectionedReloadDataSourceWithReloadSignal<AnimatableSectionModel<String, CouponsCellModel>>!
    
    // MARK: Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupInterface()
        
        couponsTableView.rx.setDelegate(self)
            .disposed(by: disposeBag)
        
        viewModel = CouponsViewModel()
        
        dataSource = RxTableViewSectionedReloadDataSourceWithReloadSignal<AnimatableSectionModel<String, CouponsCellModel>>(configureCell: { (_, table, _, item) -> UITableViewCell in
            return self.createCell(with: item.coupon, from: table)
        }, canEditRowAtIndexPath: { _, _ in
            return false
        })
        dataSource.animationConfiguration = AnimationConfiguration(insertAnimation: .bottom,
                                                                   reloadAnimation: .fade,
                                                                   deleteAnimation: .fade)
        
        viewModel.errors
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.couponsPlaceholder.isHidden = false
                strongSelf.preventLoading()
                strongSelf.showErrorAlert("connectingError".localizedFromJSON)
            })
            .subscribe()
            .disposed(by: disposeBag)
        
        viewModel.coupons
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] sectionModels in
                guard let strongSelf = self else { return }
                strongSelf.couponsPlaceholder.isHidden = false
                strongSelf.preventLoading()
                if sectionModels.isEmpty || (sectionModels.first != nil && sectionModels.first?.items.isEmpty ?? false) {
                    strongSelf.couponsTableView.isHidden = true
                } else {
                    strongSelf.couponsTableView.isHidden = false
                }
            })
            .bind(to: couponsTableView.rx.items(dataSource: dataSource))
            .disposed(by: disposeBag)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        logEvents(ScreenWallet)
        self.couponsPlaceholder.isHidden = true
        self.presentLoading()
        viewModel.loadData(delay: .microseconds(0))
    }
    
    func setupInterface() {
        couponsPlaceholder.text = "couponsPlaceholder".localizedFromJSON
        doneTitleLabel.text = "couponUsed".localizedFromJSON
        showDoneNotification(false)
    }
    
    func showDoneNotification(_ show: Bool) {
        UIView.animate(withDuration: 0.25) {
            self.doneNotificationView.alpha = show ? 1 : 0
        }
    }
    
    // MARK: Methods
    private func createCell(with coupon: CouponItem, from table: UITableView) -> UITableViewCell {
        guard let cell = table.dequeueReusableCell(withIdentifier: R.reuseIdentifier.purseId.identifier) as? CouponTableViewCell else {
            return UITableViewCell.init()
        }
        cell.configure(couponItem: coupon)
        return cell
    }
    
    deinit {
        print("----COUPONS----DEINIT-----")
    }
}

extension CouponsViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard let cell = couponsTableView.dataSource?.tableView(couponsTableView, cellForRowAt: indexPath) as? CouponTableViewCell else {
            return
        }
        logEvents(ActionCouponWalletClick)
        if cell.couponItem.status == .ready {
            guard let coupon = cell.couponItem.coupon else {
                return
            }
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
                        logEvents(ActionCouponWalletUse)
                        self.viewModel.requestCoupon(couponItemId: cell.couponItem._id)
                        self.showDoneNotification(true)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                            self.showDoneNotification(false)
                        }
                    },
                    title: "yes".localizedFromJSON,
                    style: .destructive
                ),
                title: "useCoupon".localizedFromJSON + "«\(coupon.name)»?",
                text: coupon.description
            )
        } else if cell.couponItem.status == .pending {
            logEvents(ActionPendingCouponWalletClick)
        }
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
