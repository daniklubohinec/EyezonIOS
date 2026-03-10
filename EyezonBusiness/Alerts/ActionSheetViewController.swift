//
//  ActionSheetViewController.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 30/09/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import RxSwift

class ActionSheetViewController: UIViewController {
    
    @IBOutlet weak var background: UIView!
    
    @IBOutlet weak var interfaceBackView: UIView!
    @IBOutlet weak var activeView: UIView!
    
    @IBOutlet weak var fourthButton: UIButton!
    @IBOutlet weak var fourthButtonBackView: UIView!
    
    @IBOutlet weak var thirdButton: UIButton!
    @IBOutlet weak var thirdButtonBackView: UIView!
    
    @IBOutlet weak var secondButton: UIButton!
    @IBOutlet weak var secondButtonBackView: UIView!
    
    @IBOutlet weak var firstButton: UIButton!
    
    @IBOutlet weak var cancelButton: UIButton!
    
    enum ButtonStyle {
        case normal
        case destructive
    }
    
    // public
    public var firstAction: (action: () -> Void, title: String, style: ActionSheetViewController.ButtonStyle) = ({}, "".localizedFromJSON, .normal)
    public var secondAction: (action: (() -> Void)?, title: String, style: ActionSheetViewController.ButtonStyle) = (nil, "".localizedFromJSON, .normal)
    public var thirdAction: (action: (() -> Void)?, title: String, style: ActionSheetViewController.ButtonStyle) = (nil, "".localizedFromJSON, .normal)
    public var fourthAction: (action: (() -> Void)?, title: String, style: ActionSheetViewController.ButtonStyle) = (nil, "".localizedFromJSON, .normal)
    public var cancelAction: (action: () -> Void, title: String) = ({}, "cancel".localizedFromJSON)
    
    // private
    private let disposeBag = DisposeBag()
    
    private var firstActionPrivate: () -> Void = {}
    private var secondActionPrivate: (() -> Void)? {
        didSet {
            secondButtonBackView.isHidden = secondActionPrivate == nil
        }
    }
    private var thirdActionPrivate: (() -> Void)? {
        didSet {
            thirdButtonBackView.isHidden = thirdActionPrivate == nil
        }
    }
    private var fourthActionPrivate: (() -> Void)? {
        didSet {
            fourthButtonBackView.isHidden = fourthActionPrivate == nil
        }
    }
    private var cancelActionPrivate: () -> Void = {}
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        background.backgroundColor = UIColor.black.withAlphaComponent(0.0)
        
        // set actions
        firstActionPrivate = firstAction.action
        secondActionPrivate = secondAction.action
        thirdActionPrivate = thirdAction.action
        fourthActionPrivate = fourthAction.action
        cancelActionPrivate = cancelAction.action
        
        // set colors
        firstButton.setTitleColor(firstAction.style == .normal ? .white : R.color.cFF2D55(), for: .normal)
        secondButton.setTitleColor(secondAction.style == .normal ? .white : R.color.cFF2D55(), for: .normal)
        thirdButton.setTitleColor(thirdAction.style == .normal ? .white : R.color.cFF2D55(), for: .normal)
        fourthButton.setTitleColor(fourthAction.style == .normal ? .white : R.color.cFF2D55(), for: .normal)
        
        // set tittles
        firstButton.setTitle(firstAction.title, for: .normal)
        secondButton.setTitle(secondAction.title, for: .normal)
        thirdButton.setTitle(thirdAction.title, for: .normal)
        fourthButton.setTitle(fourthAction.title, for: .normal)
        
        cancelButton.setTitle(cancelAction.title, for: .normal)
        
        // handle first action
        firstButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    strongSelf.hide(action: strongSelf.firstActionPrivate)
                }
            })
            .disposed(by: disposeBag)
        
        // handle second action
        secondButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    strongSelf.hide(action: strongSelf.secondActionPrivate)
                }
            })
            .disposed(by: disposeBag)
        
        // handle third action
        thirdButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    strongSelf.hide(action: strongSelf.thirdActionPrivate)
                }
            })
            .disposed(by: disposeBag)
        
        // handle fourth action
        fourthButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    strongSelf.hide(action: strongSelf.fourthActionPrivate)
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
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
    }
    
    static func showActionSheet(
        firstAction: (action: () -> Void, title: String, style: ActionSheetViewController.ButtonStyle),
        secondAction: (action: (() -> Void)?, title: String, style: ActionSheetViewController.ButtonStyle) = (nil, "".localizedFromJSON, .normal),
        thirdAction: (action: (() -> Void)?, title: String, style: ActionSheetViewController.ButtonStyle) = (nil, "".localizedFromJSON, .normal),
        fourthAction: (action: (() -> Void)?, title: String, style: ActionSheetViewController.ButtonStyle) = (nil, "".localizedFromJSON, .normal),
        cancelAction: (action: () -> Void, title: String),
        onViewController: UIViewController? = UIApplication.shared.windows.first(where: { $0.isKeyWindow })?.rootViewController) {
            
            guard let dialog = R.storyboard.alerts.actionSheetViewController() else { return }
            
            dialog.modalPresentationStyle = .overFullScreen
            dialog.firstAction = firstAction
            dialog.secondAction = secondAction
            dialog.thirdAction = thirdAction
            dialog.fourthAction = fourthAction
            dialog.cancelAction = cancelAction
            
            if let delegate = UIApplication.shared.delegate as? AppDelegate,
               let _ = delegate.window?.topViewController() as? ActionSheetViewController { } else {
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
    
    @IBAction
    private func close(_ sender: Any) {
        hide(action: nil)
    }
}
