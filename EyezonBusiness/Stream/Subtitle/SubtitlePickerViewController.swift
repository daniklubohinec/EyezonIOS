//
//  SubtitlePickerViewController.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 07.04.2022.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import UIKit
import RxSwift

typealias PickerAction = (_ value: String) -> Void
typealias PickerActionWithTitle = (action: PickerAction, title: String)

class SubtitlePickerViewController: RootViewController {
    
    @IBOutlet weak var background: UIView!
    @IBOutlet weak var interfaceBackView: UIView!
    
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var subtitleLabel: UILabel!
    
    @IBOutlet weak var pickerView: UIPickerView!
    
    @IBOutlet weak var confirmButton: UIButton!
    @IBOutlet weak var cancelButton: UIButton!
    
    // public
    public var confirmAction: (action: PickerAction, title: String) = ({ _ in }, "confirm".localizedFromJSON)
    public var cancelAction: EmptyActionWithTitle = ({ }, "cancel".localizedFromJSON)
    public var titleText: String = ""
    public var subtitleText: String = ""
    
    // private
    private let disposeBag = DisposeBag()
    
    private var confirmActionPrivate: PickerAction = { _ in }
    private var resetActionPrivate: EmptyAction = {}
    private var cancelActionPrivate: EmptyAction = {}
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        pickerView.delegate = self
        pickerView.dataSource = self
        
        // set actions
        confirmActionPrivate = confirmAction.action
        cancelActionPrivate = cancelAction.action
        
        // set button title
        confirmButton.setTitle(confirmAction.title, for: .normal)
        cancelButton.setTitle(cancelAction.title, for: .normal)
        
        // title for alert
        titleLabel.text = titleText
        subtitleLabel.text = subtitleText
        
        // handle first action
        confirmButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    strongSelf.hide(confirmAction: strongSelf.confirmActionPrivate)
                }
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
    
    static func showActionSheet(confirmAction: PickerActionWithTitle, cancelAction: EmptyActionWithTitle,
                                title: String, subtitle: String, onViewController: UIViewController? = UIApplication.shared.windows.first?.rootViewController) {
        
        guard let dialog = R.storyboard.stream.subtitlePickerViewController() else {
            return
        }
        
        dialog.modalPresentationStyle = .overFullScreen
        dialog.confirmAction = confirmAction
        dialog.cancelAction = cancelAction
        dialog.titleText = title
        dialog.subtitleText = subtitle
        
        onViewController?.topViewController().present(dialog, animated: true)
    }
    
    private func hide(_ success: Bool = false, action: EmptyAction? = nil, confirmAction: PickerAction? = nil) {
        modalTransitionStyle = .crossDissolve
        self.dismiss(animated: true, completion: {
            if let confirmHandler = confirmAction {
                let selectedRow = self.pickerView.selectedRow(inComponent: 0)
                let obj = RecognitionService.recognitionLanguageCodes[selectedRow]
                confirmHandler(obj.code)
                // let startTime = self.startDatePicker.date.timeHourMinutes()
                // let endTime = self.finishDatePicker.date.timeHourMinutes()
                // confirmHandler(startTime, endTime)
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

extension SubtitlePickerViewController: UIPickerViewDelegate, UIPickerViewDataSource {
    func numberOfComponents(in pickerView: UIPickerView) -> Int {
        return 1
    }
    
    func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
        return RecognitionService.recognitionLanguageCodes.count
    }
    
    func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? {
        return RecognitionService.recognitionLanguageCodes[row].name
    }
}
