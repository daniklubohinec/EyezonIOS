//
//  ChatContentExntension.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 05.08.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa
import AVKit
import MobileCoreServices
import Lightbox

extension ChatViewController: UIImagePickerControllerDelegate {
    func setupInterface() {
        // To remove all delivered notifications
        let center = UNUserNotificationCenter.current()
        center.removeAllDeliveredNotifications()
        
        guard let _dialog = dialog else { return }
        
        if WidgetVersionManager.shared.isNewWidget {
            putInCartButton.isHidden = !_dialog.putInCartEnabled
            putInCartButtonWidthConstraint.constant = _dialog.putInCartEnabled ? 28 : 0
            putInCartButtonLeadingConstraint.constant = _dialog.putInCartEnabled ? 10 : 0
        } else {
            putInCartButton.isHidden = !_dialog.canPutInCart
            putInCartButtonWidthConstraint.constant = _dialog.canPutInCart ? 28 : 0
            putInCartButtonLeadingConstraint.constant = _dialog.canPutInCart ? 10 : 0
        }
        
        hintLabel.text = "myRequests".localizedFromJSON
        
        inputTextViewHeightConstraint.constant = view.frame.height / 3
        
        inputTextView.text = "message".localizedFromJSON
        streamButtonLabel.text = "goLive".localizedFromJSON
        onlyStreamButtonLabel.text = "goLive".localizedFromJSON
        productPageButton.setTitle("productDetails".localizedFromJSON, for: .normal)
        cancelLabel.text = "swipeToCancel".localizedFromJSON
        
        showBottomSheetShadowOverlay(false)
        
        bottomSheetTitleLabel.text = "putInCartFromChatTitle".localizedFromJSON
        bottomSheetSubtitleLabel.text = "putInCartFromChatSubtitle".localizedFromJSON
        
        bottomSheetPutInCartButton.setTitle("".localizedFromJSON, for: .normal)
        
        viewModel.needShowButtons
            .asObservable()
            .compactMap({ $0 })
            .do(onNext: { [weak self] needShowButtons in
                guard let strongSelf = self else {
                    return
                }
                if WidgetVersionManager.shared.isNewWidget {
                    DispatchQueue.main.async {
                        strongSelf.inputBackViewBottomConstraint.constant = needShowButtons ? -34 : -85
                        
                        strongSelf.onlyStreamButtonBackView.isHidden = needShowButtons
                        strongSelf.streamButtonBackView.isHidden = !needShowButtons
                        
                        strongSelf.inputTextView.isHidden = !needShowButtons
                        strongSelf.sendButton.isHidden = !needShowButtons
                        strongSelf.voiceButton.isHidden = !needShowButtons
                        strongSelf.attachContentButton.isHidden = !needShowButtons
                        strongSelf.templateRepliesButton.isHidden = !needShowButtons
                        
                        if needShowButtons {
                            strongSelf.putInCartButton.isHidden = !_dialog.putInCartEnabled
                            strongSelf.putInCartButtonWidthConstraint.constant = _dialog.putInCartEnabled ? 28 : 0
                            strongSelf.putInCartButtonLeadingConstraint.constant = _dialog.putInCartEnabled ? 10 : 0
                        } else {
                            strongSelf.putInCartButton.isHidden = true // !_dialog.putInCartEnabled
                            strongSelf.putInCartButtonWidthConstraint.constant = 0 // _dialog.putInCartEnabled ? 28 : 0
                            strongSelf.putInCartButtonLeadingConstraint.constant = 0 // _dialog.putInCartEnabled ? 10 : 0
                        }
                    }
                }
            })
            .subscribe().disposed(by: disposeBag)
    }
    
    func showPutInCartButton(_ show: Bool) {
        putInCartButton.isHidden = !show
        putInCartButtonWidthConstraint.constant = show ? 28 : 0
        putInCartButtonLeadingConstraint.constant = show ? 10 : 0
    }
    
    func bindHeaderButtons() {
        productPageButton.rx.tap
            .asDriver()
            .drive(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                guard let _dialog = strongSelf.dialog else { return }
                strongSelf.openLink(_dialog.productUrl)
                logEvents(ScreenProductPage)
            })
            .disposed(by: disposeBag)
        
        putInCartButton.rx.tap
            .asDriver()
            .drive(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.openActionSheetView()
            })
            .disposed(by: disposeBag)
        
        moreButton.rx.tap
            .asDriver()
            .drive(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                logEvents(ScreenDialogMenu)
                strongSelf.showAdditionalInform()
            })
            .disposed(by: disposeBag)
        
        closeButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                guard let dialog = strongSelf.dialog else { return }
                strongSelf.dismissChatVC()
                strongSelf.viewModel.emit(socketEvent: ReadAllMessagesEvent(dialogId: dialog._id))
                do {
                    try AVAudioSession.sharedInstance().setActive(false)
                } catch _ { }
            })
            .disposed(by: disposeBag)
        
        userGroupButton.rx.tap
            .asDriver()
            .drive(onNext: { _ in
            })
            .disposed(by: disposeBag)
        
        cartStatusCloseButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                UIView.animate(withDuration: 0.25) {
                    strongSelf.cartStatusView.alpha = 0
                }
            })
            .disposed(by: disposeBag)
        
        bottomSheetShadowOverlay.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    strongSelf.closeActionSheetView(duration: 0.25)
                }
            })
            .disposed(by: disposeBag)
        
        bottomSheetPutInCartButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                if WidgetVersionManager.shared.isNewWidget {
                    strongSelf.showPutInCartInform()
                    strongSelf.addOtherSkuTapped = false
                }
            })
            .disposed(by: disposeBag)
        
        bottomSheetSKUButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                if WidgetVersionManager.shared.isNewWidget {
                    strongSelf.openAddSku()
                    strongSelf.addOtherSkuTapped = true
                }
            })
            .disposed(by: disposeBag)
    }
    
    func showTemplateReplies(_ show: Bool) {
        templateRepliesButton.isHidden = !show
        templateRepliesButtonWidthConstraint.constant = show ? 42 : 0
        templateRepliesButtonLeadingConstraint.constant = show ? 8 : 0
    }
    
    // MARK: Bottom Sheet
    func putInCartButtonState(_ state: PutInCartState) {
        switch state {
        case .ready:
            if WidgetVersionManager.shared.isNewWidget {
                self.bottomSheetSKUButton.setTitle("addSkuButton".localizedFromJSON, for: .normal)
                self.bottomSheetSKUView.backgroundColor = R.color.c787880o24()
                self.bottomSheetSKUView.isUserInteractionEnabled = true
                
                self.bottomSheetPutInCartButton.setTitle("thisItem".localizedFromJSON, for: .normal)
                self.bottomSheetPutInCartView.backgroundColor = R.color.cFF2D55()
                self.bottomSheetPutInCartView.isUserInteractionEnabled = true
            }
        case .sent:
            if WidgetVersionManager.shared.isNewWidget {
                if addOtherSkuTapped {
                    self.bottomSheetSKUButton.setTitle("waitAnswer".localizedFromJSON, for: .normal)
                    self.bottomSheetSKUView.backgroundColor = R.color.c787880o24()
                    self.bottomSheetSKUView.isUserInteractionEnabled = false
                } else {
                    self.bottomSheetPutInCartButton.setTitle("thisItem".localizedFromJSON, for: .normal)
                    self.bottomSheetPutInCartView.backgroundColor = R.color.c787880o24()
                    self.bottomSheetPutInCartView.isUserInteractionEnabled = false
                }
            }
        case .accepted:
            if WidgetVersionManager.shared.isNewWidget {
                showStatus(state: state)
            }
        case .declined:
            if WidgetVersionManager.shared.isNewWidget {
                showStatus(state: state)
            }
        }
    }
    
    func showStatus(state: PutInCartState) {
        if state == .accepted {
            cartStatusText.text = "addToBasketAccepted".localizedFromJSON
            cartStatusImage.image = R.image.accepted()
        } else if state == .declined {
            cartStatusText.text = "addToBasketDeclined".localizedFromJSON
            cartStatusImage.image = R.image.declined()
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            UIView.animate(withDuration: 0.25) {
                self.cartStatusView.alpha = 1
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 5.0) {
            UIView.animate(withDuration: 0.25) {
                self.cartStatusView.alpha = 0
            }
        }
    }
    
    func showBottomSheetShadowOverlay(_ show: Bool) {
        bottomSheetShadowOverlay.alpha = show ? 1 : 0
        bottomSheetView.alpha = show ? 1 : 0
        bottomSheetView.isUserInteractionEnabled = show ? true : false
    }
    
    func showPutInCartInform() {
        AlertViewController.showAlert(
            firstAction: (
                action: { },
                title: "cancel".localizedFromJSON,
                comleteAction: true,
                style: .normal
            ),
            secondAction: (
                action: { [self] in
                    viewModel.emitPutInCart()
                    putInCartButton.isEnabled = WidgetVersionManager.shared.isNewWidget ? true : false
                },
                title: "addToBasketAction".localizedFromJSON,
                style: .destructive
            ),
            title: "addToBasketTitle".localizedFromJSON,
            text: ""
        )
    }
    
    func openAddSku() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            guard let vc = R.storyboard.addSku().instantiateViewController(identifier: R.storyboard.addSku.addSkuViewController.identifier) as? AddSkuViewController,
                  let id = self.dialog?.id,
                  let buttonId = self.dialog?.buttonId,
                  let linkId = self.dialog?.linkId else {
                return
            }
            vc.sessionId = id
            vc.buttonId = buttonId
            vc.linkId = linkId
            let nc = UINavigationController(rootViewController: vc)
            self.present(nc, animated: true)
        }
    }
    
    func showUserGroupButton(_ show: Bool) {
        if WidgetVersionManager.shared.isNewWidget {
            userGroupLabel.text = "\(dialog?.guests.count ?? 0)"
        } else {
            userGroupLabel.text = "\((dialog?.guests.count ?? 0) + 1)"
        }
        
        userGroupButton.isHidden = !show
        userGroupLabel.isHidden = !show
        
        userGroupButtonWidthConstraint.constant = show ? 40 : 0
        userGroupButtonTrailingConstraint.constant = show ? 8 : 0
        
        hintLabelTopConstraint.constant = show ? 8 : 16
        userGroupLabelHeightConstraint.constant = show ? 15 : 0
    }
    
    func showAdditionalInform() {
        guard let _dialog = self.dialog else { return }
        
        var appointmentActionImpl: EmptyAction?
        var returnRequestActionImpl: EmptyAction?
        var requestPersonalDataActionImpl: EmptyAction?
        
        if (!(_dialog.requestReturned == true) || !_dialog.workersHistory.contains(where: { $0.workerId == UserStore.shared.user.value?._id })) && _dialog.workersHistory.count < 1 && (_dialog.appointmentStatus != .accepted && _dialog.appointmentStatus != .suggested) {
            returnRequestActionImpl = { [weak self] in
                guard let strongSelf = self else { return }
                logEvents(ScreenReturnDialog)
                guard let controller = ReturnRequestAssembly.controller(with: _dialog, delegate: nil) else { return }
                strongSelf.show(controller, sender: strongSelf)
            }
        }
        
        if dialog?.appointmentStatus != .accepted && dialog?.appointmentStatus != .suggested && dialog?.canAppoint == true {
            appointmentActionImpl = { [weak self] in
                guard let strongSelf = self else { return }
                logEvents(ScreenAppointment)
                guard let controller = AppointmentStreamAssembly.controller(with: _dialog, parent: strongSelf) else { return }
                strongSelf.show(controller, sender: strongSelf)
            }
        }
        if WidgetVersionManager.shared.isNewWidget {
            returnRequestActionImpl = nil
        }
        
        var personalDataAllowed = false
        if let dialog, let form = dialog.personalDataForm {
            guard let needShowButton = viewModel.needShowButtons.value else { return }
            personalDataAllowed = !form.isEmpty && viewModel.personalDataRequestAvailable && !streamButtonBackView.isHidden && needShowButton
        }
        
        if personalDataAllowed && WidgetVersionManager.shared.isNewWidget {
            requestPersonalDataActionImpl = { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.showPersonalDataRequestAlert()
            }
        }
        
        ActionSheetViewController.showActionSheet(
            firstAction: (
                action: { [weak self] in
                    guard let strongSelf = self else { return }
                    if WidgetVersionManager.shared.isNewWidget {
                        logEvents(ActionDialogDelete)
                        strongSelf.viewModel.removeDialog(_dialog._id)
                        strongSelf.dismissChatVC()
                    } else {
                        strongSelf.showEndSessionAlert()
                    }
                },
                title: "endSession".localizedFromJSON,
                style: .destructive
            ),
            secondAction: (
                action: appointmentActionImpl,
                title: "appointmentStreamAlertButton".localizedFromJSON,
                style: .normal
            ),
            thirdAction: (
                action: returnRequestActionImpl,
                title: "passRequestAlertButton".localizedFromJSON,
                style: .normal
            ),
            fourthAction: (
                action: requestPersonalDataActionImpl,
                title: "personalDataRequestButtonTitle".localizedFromJSON,
                style: .normal
            ),
            cancelAction: (
                action: { },
                title: "cancel".localizedFromJSON
            )
        )
    }
    
    func showPersonalDataRequestAlert() {
        AlertViewController.showAlert(
            firstAction: (
                action: {
                    
                },
                title: "cancel".localizedFromJSON,
                comleteAction: true,
                style: .normal
            ),
            secondAction: (
                action: { [weak self] in
                    self?.viewModel.requestPersonalData()
                },
                title: "send".localizedFromJSON,
                style: .destructive
            ),
            title: "personalDataRequestAlertTitle".localizedFromJSON,
            text: ""
        )
    }
    
    func showEndSessionAlert() {
        guard let _dialog = self.dialog else { return }
        AlertViewController.showAlert(
            firstAction: (
                action: {
                    logEvents(ActionDialogDelete)
                    self.viewModel.removeDialog(_dialog._id)
                    self.dismissChatVC()
                },
                title: "endDialogActionButton".localizedFromJSON,
                comleteAction: true,
                style: .normal
            ),
            secondAction: (
                action: {
                    logEvents(ActionDialogMarkAsSpam)
                    self.viewModel.removeDialogLikeSpam(_dialog._id)
                    self.dismissChatVC()
                },
                title: "spamDialogActionButton".localizedFromJSON,
                style: .normal
            ),
            thirdAction: (
                action: {
                },
                title: "cancel".localizedFromJSON,
                style: .destructive
            ),
            title: "endDialogTitle".localizedFromJSON,
            text: "endDialogSubtitle".localizedFromJSON
        )
    }
    
    func dismissChatVC() {
        self.dismiss(animated: true)
    }
    
    func bindInputButton() {
        sendButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                logEvents(ActionSendText)
                strongSelf.viewModel.sendTextMessage(messageText: strongSelf.inputTextView.text, completion: nil)
                if strongSelf.isEdited == false {
                    strongSelf.inputTextView.text = "message".localizedFromJSON
                    strongSelf.sendButton.alpha = 0
                    strongSelf.inputTextView.textColor = R.color.cEBEBF5o60()
                    strongSelf.inputTextView.tintColor = R.color.cFF2D55()
                } else {
                    strongSelf.inputTextView.text = ""
                }
            })
            .disposed(by: disposeBag)
        
        attachContentButton.rx.controlEvent(.touchUpInside)
            .asDriver()
            .drive(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.pickContent()
            })
            .disposed(by: disposeBag)
        
        templateRepliesButton.rx.controlEvent(.touchUpInside)
            .asDriver()
            .drive(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                guard let answerTemplates = UserStore.shared.user.value?.answerTemplates else { return }
                if answerTemplates.isEmpty {
                    AlertViewController.showAlert(
                        firstAction: (
                            action: {
                            },
                            title: "close".localizedFromJSON,
                            comleteAction: true,
                            style: .destructive
                        ),
                        title: "emptyTemplatesTitle".localizedFromJSON,
                        text: "emptyTemplatesSubtitle".localizedFromJSON
                    )
                } else {
                    logEvents(ScreenUseAnswerTemplates)
                    guard let chatRepliesVC = ChatRepliesAssembly.controller(delegate: self) else { return }
                    strongSelf.present(chatRepliesVC, animated: true, completion: nil)
                }
            })
            .disposed(by: disposeBag)
    }
    
    func bindVoiceButton() {
        voiceButton.rx.controlEvent(.touchDown)
            .throttle(.milliseconds(500), latest: true, scheduler: MainScheduler.instance)
            .asDriver(onErrorJustReturn: ())
            .drive(onNext: { [weak self] _ in
                self?.requestMicrophonePermissionIfNeeded({ userGranted in
                    if userGranted {
                        guard let strongSelf = self else { return }
                        strongSelf.voiceRecordAnimation(show: true)
                        strongSelf.viewModel.recordVoice()
                        Timer.scheduledTimer(timeInterval: 0.1, target: self as Any, selector: #selector(strongSelf.updateElapsedTimeLabel(_:)), userInfo: nil, repeats: true)
                        strongSelf.stopwatch.start()
                    }
                })
            })
            .disposed(by: disposeBag)
        
        voiceButton.rx.controlEvent(.touchUpInside)
            .throttle(.milliseconds(500), latest: true, scheduler: MainScheduler.instance)
            .asDriver(onErrorJustReturn: ())
            .drive(onNext: { [weak self] _ in
                self?.requestMicrophonePermissionIfNeeded({ userGranted in
                    if userGranted {
                        guard let strongSelf = self else { return }
                        strongSelf.presentLoading()
                        strongSelf.voiceRecordAnimation(show: false)
                        strongSelf.viewModel.stopRecordAndSendMessage {
                            logEvents(ActionSendVoice)
                            strongSelf.preventLoading()
                        }
                        strongSelf.stopwatch.stop()
                    }
                })
            })
            .disposed(by: disposeBag)
        
        voiceButton.rx.controlEvent(.touchDragExit)
            .throttle(.milliseconds(500), latest: false, scheduler: MainScheduler.instance)
            .asDriver(onErrorJustReturn: ())
            .drive(onNext: { [weak self] in
                self?.requestMicrophonePermissionIfNeeded({ userGranted in
                    if userGranted {
                        guard let strongSelf = self else { return }
                        strongSelf.voiceRecordAnimation(show: false)
                        strongSelf.viewModel.dismissRecord()
                        strongSelf.stopwatch.stop()
                    }
                })
            })
            .disposed(by: disposeBag)
    }
    
    func bindStreamButton(_ button: UIButton, _ image: UIImageView, _ label: UILabel) {
        button.rx.tap
            .subscribe(onNext: { [weak self] in
                self?.requestCameraPermissionIfNeeded({ userGranted in
                    if userGranted {
                        self?.requestMicrophonePermissionIfNeeded({ userGranted in
                            if userGranted {
                                DispatchQueue.main.async {
                                    guard let strongSelf = self else { return }
                                    strongSelf.isStreamStarted = true
                                    let streamVC = R.storyboard.stream.streamViewController()
                                    streamVC?.dialog = strongSelf.dialog
                                    streamVC?.chatViewController = strongSelf
                                    streamVC?.modalPresentationStyle = .fullScreen
                                    strongSelf.present(streamVC, animated: true, completion: nil)
                                }
                            }
                        })
                    }
                })
            })
            .disposed(by: disposeBag)
        
        button.rx.controlEvent(.touchDown)
            .asDriver(onErrorJustReturn: ())
            .drive(onNext: { _ in
                image.alpha = 0.5
                label.alpha = 0.5
            })
            .disposed(by: disposeBag)
        
        button.rx.controlEvent([.touchUpInside, .touchUpOutside, .touchDragExit, .touchCancel])
            .asDriver(onErrorJustReturn: ())
            .drive(onNext: { _ in
                image.alpha = 1
                label.alpha = 1
            })
            .disposed(by: disposeBag)
    }
    
    @objc func updateElapsedTimeLabel(_ timer: Timer) {
        if stopwatch.isRunning {
            let minutes = Int(stopwatch.elapsedTime / 60)
            let seconds = Int(stopwatch.elapsedTime.truncatingRemainder(dividingBy: 60))
            let tenOfSeconds = Int((stopwatch.elapsedTime * 10).truncatingRemainder(dividingBy: 10))
            
            stopwatchLabel.text = String(format: "%02d:%02d,%d", minutes, seconds, tenOfSeconds)
        } else {
            timer.invalidate()
        }
    }
    
    func voiceRecordAnimation(show: Bool) {
        UIView.animate(withDuration: 0.25) {
            self.voiceBackView.alpha = show ? 1 : 0
            self.voiceButton.frame.origin.y = show ? (self.voiceButton.frame.origin.y - 51) : self.voiceButton.frame.origin.y + 51
            self.inputBackView.frame.origin.y = show ? (self.inputBackView.frame.origin.y + 51) : self.inputBackView.frame.origin.y - 51
            self.streamButtonBackView.alpha = show ? 0 : 1
            self.attachContentButton.alpha = show ? 0 : 1
            self.templateRepliesButton.alpha = show ? 0 : 1
            self.inputTextView.alpha = show ? 0 : 1
        }
    }
    
    func pickContent() {
        ActionSheetViewController.showActionSheet(
            firstAction: (
                action: { [self] in
                    openGallery()
                },
                title: "chooseGallery".localizedFromJSON,
                style: .normal
            ),
            secondAction: (
                action: { [self] in
                    openCamera()
                },
                title: "openCamera".localizedFromJSON,
                style: .normal
            ),
            cancelAction: (
                action: {
                    
                },
                title: "cancel".localizedFromJSON
            )
        )
    }
    
    func openGallery() {
        let imagePicker = UIImagePickerController()
        imagePicker.delegate = self
        imagePicker.allowsEditing = false
        imagePicker.view.tintColor = R.color.cFF2D55()
        imagePicker.videoQuality = .typeIFrame1280x720
        imagePicker.mediaTypes = [kUTTypeMovie as String, kUTTypeImage as String]
        imagePicker.sourceType = UIImagePickerController.SourceType.photoLibrary
        
        self.requestCameraPermissionIfNeeded({ userHasGranted in
            DispatchQueue.main.async {
                if userHasGranted {
                    self.present(imagePicker, animated: true)
                }
            }
        })
    }
    
    func openCamera() {
        let imagePicker = UIImagePickerController()
        imagePicker.delegate = self
        imagePicker.allowsEditing = false
        if UIImagePickerController.isSourceTypeAvailable(UIImagePickerController.SourceType.camera) {
            imagePicker.mediaTypes = [kUTTypeImage as String]
            imagePicker.sourceType = UIImagePickerController.SourceType.camera
        } else {
            imagePicker.sourceType = UIImagePickerController.SourceType.photoLibrary
        }
        self.requestCameraPermissionIfNeeded({ userHasGranted in
            DispatchQueue.main.async {
                if userHasGranted {
                    self.present(imagePicker, animated: true)
                }
            }
        })
    }
    
    func openVideo(videoUrl: URL?, isStream: Bool = false) {
        guard let url = videoUrl else { return }
        let player = AVPlayer(url: url)
        playerViewController.player = player
        do {
            try AVAudioSession.sharedInstance().setCategory(isStream ? .playAndRecord : .playback)
            try AVAudioSession.sharedInstance().setActive(true, options: .notifyOthersOnDeactivation)
        } catch _ { }
        if playerViewController.isReadyForDisplay {
            self.present(playerViewController, animated: true) {
                self.playerViewController.player?.play()
            }
        } else {
            presentLoading()
            playerViewControllerObserver = playerViewController.observe(\.isReadyForDisplay, options: [.new, .old]) { (playerVC, _) in
                if playerVC.isReadyForDisplay {
                    self.preventLoading()
                    self.present(playerVC, animated: true) {
                        self.playerViewControllerObserver?.invalidate()
                        playerVC.player?.play()
                    }
                }
            }
        }
    }
    
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        let info = convertFromUIImagePickerControllerInfoKeyDictionary(info)
        
        picker.dismiss(animated: true)
        if let photoReference = info[convertFromUIImagePickerControllerInfoKey(UIImagePickerController.InfoKey.originalImage)] as? UIImage {
            self.presentLoading()
            self.viewModel.sendPhotoMessage(photo: photoReference, completion: { [weak self] in
                guard let strongSelf = self else { return }
                logEvents(ActionSendPhoto)
                strongSelf.preventLoading()
            })
        } else if let videoURL = info[convertFromUIImagePickerControllerInfoKey(UIImagePickerController.InfoKey.mediaURL)] as? URL {
            self.presentLoading()
            // let asset = AVURLAsset(url: videoURL)
            // let durationInSeconds = asset.duration.seconds
            self.viewModel.sendVideoMessage(videoUrl: videoURL, completion: { [weak self] in
                guard let strongSelf = self else { return }
                logEvents(ActionSendVideo)
                strongSelf.preventLoading()
            })
        }
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
    
    private func convertFromUIImagePickerControllerInfoKeyDictionary(_ input: [UIImagePickerController.InfoKey: Any]) -> [String: Any] {
        return Dictionary(uniqueKeysWithValues: input.map { key, value in
            (key.rawValue, value)
        })
    }
    
    private func convertFromUIImagePickerControllerInfoKey(_ input: UIImagePickerController.InfoKey) -> String {
        return input.rawValue
    }
}

extension ChatViewController: LightboxControllerPageDelegate {
    func lightboxController(_ controller: LightboxController, didMoveToPage page: Int) {
        print(page)
    }
}

extension ChatViewController: LightboxControllerDismissalDelegate {
    func lightboxControllerWillDismiss(_ controller: LightboxController) {
    }
}

extension ChatViewController: ChatRepliesDelegate {
    func sendReply(text: String) {
        viewModel.sendTextMessage(messageText: text, completion: nil)
    }
}
