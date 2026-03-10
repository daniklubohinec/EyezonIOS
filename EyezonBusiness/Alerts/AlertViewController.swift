//
//  AlertViewController.swift
//  Eyezon
//
//  Created by Danik's MacBook on 24/05/2018.
//  Copyright © 2018 Report Team. All rights reserved.
//

import UIKit
import RxSwift

class AlertViewController: UIViewController {
    
    @IBOutlet weak var backView: UIView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var subtitleLabel: UILabel!
    @IBOutlet var background: UIView!
    
    @IBOutlet weak var firstButton: UIButton!
    @IBOutlet weak var secondButton: UIButton!
    @IBOutlet weak var thirdButton: UIButton!
    
    @IBOutlet weak var buttonStackView: UIStackView!
    
    enum ButtonStyle {
        case normal
        case destructive
    }
    
    // public
    public var firstCustomAction: (action: () -> Void, title: String, comleteAction: Bool, style: AlertViewController.ButtonStyle) = ({}, "".localizedFromJSON, true, .normal)
    public var secondCustomAction: (action: (() -> Void)?, title: String, style: AlertViewController.ButtonStyle) = (nil, "".localizedFromJSON, .normal)
    public var thirdCustomAction: (action: (() -> Void)?, title: String, style: AlertViewController.ButtonStyle) = (nil, "".localizedFromJSON, .normal)
    public var customTitle: String = ""
    public var customText: String = ""
    
    // private
    private let disposeBag = DisposeBag()
    
    private var firstAction: () -> Void = {}
    private var secondAction: (() -> Void)? {
        didSet {
            secondButton.isHidden = secondAction == nil
        }
    }
    private var thirdAction: (() -> Void)? {
        didSet {
            thirdButton.isHidden = thirdAction == nil
        }
    }
    
    private var isVertical: Bool = false
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        if firstCustomAction.title.count > 10 || secondCustomAction.title.count > 10 || thirdCustomAction.title.count > 10 || thirdCustomAction.action != nil || isVertical == true {
            buttonStackView.axis = .vertical
        } else {
            buttonStackView.axis = .horizontal
        }
        
        // set actions
        secondAction = secondCustomAction.action
        firstAction = firstCustomAction.action
        thirdAction = thirdCustomAction.action
        
        // set colors
        firstButton.setTitleColor(firstCustomAction.style == .normal ? .white : R.color.cFF2D55(), for: .normal)
        secondButton.setTitleColor(secondCustomAction.style == .normal ? .white : R.color.cFF2D55(), for: .normal)
        thirdButton.setTitleColor(thirdCustomAction.style == .normal ? .white : R.color.cFF2D55(), for: .normal)
        
        let destructiveFont = UIFont(name: R.font.montserratSemiBold.fontName, size: 17)
        let normalFont = UIFont(name: R.font.montserratRegular.fontName, size: 17)
        
        // set font
        self.firstButton.titleLabel?.font = self.firstCustomAction.style == .normal ? normalFont : destructiveFont
        self.secondButton.titleLabel?.font = self.secondCustomAction.style == .normal ? normalFont : destructiveFont
        self.thirdButton.titleLabel?.font = self.thirdCustomAction.style == .normal ? normalFont : destructiveFont
        
        // set tittles
        secondButton.setTitle(secondCustomAction.title, for: .normal)
        firstButton.setTitle(firstCustomAction.title, for: .normal)
        thirdButton.setTitle(thirdCustomAction.title, for: .normal)
        
        // title for alert
        titleLabel.text = customTitle
        subtitleLabel.text = customText
        
        // handle close action
        firstButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                if strongSelf.firstCustomAction.comleteAction {
                    strongSelf.hide(action: strongSelf.firstAction)
                } else {
                    strongSelf.action(action: strongSelf.firstAction)
                }
            })
            .disposed(by: disposeBag)
        
        // handle second action
        secondButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.hide(true, action: strongSelf.secondAction)
            })
            .disposed(by: disposeBag)
        
        // handle third action
        thirdButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.hide(true, action: strongSelf.thirdAction)
            })
            .disposed(by: disposeBag)
        
        // setting up alert of Privacy Policy update state
        setupPrivacyPolicyUpdate()
    }
    
    static func showAlert(firstAction: (action: () -> Void, title: String, comleteAction: Bool, style: AlertViewController.ButtonStyle),
                          secondAction: (action: (() -> Void)?, title: String, style: AlertViewController.ButtonStyle) = (nil, "".localizedFromJSON, .normal),
                          thirdAction: (action: (() -> Void)?, title: String, style: AlertViewController.ButtonStyle) = (nil, "".localizedFromJSON, .normal),
                          title: String,
                          text: String,
                          isVertical: Bool = false,
                          onViewController: UIViewController? = UIApplication.shared.windows.first(where: { $0.isKeyWindow })?.rootViewController) {
        
        guard let dialog = R.storyboard.alerts.alertViewController() else { return }
        
        dialog.modalPresentationStyle = .overFullScreen
        dialog.thirdCustomAction = thirdAction
        dialog.secondCustomAction = secondAction
        dialog.firstCustomAction = firstAction
        dialog.customTitle = title
        dialog.customText = text
        dialog.isVertical = isVertical
        
        dialog.modalTransitionStyle = .crossDissolve
        
        if let delegate = UIApplication.shared.delegate as? AppDelegate,
           let _ = delegate.window?.topViewController() as? AlertViewController { } else {
               onViewController?.topViewController().present(dialog, animated: true)
           }
    }
    
    private func hide(_ success: Bool = false, action: (() -> Void)?) {
        modalTransitionStyle = .crossDissolve
        self.dismiss(animated: true, completion: {
            guard let action = action else { return }
            action()
        })
    }
    
    private func action(_ success: Bool = false, action: (() -> Void)?) {
        guard let action = action else { return }
        action()
    }
    
    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        // Dispose of any resources that can be recreated.
    }
}
