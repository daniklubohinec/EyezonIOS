//
//  ItemPickerViewController.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 15.10.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit
import RxSwift

typealias Title = String
typealias Subtitle = String
typealias SaveAction = (_ from: String) -> Void
typealias SaveActionWithTitle = (action: SaveAction, title: String)
typealias CancelAction = () -> Void
typealias CancelActionWithTitle = (action: () -> Void, title: String)

enum PickerType {
    case country
    case version
}

class ItemPickerViewController: RootViewController {
    
    @IBOutlet weak var background: UIView!
    @IBOutlet weak var interfaceBackView: UIView!
    
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var subtitleLabel: UILabel!
    
    @IBOutlet weak var saveButton: UIButton!
    @IBOutlet weak var cancelButton: UIButton!
    
    @IBOutlet weak var serverPickerView: UIPickerView! {
        didSet {
            serverPickerView.dataSource = self
            serverPickerView.delegate = self
        }
    }
    
    // public
    public var titleText: Title?
    public var subtitleText: Subtitle?
    public var confirmAction: (action: SaveAction, title: String) = ({ _ in }, "save".localizedFromJSON)
    public var cancelAction: CancelActionWithTitle = ({ }, "cancel".localizedFromJSON)
    public var items: [ActionSheetItem] = []
    public var pickerType: PickerType = .country
    
    // private
    private let disposeBag = DisposeBag()
    
    private var confirmActionPrivate: SaveAction = { _ in }
    private var cancelActionPrivate: CancelAction = {}
    private var selectedItem: ActionSheetItem?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        background.backgroundColor = UIColor.black.withAlphaComponent(0.0)
        
        switch pickerType {
        case .country:
            if let alreadySelected = HostConfigurer.selectedCountryRelay.value,
               CustomLocalize.shared.countries.contains(where: { $0.country == alreadySelected.country }),
               let index = CustomLocalize.shared.countries.firstIndex(where: {$0.country == alreadySelected.country }) {
                serverPickerView.selectRow(Int(index), inComponent: 0, animated: true)
                selectedItem = alreadySelected
            }
        case .version:
            if let selected = WidgetVersionManager.shared.getWidgetVersion() {
                serverPickerView.selectRow(selected.index, inComponent: 0, animated: true)
                selectedItem = WidgetActionSheetItem(from: selected)
            } else {
                selectedItem = WidgetActionSheetItem(from: .new)
            }
        }
        
        // set titles
        titleLabel.text = titleText
        subtitleLabel.text = subtitleText
        
        // set actions
        confirmActionPrivate = confirmAction.action
        cancelActionPrivate = cancelAction.action
        
        // set button title
        saveButton.setTitle(confirmAction.title, for: .normal)
        cancelButton.setTitle(cancelAction.title, for: .normal)
        
        // handle first action
        saveButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                UIView.animate(withDuration: 0.25) {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        strongSelf.hide(confirmAction: strongSelf.confirmActionPrivate)
                    }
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
    
    static func showActionSheet(
        title: Title,
        subtitle: Subtitle,
        pickerType: PickerType,
        items: [ActionSheetItem],
        confirmAction: SaveActionWithTitle,
        cancelAction: CancelActionWithTitle,
        onViewController: UIViewController? = UIApplication.shared.windows.first?.rootViewController
    ) {
        
        guard let dialog = R.storyboard.logIn.itemPickerViewController() else { return }
        
        dialog.modalPresentationStyle = .overFullScreen
        dialog.titleText = title
        dialog.subtitleText = subtitle
        dialog.items = items
        dialog.pickerType = pickerType
        dialog.confirmAction = confirmAction
        dialog.cancelAction = cancelAction
        
        onViewController?.topViewController().present(dialog, animated: true)
    }
    
    private func hide(_ success: Bool = false, action: CancelAction? = nil, confirmAction: SaveAction? = nil) {
        modalTransitionStyle = .crossDissolve
        self.dismiss(animated: true, completion: { [weak self] in
            guard let strongSelf = self else {
                return
            }
            switch strongSelf.pickerType {
            case .country:
                if confirmAction != nil {
                    guard let country = strongSelf.selectedItem as? Country else {
                        HostConfigurer.manualSetted = true
                        HostConfigurer.setChoosenCountry(onlyServerCode: "ru")
                        return
                    }
                    HostConfigurer.manualSetted = true
                    HostConfigurer.setChoosenCountry(country)
                }
            case .version:
                guard let widgetItem = strongSelf.selectedItem as? WidgetActionSheetItem else {
                    return
                }
                WidgetVersionManager.shared.setWidgetVersion(widgetItem.version)
            }
        })
    }
    
    @IBAction
    private func close(_ sender: Any) {
        hide(action: nil)
    }
}

extension ItemPickerViewController: UIPickerViewDelegate, UIPickerViewDataSource {
    func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
        return items.count
    }
    
    func numberOfComponents(in pickerView: UIPickerView) -> Int {
        return 1
    }
    
    func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? {
        return items[row].title
    }
    
    func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
        selectedItem = items[row]
    }
}
