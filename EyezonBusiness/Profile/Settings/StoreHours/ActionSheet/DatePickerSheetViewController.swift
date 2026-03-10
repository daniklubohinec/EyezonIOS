//
//  DatePickerSheetViewController.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 15.06.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit
import RxSwift

typealias EmptyActionWithTitle = (action: () -> Void, title: String)
typealias DateAction = (_ from: String, _ to: String) -> Void
typealias EmptyAction = () -> Void
typealias DateActionWithTitle = (action: DateAction, title: String)

class DatePickerSheetViewController: RootViewController {
    
    @IBOutlet weak var background: UIView!
    
    @IBOutlet weak var interfaceBackView: UIView!
    
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var subtitleLabel: UILabel!
    @IBOutlet weak var toLabel: UILabel!
    
    @IBOutlet weak var saveButton: UIButton!
    @IBOutlet weak var resetButton: UIButton!
    @IBOutlet weak var cancelButton: UIButton!
    
    @IBOutlet weak var startDatePicker: UIDatePicker!
    @IBOutlet weak var finishDatePicker: UIDatePicker!
    
    // public
    public var confirmAction: (action: DateAction, title: String) = ({ _, _ in }, "save".localizedFromJSON)
    public var resetAction: EmptyActionWithTitle = ({ }, "reset".localizedFromJSON)
    public var cancelAction: EmptyActionWithTitle = ({ }, "cancel".localizedFromJSON)
    public var titleText: String = ""
    public var subtitleText: String = ""
    
    // private
    private let disposeBag = DisposeBag()
    
    private var confirmActionPrivate: DateAction = { _, _ in }
    private var resetActionPrivate: EmptyAction = {}
    private var cancelActionPrivate: EmptyAction = {}
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        toLabel.text = "to".localizedFromJSON
        
        background.backgroundColor = UIColor.black.withAlphaComponent(0.0)
        
        // set actions
        confirmActionPrivate = confirmAction.action
        resetActionPrivate = resetAction.action
        cancelActionPrivate = cancelAction.action
        
        // set button title
        saveButton.setTitle(confirmAction.title, for: .normal)
        resetButton.setTitle(resetAction.title, for: .normal)
        cancelButton.setTitle(cancelAction.title, for: .normal)
        
        // title for alert
        titleLabel.text = titleText
        subtitleLabel.text = subtitleText
        
        roundDate(5, startDatePicker)
        roundDate(5, finishDatePicker)
        
        // handle first action
        saveButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                if strongSelf.finishDatePicker.date < strongSelf.startDatePicker.date {
                    strongSelf.showErrorAlert("incorrectTime".localizedFromJSON)
                    return
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    strongSelf.hide(confirmAction: strongSelf.confirmActionPrivate)
                }
            })
            .disposed(by: disposeBag)
        
        // handle second action
        resetButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.hide(action: strongSelf.resetActionPrivate)
            })
            .disposed(by: disposeBag)
        
        // handle cancel action
        cancelButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.hide(true, action: strongSelf.cancelActionPrivate)
            })
            .disposed(by: disposeBag)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UIView.animate(withDuration: 0.25) {
            self.background.backgroundColor = UIColor.black.withAlphaComponent(0.5)
        }
    }
    
    @IBAction
    private func timeChanged(_ sender: UIDatePicker) {
        if sender === startDatePicker && finishDatePicker.date < startDatePicker.date {
            if finishDatePicker.date < Date() {
                startDatePicker.date = finishDatePicker.date
                
            } else {
                roundDate(5, startDatePicker)
            }
        }
    }
    
    static func showActionSheet(confirmAction: DateActionWithTitle, resetAction: EmptyActionWithTitle, cancelAction: EmptyActionWithTitle,
                                title: String, subtitle: String, onViewController: UIViewController? = UIApplication.shared.windows.first?.rootViewController) {
        
        guard let dialog = R.storyboard.profile.datePickerSheetViewController() else {
            return
        }
        
        dialog.modalPresentationStyle = .overFullScreen
        dialog.confirmAction = confirmAction
        dialog.resetAction = resetAction
        dialog.cancelAction = cancelAction
        dialog.titleText = title
        dialog.subtitleText = subtitle
        
        onViewController?.topViewController().present(dialog, animated: true)
    }
    
    private func hide(_ success: Bool = false, action: EmptyAction? = nil, confirmAction: DateAction? = nil) {
        modalTransitionStyle = .crossDissolve
        self.dismiss(animated: true, completion: {
            if let confirmHandler = confirmAction {
                let startTime = self.startDatePicker.date.timeHourMinutes()
                let endTime = self.finishDatePicker.date.timeHourMinutes()
                confirmHandler(startTime, endTime)
            } else if let action = action {
                action()
            }
        })
    }
    
    @IBAction
    private func close(_ sender: Any) {
        hide(action: nil)
    }
}
