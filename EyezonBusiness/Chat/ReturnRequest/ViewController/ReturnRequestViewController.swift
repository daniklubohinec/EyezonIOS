//
//  ReturnRequestViewController.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 17.02.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

protocol ReturnDelegate: AnyObject {
    func reloadAfterReturn()
}

var isRequestReturned = false

class ReturnRequestViewController: UIViewController, UITextViewDelegate {
    
    @IBOutlet weak var backView: UIView!
    
    @IBOutlet weak var navBar: UINavigationItem!
    @IBOutlet weak var cancelButton: UIBarButtonItem!
    
    @IBOutlet weak var inputTextView: UITextView!
    @IBOutlet weak var clearButton: UIButton!
    
    @IBOutlet weak var hintLabel: UILabel!
    
    @IBOutlet weak var doneButton: UIButton!
    
    @IBOutlet weak var inputTextViewHeightConstraint: NSLayoutConstraint!
    
    let disposeBag = DisposeBag()
    
    var dialog: Dialog!
    var viewModel: ReturnRequestViewModel!
    weak var delegate: ReturnDelegate?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        inputTextView.rx.setDelegate(self)
            .disposed(by: disposeBag)
        
        setupInterface()
    }
    
    func setupInterface() {
        
        showDoneButton(false)
        
        navBar.title = "passReqeustVCTitle".localizedFromJSON
        hintLabel.text = "passRequestHintText".localizedFromJSON
        
        cancelButton.title = "cancel".localizedFromJSON
        doneButton.setTitle("pass".localizedFromJSON, for: .normal)
        
        let barFont = [NSAttributedString.Key.font: R.font.montserratSemiBold(size: 17.0)!]
        
        self.navigationController?.navigationBar.titleTextAttributes = barFont
        cancelButton.setTitleTextAttributes(barFont, for: .normal)
        
        inputTextViewHeightConstraint.constant = view.frame.height / 3
        
        inputTextView.text = nil
        inputTextView.textColor = .white
        inputTextView.tintColor = .systemPink
        inputTextView.tintColor = R.color.cFF2D55()
        clearButton.isHidden = true
        inputTextView.becomeFirstResponder()
        
        clearButton.rx.tap
            .asObservable()
            .bind { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.inputTextView.text = nil
                strongSelf.clearButton.isHidden = true
            }
            .disposed(by: disposeBag)
        
        doneButton.rx.tap
            .asObservable()
            .bind { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.returnRequest()
            }
            .disposed(by: disposeBag)
        
        cancelButton.rx.tap
            .asObservable()
            .bind { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.view.endEditing(true)
                strongSelf.dismiss(animated: true)
            }
            .disposed(by: disposeBag)
        
        hideKeyboardWhenTappedAround(backView)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: true)
    }
    
    func showDoneButton(_ show: Bool) {
        doneButton.isHidden = !show
    }
    
    private func returnRequest() {
        logEvents(ActionReturnDialog)
        guard let text = inputTextView.text else { return }
        viewModel?.returnRequest(with: text) { [weak self] in
            guard let strongSelf = self else { return }
            isRequestReturned = true
            strongSelf.dismiss(animated: true) {
                UIApplication.shared.windows.first?.topViewController()?.dismiss(animated: true) {
                    strongSelf.delegate?.reloadAfterReturn()
                }
            }
        }
    }
    
    // Block text view with only spaces or new lines
    func validate(textView: UITextView) -> Bool {
        guard let text = textView.text,
              !text.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).isEmpty else {
            return false
        }
        return true
    }
    
    func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        let newText = (textView.text as NSString).replacingCharacters(in: range, with: text)
        let numberOfChars = newText.count
        clearButton.isHidden = numberOfChars > 0 ? false : true
        if validate(textView: inputTextView) {
            showDoneButton(numberOfChars > 0 ? true : false)
            if text == "\n" {
                view.endEditing(true)
            }
        }
        inputTextView.isScrollEnabled = numberOfChars > 200 ? true : false
        return true
    }
}
