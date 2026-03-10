//
//  StoreHoursTableViewController.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 14.06.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

class StoreHoursTableViewController: RootTableViewController {
    
    @IBOutlet weak var navBarItem: UINavigationItem!
    
    @IBOutlet weak var weekdayLabel: UILabel!
    @IBOutlet weak var saturdayLabel: UILabel!
    @IBOutlet weak var sundayLabel: UILabel!
    
    @IBOutlet weak var weekdaysBackView: UIView!
    @IBOutlet weak var saturdayBackView: UIView!
    @IBOutlet weak var sundayBackView: UIView!
    
    let disposeBag = DisposeBag()
    
    var viewModel: StoreHoursViewModel!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupInterface()
        
        viewModel = StoreHoursViewModel()
        
        viewModel.workingHoursEvents
            .observe(on: MainScheduler.asyncInstance)
            .subscribe(onNext: { [weak self] (_) in
                guard let strongSelf = self else {
                    return
                }
                strongSelf.tableView.reloadData()
                strongSelf.preventLoading()
            }, onError: { [weak self] _ in
                guard let strongSelf = self else {
                    return
                }
                strongSelf.preventLoading()
            }).disposed(by: disposeBag)
        
        viewModel.errors
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] _ in
                guard let strongSelf = self else {
                    return
                }
                strongSelf.preventLoading()
                strongSelf.showErrorAlert("connectingError".localizedFromJSON)
            })
            .subscribe()
            .disposed(by: disposeBag)
    }
    
    func setupInterface() {
        navBarItem.title = "storeHours".localizedFromJSON
        
        weekdayLabel.text = "weekdays".localizedFromJSON
        saturdayLabel.text = "saturday".localizedFromJSON
        sundayLabel.text = "sunday".localizedFromJSON
    }
    
    override func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }
    
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return 3
    }
    
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = super.tableView(tableView, cellForRowAt: indexPath) as? HoursTableViewCell,
              let workingHours = UserStore.shared.user.value?.workingHours else {
            return .init()
        }
        switch indexPath.row {
        case 0:
            cell.configure(from: workingHours.weekdays?.from, to: workingHours.weekdays?.to)
        case 1:
            cell.configure(from: workingHours.saturday?.from, to: workingHours.saturday?.to)
        case 2:
            cell.configure(from: workingHours.sunday?.from, to: workingHours.sunday?.to)
        default:
            break
        }
        return cell
    }
    
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        var type: StoreHoursViewModel.WorkingHoursType!
        switch indexPath.row {
        case 0:
            type = .weekdays
        case 1:
            type = .saturday
        case 2:
            type = .sunday
        default:
            break
        }
        DatePickerSheetViewController.showActionSheet(
            confirmAction: ({ [weak self] (from, to) in
                guard let strongSelf = self else {
                    return
                }
                strongSelf.presentLoading()
                strongSelf.viewModel.updateWorkingHours(type: type, from: from, to: to)
            }, "save".localizedFromJSON),
            resetAction: ({ [weak self] in
                guard let strongSelf = self else {
                    return
                }
                strongSelf.presentLoading()
                strongSelf.viewModel.updateWorkingHours(type: type, from: nil, to: nil)
            }, "reset".localizedFromJSON),
            cancelAction: ({ }, "cancel".localizedFromJSON),
            title: "storeHours".localizedFromJSON,
            subtitle: "notBothHours".localizedFromJSON,
            onViewController: self)
        
        tableView.deselectRow(at: indexPath, animated: true)
    }
}
