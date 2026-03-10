//
//  HistoryViewController.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 17/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa
import RxDataSources

class HistoryViewController: RootViewController {
    
    // MARK: Outlets
    @IBOutlet weak var historyTableView: UITableView!
    @IBOutlet weak var historyPlaceholder: UILabel!
    
    // MARK: Variables
    let disposeBag = DisposeBag()
    var viewModel: HistoryViewModel!
    var dataSource: RxTableViewSectionedReloadDataSourceWithReloadSignal<AnimatableSectionModel<String, HistoryCellModel>>!
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }
    
    // MARK: Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupInterface()
        
        viewModel = HistoryViewModel()
        
        dataSource = RxTableViewSectionedReloadDataSourceWithReloadSignal<AnimatableSectionModel<String, HistoryCellModel>>(configureCell: { (_, table, _, item) -> UITableViewCell in
            switch item {
            case .incomingTransaction(let transaction):
                return self.createCell(with: transaction, from: table)
            case .outcomingTransaction(let transaction):
                return self.createCell(with: transaction, from: table)
            }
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
                strongSelf.historyPlaceholder.isHidden = false
                strongSelf.preventLoading()
                strongSelf.showErrorAlert("connectingError".localizedFromJSON)
            })
            .subscribe()
            .disposed(by: disposeBag)
        
        viewModel.transactions
            .subscribe { [weak self] (event) in
                if !(event.element?.isEmpty ?? false) || event.isStopEvent || event.isCompleted {
                    DispatchQueue.main.async {
                        self?.historyPlaceholder.isHidden = false
                        self?.preventLoading()
                    }
                }
            }
            .disposed(by: disposeBag)
        
        viewModel.transactions
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] sectionModels in
                guard let strongSelf = self else { return }
                if sectionModels.isEmpty || (sectionModels.first != nil && sectionModels.first?.items.isEmpty ?? false) {
                    strongSelf.historyTableView.isHidden = true
                } else {
                    strongSelf.historyTableView.isHidden = false
                }
            })
            .bind(to: historyTableView.rx.items(dataSource: dataSource))
            .disposed(by: disposeBag)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        logEvents(ScreenTransactionsHistory)
        self.presentLoading()
        viewModel.loadData()
    }
    
    func setupInterface() {
        historyPlaceholder.text = "historyPlaceholder".localizedFromJSON
    }
    
    // MARK: Methods
    private func createCell(with transaction: Transaction, from table: UITableView) -> UITableViewCell {
        guard let cell = table.dequeueReusableCell(withIdentifier: R.reuseIdentifier.historyId.identifier) as? HistoryTableViewCell else {
            return UITableViewCell.init()
        }
        cell.configure(transaction: transaction)
        return cell
    }
}
