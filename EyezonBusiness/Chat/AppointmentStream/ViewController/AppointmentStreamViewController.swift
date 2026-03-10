//
//  AppointmentStreamViewController.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 16.04.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

class AppointmentStreamViewController: UIViewController, UICollectionViewDelegate, UICollectionViewDataSource {
    
    @IBOutlet weak var navBarItem: UINavigationItem!
    
    @IBOutlet weak var nearestDateCollectionView: UICollectionView!
    @IBOutlet weak var datePickerView: UIDatePicker!
    
    @IBOutlet weak var workerHintLabel: UILabel!
    @IBOutlet weak var clientHintLabel: UILabel!
    
    @IBOutlet weak var workerPickerBackView: UIView!
    @IBOutlet weak var clientPickerBackView: UIView!
    
    @IBOutlet weak var workerTimePickerView: UIDatePicker!
    @IBOutlet weak var clientTimePickerView: UIDatePicker!
    
    @IBOutlet weak var differenceHintLabel: UILabel!
    
    @IBOutlet weak var scheduleButton: UIButton!
    
    @IBOutlet weak var cancelButton: UIBarButtonItem!
    
    @IBAction func cancelButtonAction(_ sender: Any) {
        dismiss(animated: true)
    }
    
    @IBAction func datePickerChanged(_ sender: Any) {
        logEvents(ActionDateCalendarClick)
        switch datePickerView.date.noon {
        case Date().noon:
            nearestDateCollectionView.selectItem(at: IndexPath(row: 0, section: 0), animated: true, scrollPosition: .top)
        case Date.tomorrow:
            nearestDateCollectionView.selectItem(at: IndexPath(row: 1, section: 0), animated: true, scrollPosition: .top)
        case Date.afterTomorrow:
            nearestDateCollectionView.selectItem(at: IndexPath(row: 2, section: 0), animated: true, scrollPosition: .top)
        default:
            nearestDateCollectionView.deselectAllItems(animated: true)
        }
    }
    
    private var disposeBag = DisposeBag()
    
    private let calendar = Calendar.current
    
    private let interval: TimeInterval = 600
    private let options = ["appointmentTodayDate".localizedFromJSON, "appointmentTomorrowDate".localizedFromJSON, "appointmentAfterTomorrowDate".localizedFromJSON]
    
    var viewModel: AppointmentStreamViewModel!
    var parentController: UIViewController?
    private var currentCalendarDate: BehaviorRelay<Date> = .init(value: Date())
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupInterface()
        
        nearestDateCollectionView.delegate = self
        nearestDateCollectionView.dataSource = self
        
        NotificationCenter.default.addObserver(self, selector: #selector(self.keyboardWillShow(notification:)), name: UIApplication.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(self.keyboardWillHide(notification:)), name: UIApplication.keyboardWillHideNotification, object: nil)
        
        if let timeZone = TimeZone(identifier: viewModel.dialog.clientTimeZone ?? "") {
            clientTimePickerView.calendar.timeZone = timeZone
            clientPickerBackView.isHidden = timeZone.abbreviation() == TimeZone.current.abbreviation()
            // clientHintLabel.isHidden = timeZone.abbreviation() == TimeZone.current.abbreviation()
            differenceHintLabel.isHidden = timeZone.abbreviation() == TimeZone.current.abbreviation()
            
            workerHintLabel.text = timeZone.abbreviation() == TimeZone.current.abbreviation() ?
            "appointmentSameHint".localizedFromJSON : "appointmentWorkerHint".localizedFromJSON
        }
        
        viewModel.eventsRelay
            .asObservable()
            .observe(on: MainScheduler.asyncInstance)
            .subscribe(onNext: { [weak self] event in
                switch event {
                case .scheduleSuccess:
                    guard let strongSelf = self else { return }
                    strongSelf.dismiss(animated: true) {
                        if let chatVC = strongSelf.parentController as? ChatViewController {
                            chatVC.viewModel.loadData()
                        }
                    }
                default:
                    break
                }
            }).disposed(by: disposeBag)
    }
    
    func setupInterface() {
        navBarItem.title = "appointmentStreamTitle".localizedFromJSON
        
        cancelButton.title = "cancel".localizedFromJSON
        
        let barFont = [NSAttributedString.Key.font: R.font.montserratSemiBold(size: 17.0)!]
        
        self.navigationController?.navigationBar.titleTextAttributes = barFont
        cancelButton.setTitleTextAttributes(barFont, for: .normal)
        
        workerHintLabel.text = "appointmentWorkerHint".localizedFromJSON
        clientHintLabel.text = "appointmentClientHint".localizedFromJSON
        differenceHintLabel.text = "appointmentDifferenceHint".localizedFromJSON
        
        scheduleButton.setTitle("appointmentScheduleButton".localizedFromJSON, for: .normal)
        
        datePickerView.minimumDate = Date()
        
        let workerDate = workerTimePickerView.date.ceil(precision: interval)
        workerTimePickerView.setDate(workerDate, animated: true)
        let clientDate = clientTimePickerView.date.ceil(precision: interval)
        clientTimePickerView.setDate(clientDate, animated: true)
        
        scheduleButton.rx.tap
            .observe(on: MainScheduler.asyncInstance)
            .subscribe(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                logEvents(ActionAppointment)
                if AppointmentStore.shared.currentAppointmentsDates.contains(strongSelf.workerTimePickerView.date) {
                    strongSelf.appointmentAlreadySeated()
                    return
                } else if strongSelf.datePickerView.date <= Date() {
                    if strongSelf.workerTimePickerView.date < Date() || strongSelf.clientTimePickerView.date < Date() {
                        strongSelf.workerTimePickerView.setDate(Date().ceil(precision: strongSelf.interval), animated: true)
                        strongSelf.clientTimePickerView.setDate(Date().ceil(precision: strongSelf.interval), animated: true)
                        strongSelf.showErrorAlert("appointmentIncorrectErrorSubtitle".localizedFromJSON)
                        return
                    }
                }
                let dateString = strongSelf.workerTimePickerView.date.toString()
                strongSelf.viewModel.scheduledStream(at: dateString)
            }).disposed(by: disposeBag)
        
        workerTimePickerView.rx
            .date
            .observe(on: MainScheduler.asyncInstance)
            .throttle(.milliseconds(3), scheduler: MainScheduler.asyncInstance)
            .map { [weak self] date -> Date in
                guard let strongSelf = self else { return date }
                return date.round(precision: strongSelf.interval)
            }
            .subscribe(
                onNext: { [weak self] date in
                    guard let strongSelf = self else { return }
                    strongSelf.clientTimePickerView.setDate(date.ceil(precision: strongSelf.interval), animated: true)
                }
            )
            .disposed(by: disposeBag)
        
        currentCalendarDate
            .asObservable()
            .throttle(.milliseconds(3), scheduler: MainScheduler.asyncInstance)
            .subscribe(onNext: { [weak self] date in
                guard let strongSelf = self else { return }
                strongSelf.workerTimePickerView.setDate(date.ceil(precision: strongSelf.interval), animated: true)
            }).disposed(by: disposeBag)
        
        datePickerView.rx
            .date
            .throttle(.milliseconds(3), scheduler: MainScheduler.asyncInstance)
            .subscribe(onNext: { [weak self] date in
                guard let strongSelf = self else { return }
                strongSelf.currentCalendarDate.accept(date)
            })
            .disposed(by: disposeBag)
        
        clientTimePickerView.rx
            .date
            .observe(on: MainScheduler.asyncInstance)
            .throttle(.milliseconds(3), scheduler: MainScheduler.asyncInstance)
            .map { [weak self] date -> Date in
                guard let strongSelf = self else { return date }
                return date.round(precision: strongSelf.interval)
            }
            .subscribe(
                onNext: { [weak self] date in
                    guard let strongSelf = self else { return }
                    strongSelf.workerTimePickerView.setDate(date.ceil(precision: strongSelf.interval), animated: true)
                }
            )
            .disposed(by: disposeBag)
    }
    
    func appointmentAlreadySeated() {
        AlertViewController.showAlert(
            firstAction: (
                action: {
                },
                title: "back".localizedFromJSON,
                comleteAction: true,
                style: .destructive
            ),
            secondAction: (
                action: nil,
                title: "",
                style: .normal
            ),
            title: "appointmentAlreadySeatedTitle".localizedFromJSON,
            text: "appointmentAlreadySeatedSubtitle".localizedFromJSON
        )
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: true)
    }
    
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(true)
        NotificationCenter.default.removeObserver(UIResponder.keyboardWillHideNotification)
        NotificationCenter.default.removeObserver(UIResponder.keyboardWillShowNotification)
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return options.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = nearestDateCollectionView.dequeueReusableCell(withReuseIdentifier: R.reuseIdentifier.nearestDateID.identifier, for: indexPath) as? NearestDateCollectionViewCell
        else { return UICollectionViewCell.init() }
        collectionView.selectItem(at: IndexPath(row: 0, section: 0), animated: true, scrollPosition: .left)
        cell.textLabel.text = options[indexPath.item]
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        logEvents(ActionDateChipsClick)
        logEvents(ActionDateCalendarClick)
        switch indexPath.item {
        case 0:
            datePickerView.setDate(Date().noon, animated: true)
        case 1:
            datePickerView.setDate(Date.tomorrow, animated: true)
        case 2:
            datePickerView.setDate(Date.afterTomorrow, animated: true)
        case 3:
            datePickerView.setDate(Date.dayAfterTomorrow, animated: true)
        default:
            break
        }
        currentCalendarDate.accept(datePickerView.date)
    }
    
    @objc func keyboardWillShow(notification: NSNotification) {
        guard let keyboardSize = (notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue else {
            return }
        self.view.frame.origin.y = 0 - keyboardSize.height
        disableSchedule(true)
    }
    
    @objc func keyboardWillHide(notification: NSNotification) {
        let workerDate = workerTimePickerView.date.round(precision: interval)
        workerTimePickerView.setDate(workerDate, animated: true)
        let clientDate = clientTimePickerView.date.round(precision: interval)
        clientTimePickerView.setDate(clientDate, animated: true)
        self.view.frame.origin.y = 0
        disableSchedule(false)
    }
    
    func disableSchedule(_ disable: Bool) {
        scheduleButton.isUserInteractionEnabled = !disable
        scheduleButton.isEnabled = !disable
        scheduleButton.backgroundColor = disable ? R.color.c787880o24() : R.color.cFF2D55()
    }
}
