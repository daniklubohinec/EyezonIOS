//
//  AddSkuViewController.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 06.09.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import UIKit
import RxSwift

final class AddSkuViewController: UIViewController {
    
    @IBOutlet private var skuTextField: UITextField! {
        didSet {
            skuTextField.attributedPlaceholder = NSAttributedString(
                string: "enterSkuNumberHint".localizedFromJSON,
                attributes: [.foregroundColor: R.color.cEBEBF5o60()!]
            )
            skuTextField.delegate = self
        }
    }
    
    @IBOutlet private var suggestBuyButton: UIButton! {
        didSet {
            suggestBuyButton.setTitle("suggestToBuyTitle".localizedFromJSON, for: .normal)
            suggestBuyButton.isEnabled = false
        }
    }
    
    private lazy var cancelNavBarButton: UIBarButtonItem = {
        let button = UIButton()
        button.setTitle("cancel".localizedFromJSON, for: .normal)
        button.setTitleColor(R.color.cFF2D55(), for: .normal)
        button.titleLabel?.font = R.font.montserratSemiBold(size: 17.0)
        button.addTarget(self, action: #selector(cancelPressed), for: .touchUpInside)
        return UIBarButtonItem(customView: button)
    }()
    
    private var viewModel: AddSkuViewModel!
    private var disposeBag = DisposeBag()
    
    var sessionId = 0
    var streamId = 0
    var buttonId = 0
    var linkId = 0
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.viewModel = AddSkuViewModel(sessionId: sessionId, streamId: streamId, buttonId: buttonId, linkId: linkId)
        
        setupInterface()
        bindEvents()
    }
    
    private func setupInterface() {
        navigationItem.setLeftBarButton(cancelNavBarButton, animated: true)
        navigationItem.title = "enterSKUTitle".localizedFromJSON
        
        hideKeyboardWhenTappedAround(self.view)
    }
    
    private func bindEvents() {
        viewModel.eventObservable
            .subscribe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] event in
                guard let strongSelf = self else { return }
                switch event {
                case .skuEntered(let value):
                    strongSelf.suggestBuyButton.isEnabled = !value.isEmpty
                    strongSelf.suggestBuyButton.backgroundColor = value.isEmpty ? R.color.c787880o24() : R.color.cFF2D55()
                case .itemNotFound:
                    AlertViewController.showAlert(
                        firstAction: (
                            action: {},
                            title: "tryAgain".localizedFromJSON,
                            comleteAction: true,
                            style: .destructive
                        ),
                        title: "itemNotFound".localizedFromJSON,
                        text: "itemNotFoundSubtitle".localizedFromJSON
                    )
                case .success:
                    strongSelf.dismiss(animated: true)
                }
            })
            .subscribe()
            .disposed(by: disposeBag)
    }
    
    @objc
    private func cancelPressed() {
        dismiss(animated: true)
    }
    
    @IBAction
    private func suggestBuy() {
        viewModel.suggestBuy()
    }
}

extension AddSkuViewController: UITextFieldDelegate {
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        let newString = (textField.text! as NSString).replacingCharacters(in: range, with: string)
        viewModel.setSkuNumber(newString)
        return true
    }
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        return textField.resignFirstResponder()
    }
    
    func textFieldShouldClear(_ textField: UITextField) -> Bool {
        return true
    }
}
