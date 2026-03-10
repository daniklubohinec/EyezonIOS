//
//  TemplateRepliesInputViewController.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 18.07.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

protocol TemplateRepliesInputViewControllerDelegate: AnyObject {
    func didEndEditing(reply: TemplateReply)
}

class TemplateRepliesInputViewController: UIViewController, UITextViewDelegate {
    
    @IBOutlet weak var backView: UIView!
    @IBOutlet weak var inputTextView: UITextView!
    
    @IBOutlet weak var clearButton: UIButton!
    
    @IBOutlet weak var doneNavButton: UIBarButtonItem!
    @IBOutlet weak var navBarItem: UINavigationItem!
    
    @IBOutlet weak var footerLabel: UILabel!
    
    @IBOutlet weak var inputTextViewHeightConstraint: NSLayoutConstraint!
    
    let disposeBag = DisposeBag()
    var editingReply: TemplateReply!
    weak var delegate: TemplateRepliesInputViewControllerDelegate?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        inputTextView.rx.setDelegate(self)
            .disposed(by: disposeBag)
        
        setupInterface()
        bindButtons()
    }
    
    func showDoneButton(_ show: Bool) {
        doneNavButton.isEnabled = show
        doneNavButton.tintColor = show ? R.color.cFF2D55() : .clear
    }
    
    func setupInterface() {
        navBarItem.title = "templateReplies".localizedFromJSON
        footerLabel.text = "templateRepliesInputTip".localizedFromJSON
        
        let barFont = [NSAttributedString.Key.font: R.font.montserratSemiBold(size: 17.0)!]
        doneNavButton.setTitleTextAttributes(barFont, for: .normal)
        
        inputTextViewHeightConstraint.constant = view.frame.height / 3
        
        inputTextView.text = "enterText".localizedFromJSON
        inputTextView.textColor = R.color.c9F9F9F()
        inputTextView.tintColor = .systemPink
        inputTextView.tintColor = R.color.cFF2D55()
        clearButton.isHidden = true
        showDoneButton(false)
        inputTextView.becomeFirstResponder()
        
        guard let reply = editingReply else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.inputTextView.text = reply.value
            self.inputTextView.textColor = .white
            self.clearButton.isHidden = false
            self.showDoneButton(true)
        }
    }
    
    func bindButtons() {
        clearButton.rx.tap
            .asObservable()
            .bind { [weak self] _ in
                guard let strongSelf = self else { return }
                
                strongSelf.inputTextView.text = nil
                
                if !strongSelf.inputTextView.isFirstResponder {
                    strongSelf.inputTextView.textColor = R.color.c9F9F9F()
                    strongSelf.inputTextView.text = "enterText".localizedFromJSON
                }
                
                strongSelf.clearButton.isHidden = true
                strongSelf.showDoneButton(false)
            }
            .disposed(by: disposeBag)
        
        doneNavButton.rx.tap
            .asObservable()
            .bind { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.endEditing(text: strongSelf.inputTextView.text)
                strongSelf.dismiss(animated: true)
            }
            .disposed(by: disposeBag)
    }
    
    private func endEditing(text: String) {
        if editingReply != nil {
            editingReply.value = text
            delegate?.didEndEditing(reply: editingReply)
        } else {
            let reply = TemplateReply(order: 0, value: text)
            delegate?.didEndEditing(reply: reply)
        }
    }
    
    func textViewDidBeginEditing(_ textView: UITextView) {
        if textView.text == "enterText".localizedFromJSON {
            textView.text = nil
            textView.textColor = UIColor.white
        } else {
            if textView.text.isEmpty {
                self.clearButton.isHidden = true
            } else {
                self.clearButton.isHidden = false
            }
        }
    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        if textView.text.isEmpty {
            textView.text = "enterText".localizedFromJSON
            textView.textColor = R.color.c9F9F9F()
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
        } else {
            showDoneButton(false)
        }
        inputTextView.isScrollEnabled = numberOfChars > 200 ? true : false
        return true
    }
}
