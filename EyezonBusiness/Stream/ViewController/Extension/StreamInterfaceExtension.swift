//
//  StreamInterfaceExtension.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 29.10.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import ReplayKit
import Vision
import Lottie

extension StreamViewController {
    func setupInterface() {
        UIApplication.shared.isIdleTimerDisabled = true
        
        guard let _dialog = dialog else { return }
        putInCartIsAvailable(WidgetVersionManager.shared.isNewWidget ? _dialog.putInCartEnabled : _dialog.canPutInCart)
        putInCartButtonState(.ready)
        
        barcodeIsAvailable(WidgetVersionManager.shared.isNewWidget ? _dialog.putInCartEnabled : _dialog.canPutInCart)
        
        videoRequestIsAvailable(WidgetVersionManager.shared.isNewWidget ? _dialog.twoWayStreamingEnabled : _dialog.canVideoRequest)
        videoRequestButtonState(.ready)
        
        personalDataRequestIsAvailable(false)
        personalDataRequestButton.setTitle("personalDataRequestButtonTitle".localizedFromJSON, for: .normal)
        
        streamPreviewHeightConstraint.constant = streamPreviewContainer.frame.width * 1.3
        
        loaderIndicatorView.startAnimating()
        showBlurViewOnStart(true)
        сonnectionStatusOnFlow(.goodConnection)
        
        screenSharingInProgressLabel.text = "screenSharingInProgress".localizedFromJSON
        
        productDescription.text = dialog?.description
        productTitle.text = dialog?.title
        productDescriptionHint.text = "productDescriptionHint".localizedFromJSON
        
        startStreamHintLabel.text = "startStreamHint".localizedFromJSON
        startStreamTitleLabel.text = "startStreamTitle".localizedFromJSON
        startStreamSubtitleLabel.text = "startStreamSubtitle".localizedFromJSON
        
        badConnectionStartTitleLabel.text = "badConnectionTitle".localizedFromJSON
        badConnectionStartSubtitleLabel.text = "badConnectionStartSubtitle".localizedFromJSON
        
        noConnectionStartTitleLabel.text = "noConnectionTitle".localizedFromJSON
        noConnectionStartSubtitleLabel.text = "noConnectionStartSubtitle".localizedFromJSON
        
        scanButton.setTitle("scan".localizedFromJSON, for: .normal)
        
        closeOnFlowButton.setTitle("closeBadConnection".localizedFromJSON, for: .normal)
        noConnectionCloseButton.setTitle("close".localizedFromJSON, for: .normal)
        
        startWithBadConnectionButton.setTitle("startWithBadConnection".localizedFromJSON, for: .normal)
        closeBadConnectionButton.setTitle("closeBadConnection".localizedFromJSON, for: .normal)
        
        viewersConnectionHintTitleLabel.text = "viewrsConnectionHint".localizedFromJSON
        
        onFlowConnectionTitleLabel.text = "onFlowConnectionHint".localizedFromJSON
        
        showOnFlowConnectionHint(false)
        
        let showScreenSharing = "showScreenSharing".localizedFromJSON
        
        if showScreenSharing == "yes" && !WidgetVersionManager.shared.isNewWidget {
            screenCaptureContainerView.isHidden = false
            screenCaptureContainerWidthConstraint.constant = 44
        } else {
            screenCaptureContainerView.isHidden = true
            screenCaptureContainerWidthConstraint.constant = 0
        }
        let constraints = [
            scaningLabel.leadingAnchor.constraint(equalTo: scanLoaderView.leadingAnchor),
            scaningLabel.trailingAnchor.constraint(equalTo: scanLoaderView.trailingAnchor),
            scaningLabel.centerYAnchor.constraint(equalTo: scanLoaderView.centerYAnchor, constant: 36)
        ]
        NSLayoutConstraint.activate(constraints)
        
        streamContainerView.addSubview(dotView)
        streamContainerView.addSubview(dotMarkerImageView)
        streamContainerView.bringSubviewToFront(dotView)
        streamContainerView.bringSubviewToFront(dotMarkerImageView)
    }
    
    func bindOnStartButtons() {
        startWithBadConnectionButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                DispatchQueue.main.async {
                    strongSelf.viewModel.streamMayStart.accept(true)
                    strongSelf.isBadConnection = false
                    strongSelf.showBlurViewOnStart(false)
                }
            })
            .disposed(by: disposeBag)
        
        closeOnFlowButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.endStream()
            })
            .disposed(by: disposeBag)
        
        closeBadConnectionButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.endStream()
            })
            .disposed(by: disposeBag)
        
        noConnectionCloseButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.endStream()
            })
            .disposed(by: disposeBag)
    }
    
    // swiftlint:disable function_body_length
    // swiftlint:disable cyclomatic_complexity
    func bindOnFlowButtons() {
        switchCameraButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                UIView.animate(withDuration: 0.5) {
                    strongSelf.viewModel.switchCameraPosition {
                        if !strongSelf.isCameraSwitched {
                            strongSelf.isCameraSwitched = true
                            strongSelf.flashlightButton.alpha = 0
                        } else {
                            strongSelf.isCameraSwitched = false
                            strongSelf.flashlightButton.alpha = 1
                        }
                    }
                }
            }).disposed(by: disposeBag)
        
        flashlightButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                let flashIsActive = strongSelf.viewModel.toggleFlashlight()
                strongSelf.flashlightButton.setImage(flashIsActive ? R.image.whiteFlashOn() : R.image.whiteFlashOff(), for: .normal)
            })
            .disposed(by: disposeBag)
        
        closeButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.endStream()
            })
            .disposed(by: disposeBag)
        
        shadowButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    strongSelf.closeActionSheetView(duration: 0.5)
                }
            })
            .disposed(by: disposeBag)
        
        putInCartButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                if WidgetVersionManager.shared.isNewWidget {
                    strongSelf.showPutInCartInform()
                    strongSelf.addOtherSkuTapped = false
                } else {
                    strongSelf.showPutInCartInform()
                }
            })
            .disposed(by: disposeBag)
        
        addSkuButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.openAddSku()
                strongSelf.addOtherSkuTapped = true
            })
            .disposed(by: disposeBag)
        
        barcodeButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    strongSelf.closeActionSheetView(duration: 0.5)
                }
                strongSelf.showScanInterface(true)
            })
            .disposed(by: disposeBag)
        
        scanButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                logEvents(ActionStartBarcodeScanner)
                strongSelf.recognizeBarcode()
            })
            .disposed(by: disposeBag)
        
        closeScanButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.showScanInterface(false)
            })
            .disposed(by: disposeBag)
        
        putInCartButton.rx.controlEvent(.touchDown)
            .asDriver(onErrorJustReturn: ())
            .drive(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.putInCartContainer.alpha = 0.75
            })
            .disposed(by: disposeBag)
        
        putInCartButton.rx.controlEvent([.touchUpInside, .touchUpOutside, .touchDragExit, .touchCancel])
            .asDriver(onErrorJustReturn: ())
            .drive(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.putInCartContainer.alpha = 1
            })
            .disposed(by: disposeBag)
        
        viewersConnectionHintCloseButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.showViewersConnectionHint(false)
            })
            .disposed(by: disposeBag)
        
        onFlowConnectionCloseButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.showOnFlowConnectionHint(false)
            })
            .disposed(by: disposeBag)
        
        cartStatusCloseButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.cartStatusView.isHidden = true
            })
            .disposed(by: disposeBag)
        
        viewModel.uiEventsObservable
            .observe(on: MainScheduler.asyncInstance)
            .subscribe(onNext: { [weak self] uiEvent in
                guard let strongSelf = self else { return }
                switch uiEvent {
                case .initial:
                    strongSelf.showUserVoiceBackView(false)
                case .micOff:
                    strongSelf.showUserVoiceBackView(false)
                case .speaks(let name):
                    strongSelf.showUserVoiceBackView(true)
                    strongSelf.userVoiceNameLabel.text = "speakerName".localizedFromJSON.appending(" \(name)")
                case .reload:
                    let count = strongSelf.viewModel.usersCount
                    strongSelf.userGroupCountLabel.text = "viewrsCount".localizedFromJSON.appending(" \(count)")
                    strongSelf.userGroupTableView.reloadData()
                case .streamTypeChanged:
                    let _dialog: Dialog
                    if WidgetVersionManager.shared.isNewWidget {
                        _dialog = strongSelf.viewModel.dialog
                    } else {
                        guard let unwrapped = strongSelf.dialog else { return }
                        _dialog = unwrapped
                    }
                    if _dialog.isCoopChat {
                        strongSelf.resizeActionSheet()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                            strongSelf.closeActionSheetView(duration: 0.5)
                        }
                        
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                            UIView.animate(withDuration: 0.25) {
                                strongSelf.showUserGroupInterface(true)
                                strongSelf.showUserVoiceBackView(false)
                                let count = strongSelf.viewModel.usersCount
                                strongSelf.userGroupCountLabel.text = "viewrsCount".localizedFromJSON.appending(" \(count)")
                                strongSelf.userGroupTableView.reloadData()
                            }
                            
                        }
                    }
                case .userEnteredStream:
                    strongSelf.showViewersConnectionHint(false)
                case .clientDidConnect, .clientDidDisconnect:
                    let count = strongSelf.viewModel.usersCount
                    strongSelf.userGroupCountLabel.text = "viewrsCount".localizedFromJSON.appending(" \(count)")
                    strongSelf.userGroupTableView.reloadData()
                case .clientVideoRequest(let status):
                    var state: VideoRequestState
                    switch status {
                    case .PENDING:
                        state = .sent
                    case .DECLINED, .OFF:
                        state = .ready
                    case .ON:
                        state = .accepted
                    }
                    strongSelf.videoRequestButtonState(state)
                case .barcodeCartEmitted:
                    strongSelf.scanButton.backgroundColor = R.color.c787880o24()
                    strongSelf.scanButton.isUserInteractionEnabled = false
                    strongSelf.scanButton.setTitle("addToBasketButtonSent".localizedFromJSON, for: .normal)
                case .barcodeCartAccepted:
                    strongSelf.scanButton.setTitle("addToBasketButtonAccepted".localizedFromJSON, for: .normal)
                    strongSelf.scanButton.isUserInteractionEnabled = false
                    strongSelf.scanButton.backgroundColor = R.color.c0BC286()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                        strongSelf.scanButton.setTitle("scan".localizedFromJSON, for: .normal)
                        strongSelf.scanButton.isUserInteractionEnabled = true
                        strongSelf.scanButton.backgroundColor = R.color.cFF2D55()
                    }
                case .barcodeCardDeclined:
                    strongSelf.scanButton.setTitle("addToBasketButtonDeclined".localizedFromJSON, for: .normal)
                    strongSelf.scanButton.isUserInteractionEnabled = false
                    strongSelf.scanButton.backgroundColor = R.color.cFF4500()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                        strongSelf.scanButton.setTitle("scan".localizedFromJSON, for: .normal)
                        strongSelf.scanButton.isUserInteractionEnabled = true
                        strongSelf.scanButton.backgroundColor = R.color.cFF2D55()
                    }
                case .subtitlesRequested:
                    let count = strongSelf.viewModel.usersCount
                    if count >= 1 {
                        logEvents(ActionSubtitlesRequested)
                        strongSelf.showSubtitleRequestInform()
                    }
                case .subtitlesCanceled:
                    logEvents(ActionSubtitlesDeclined)
                    strongSelf.viewModel.cancelSubtitles()
                case .prepareDot:
                    break
                case .dotDrawned(position: let position):
                    let dotFrame = CGRect(
                        origin: position,
                        size: CGSize(width: 120, height: 120)
                    )
                    strongSelf.dotView.frame = dotFrame
                    let dotImageFrame = CGRect(
                        origin: CGPoint(
                            x: position.x + dotFrame.width / 2.0 - 10,
                            y: position.y + dotFrame.height / 2.0 - 16
                        ),
                        size: CGSize(width: 20.0, height: 32.0)
                    )
                    strongSelf.dotMarkerImageView.frame = dotImageFrame
                    strongSelf.dotView.alpha = 1.0
                    strongSelf.dotMarkerImageView.isHidden = false
                case .hideDrawnedDot:
                    UIView.animate(withDuration: 0.3, delay: 0.0) {
                        strongSelf.dotView.alpha = 0.0
                        strongSelf.dotMarkerImageView.isHidden = true
                    }
                case .personalDataRequestAccepted:
                    strongSelf.showPersonalDataStatus(declined: false)
                case .personalDataRequestDeclined:
                    strongSelf.showPersonalDataStatus(declined: true)
                }
            })
            .disposed(by: disposeBag)
    }
    
    func showUserVoiceBackView(_ show: Bool) {
        UIView.animate(withDuration: 0.25) {
            self.userVoiceBackView.alpha = show ? 1 : 0
        }
    }
    
    func showViewersConnectionHint(_ show: Bool) {
        UIView.animate(withDuration: 0.25) {
            self.viewersConnectionHintBackView.alpha = show ? 1 : 0
        }
    }
    
    func showOnFlowConnectionHint(_ show: Bool) {
        UIView.animate(withDuration: 0.25) {
            self.onFlowConnetcionHintBackView.alpha = show ? 1 : 0
            self.shadowButton.alpha = show ? 1 : 0
            if show == true {
                self.showViewersConnectionHint(false)
            }
        }
    }
    
    func showScanInterface(_ show: Bool) {
        if currentState == .accepted {
            changeStreamViews()
        }
        UIView.animate(withDuration: 0.25) {
            self.closeButton.alpha = show ? 0 : 1
            self.screenCaptureContainerView.alpha = show ? 0 : 1
            self.switchCameraButton.alpha = show ? 0 : 1
            self.flashlightButton.alpha = show ? 0 : 1
            self.drawView.alpha = show ? 0 : 1
            self.userVoiceBackView.isHidden = show
            self.chatBackView.alpha = show ? 0 : 1
            self.clientVideoContainer.isHidden = show
            self.viewersConnectionHintBackView.isHidden = show
            // self.onFlowConnetcionHintBackView.isHidden = show
            self.bottomSheetView.alpha = show ? 0 : 1
            
            self.scanBackView.alpha = show ? 1 : 0
        }
    }
    
    func resizeActionSheet() {
        let window = UIApplication.shared.windows[0]
        let safeFrame = window.safeAreaLayoutGuide.layoutFrame
        bottomSafeAreaHeight = window.frame.maxY - safeFrame.maxY
        
        let userTableViewDistanceHeight = (closePositionContainer.frame.height + bottomSheetButtonsShape.frame.height) - 16
        userTableViewTableViewHeight = view.frame.height - userTableViewDistanceHeight
        userGroupTableViewHeightConstraint.constant = userTableViewTableViewHeight
        
        let openPositionHeight = view.frame.height - openPositionContainer.frame.height - userTableViewTableViewHeight + bottomSafeAreaHeight
        openPosition = openPositionHeight
        
        bottomSheetBottomConstraint.constant = bottomSheetButtonsShape.frame.height + userTableViewTableViewHeight + 26
    }
    
    func openActionSheetView() {
        UIView.animate(withDuration: 0.25) {
            let yComponent = self.openPosition
            self.bottomSheetView.frame = CGRect(x: 0, y: yComponent, width: self.view.frame.width, height: self.bottomSheetView.frame.height)
            UIView.animate(withDuration: 0.25) {
                self.openPositionContainer.alpha = 1
                self.shadowButton.alpha = 1
            }
        }
    }
    
    func closeActionSheetView(duration: CGFloat = 0.25) {
        UIView.animate(withDuration: duration) {
            let yComponent = self.closePosition
            self.bottomSheetView.frame = CGRect(x: 0, y: yComponent, width: self.view.frame.width, height: self.bottomSheetView.frame.height)
            UIView.animate(withDuration: 0.25) {
                self.openPositionContainer.alpha = 0
                self.shadowButton.alpha = 0
            }
        }
    }
    
    func showPutInCartInform() {
        AlertViewController.showAlert(
            firstAction: (
                action: {
                },
                title: "cancel".localizedFromJSON,
                comleteAction: true,
                style: .normal
            ),
            secondAction: (
                action: {
                    self.viewModel.emitPutInCart()
                },
                title: "yes".localizedFromJSON,
                style: .destructive
            ),
            title: "addToBasketTitle".localizedFromJSON,
            text: ""
        )
    }
    
    func showUserGroupInterface(_ show: Bool) {
        UIView.animate(withDuration: 0.25) {
            self.bottomSheetSeperatorLineView.alpha = show ? 1 : 0
            self.bottomSheetUserGroupLabel.alpha = show ? 1 : 0
            self.userGroupTableView.alpha = show ? 1 : 0
        }
    }
    
    func endStream() {
        viewModel.sendAnalyticEvent(type: .STREAMER_CLOSED_STREAM, dialog?.id)
        viewModel.sendStopSubsIfNeeded()
        viewModel.stopClientVideo {
            FPWCSApi2.releaseLocalMedia(self.clientVideoView)
        }
        onStreamUnpublished()
        durationTimer?.invalidate()
        durationTimer = nil
        viewModel.onStreamUnpublishedOrFailed(closing: true)
        dismiss(animated: true)
    }
    
    func showBlurViewOnStart(_ show: Bool) {
        UIView.animate(withDuration: 0.25) {
            self.startStreamBlurView.alpha = show ? 1 : 0
            self.bottomSheetView.alpha = show ? 0 : 1
            self.showViewersConnectionHint(show ? false : true)
        }
        if show == false {
            sendStreamMessage()
        }
    }
    
    func sendStreamMessage() {
        viewModel.streams
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] stream in
                guard let strongSelf = self else { return }
                guard let _dialog = strongSelf.dialog, strongSelf.connected else { return }
                switch stream.streamStatus {
                case .fpwcsStreamStatusPublishing:
                    strongSelf.onPublishing(stream: stream.fpwcsStream, dialogId: _dialog._id)
                default:
                    return
                }
            })
            .subscribe()
            .disposed(by: disposeBag)
                }
    
    func connectionStatusOnStart(_ status: StatusOfConnection) {
        UIView.animate(withDuration: 0.25) {
            switch status {
            case .goodConnection:
                self.startStreamView.alpha = 1
                self.badConnectionStartView.alpha = 0
                self.noConnectionStartView.alpha = 0
            case .badConnection:
                self.startStreamView.alpha = 0
                self.badConnectionStartView.alpha = 1
                self.noConnectionStartView.alpha = 0
            case .noConnection:
                self.startStreamView.alpha = 0
                self.badConnectionStartView.alpha = 0
                self.noConnectionStartView.alpha = 1
            }
        }
    }
    
    func сonnectionStatusOnFlow(_ status: StatusOfConnection) {
        UIView.animate(withDuration: 0.25) {
            switch status {
            case .goodConnection:
                break
            case .badConnection:
                self.showOnFlowConnectionHint(true)
            case .noConnection:
                break
            }
        }
    }
    
    func putInCartIsAvailable(_ available: Bool) {
        putInCartContainer.isHidden = !available
        
        addSkuView.isHidden = !available
        addSkuButton.isHidden = !available
        
        bottomSheetButtonsShape.isHidden = !available
        skuDescriptionView.isHidden = !available
        
        putIncartStackViewTopConstraint.constant = available ? 20 : 0
        putIncartStackViewBottomConstraint.constant = available ? 20 : 0
    }
    
    func barcodeIsAvailable(_ available: Bool) {
        guard !WidgetVersionManager.shared.isNewWidget else {
            return
        }
        barcodeButton.isHidden = !available
        barcodeButtonLeadingConstraint.constant = available ? 10 : 0
        barcodeButtonWidthConstraint.constant = available ? 60 : 0
    }
    
    func videoRequestIsAvailable(_ available: Bool) {
        videoRequestContainer.isHidden = !available
        videoRequestContainerHeightConstraint.constant = available ? 48 : 0
        videoRequestContainerBottomConstraint.constant = available ? 16 : 0
    }
    
    func personalDataRequestIsAvailable(_ available: Bool) {
        personalDataRequestContainer.isHidden = !available
        personalDataContainerHeightConstraint.constant = available ? 48 : 0
        personalDataContainerBottomConstraint.constant = available ? 28 : 0
    }
    
    func putInCartButtonState(_ state: PutInCartState) {
        switch state {
        case .ready:
            if WidgetVersionManager.shared.isNewWidget {
                self.addSkuButton.setTitle("addSkuButton".localizedFromJSON, for: .normal)
                self.addSkuView.backgroundColor = R.color.c787880o24()
                self.addSkuView.isUserInteractionEnabled = true
                self.putInCartButton.setTitle("thisItem".localizedFromJSON, for: .normal)
                // self.putInCartButton.setImage(R.image.whiteBigBasket(), for: .normal)
                self.putInCartContainer.backgroundColor = R.color.cFF2D55()
                self.putInCartContainer.isUserInteractionEnabled = true
            } else {
                self.putInCartButton.setTitle("addToBasketButtonTitle".localizedFromJSON, for: .normal)
                // self.putInCartButton.setImage(R.image.whiteBigBasket(), for: .normal)
                self.putInCartContainer.backgroundColor = R.color.cFF2D55()
                self.putInCartContainer.isUserInteractionEnabled = true
            }
        case .sent:
            if WidgetVersionManager.shared.isNewWidget {
                if addOtherSkuTapped {
                    self.addSkuButton.setTitle("waitAnswer".localizedFromJSON, for: .normal)
                    self.addSkuView.backgroundColor = R.color.c787880o24()
                    self.addSkuView.isUserInteractionEnabled = false
                } else {
                    self.putInCartButton.setTitle("thisItem".localizedFromJSON, for: .normal)
                    self.putInCartButton.setImage(UIImage(), for: .normal)
                    self.putInCartContainer.backgroundColor = R.color.c787880o24()
                    self.putInCartContainer.isUserInteractionEnabled = false
                }
            } else {
                self.putInCartButton.setTitle("addToBasketButtonSent".localizedFromJSON, for: .normal)
                self.putInCartButton.setImage(UIImage(), for: .normal)
                self.putInCartContainer.backgroundColor = R.color.c787880o24()
                self.putInCartContainer.isUserInteractionEnabled = false
            }
        case .accepted:
            if WidgetVersionManager.shared.isNewWidget {
                showStatus(state: state)
            } else {
                self.putInCartButton.setTitle("addToBasketButtonAccepted".localizedFromJSON, for: .normal)
                self.putInCartButton.setImage(R.image.whiteBigCheckmark(), for: .normal)
                self.putInCartContainer.backgroundColor = R.color.c0BC286()
                self.putInCartContainer.isUserInteractionEnabled = false
            }
        case .declined:
            if WidgetVersionManager.shared.isNewWidget {
                showStatus(state: state)
            } else {
                self.putInCartButton.setTitle("addToBasketButtonDeclined".localizedFromJSON, for: .normal)
                self.putInCartButton.setImage(UIImage(), for: .normal)
                self.putInCartContainer.backgroundColor = R.color.cFF4500()
                self.putInCartContainer.isUserInteractionEnabled = false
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
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.closeActionSheetView(duration: 0.5)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.cartStatusView.isHidden = false
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            self.cartStatusView.isHidden = true
        }
    }
    
    func showPersonalDataStatus(declined: Bool) {
        if !declined {
            cartStatusText.text = "personalDataRequestAccepted".localizedFromJSON
            cartStatusImage.image = R.image.accepted()
        } else {
            cartStatusText.text = "personalDataRequestDeclined".localizedFromJSON
            cartStatusImage.image = R.image.declined()
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.closeActionSheetView(duration: 0.5)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.cartStatusView.isHidden = false
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            self.cartStatusView.isHidden = true
        }
    }
    
    func videoRequestButtonState(_ state: VideoRequestState) {
        switch state {
        case .ready:
            self.videoRequestButton.setTitle("requestVideo".localizedFromJSON, for: .normal)
            self.videoRequestContainer.isUserInteractionEnabled = true
            self.clientVideoContainer.alpha = 0
            organizatorPreview.alpha = 0
            streamPreview.removeFromSuperview()
            organizatorViewButton.removeFromSuperview()
            streamContainerView.addSubview(streamPreview)
            streamPreview.pin(to: streamContainerView)
        case .sent:
            self.videoRequestButton.setTitle("waitForAnswer".localizedFromJSON, for: .normal)
            self.videoRequestButton.setImage(UIImage(), for: .normal)
            self.videoRequestContainer.isUserInteractionEnabled = false
            self.clientVideoContainer.alpha = 0
            organizatorPreview.alpha = 0
            streamPreview.removeFromSuperview()
            organizatorViewButton.removeFromSuperview()
            streamContainerView.addSubview(streamPreview)
            streamPreview.pin(to: streamContainerView)
        case .accepted:
            self.closeActionSheetView()
            self.videoRequestButton.setTitle("completeVideo".localizedFromJSON, for: .normal)
            self.videoRequestContainer.isUserInteractionEnabled = true
            self.clientVideoContainer.alpha = 1
            streamPreview.removeFromSuperview()
            clientVideoView.addSubview(streamPreview)
            clientVideoView.addSubview(organizatorViewButton)
            streamPreview.pin(to: clientVideoView)
            organizatorViewButton.pin(to: clientVideoView)
            organizatorPreview.alpha = 1
        }
        currentState = state
    }
    
    func bindVideRequestButton() {
        endClientVideoButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.endVideoRequestInfrom()
            })
            .disposed(by: disposeBag)
        
        videoRequestButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                logEvents(Action2WayVideo)
                if strongSelf.currentState == .accepted {
                    strongSelf.endVideoRequestInfrom()
                } else {
                    strongSelf.showVideoRequestInform()
                }
            })
            .disposed(by: disposeBag)
        
        videoRequestButton.rx.controlEvent(.touchDown)
            .asDriver(onErrorJustReturn: ())
            .drive(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.videoRequestContainer.alpha = 0.75
            })
            .disposed(by: disposeBag)
        
        videoRequestButton.rx.controlEvent([.touchUpInside, .touchUpOutside, .touchDragExit, .touchCancel])
            .asDriver(onErrorJustReturn: ())
            .drive(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.videoRequestContainer.alpha = 1
            })
            .disposed(by: disposeBag)
    }
    
    func showRequestDataInform() {
        guard viewModel.personalDataRequestAvailable.value else {
            return
        }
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
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.closeActionSheetView(duration: 0.5)
        }
    }
    
    func bindPersonalDataRequestButton() {
        personalDataRequestButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.showRequestDataInform()
            })
            .disposed(by: disposeBag)
        
        personalDataRequestButton.rx.controlEvent(.touchDown)
            .asDriver(onErrorJustReturn: ())
            .drive(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.personalDataRequestContainer.alpha = 0.75
            })
            .disposed(by: disposeBag)
        
        personalDataRequestButton.rx.controlEvent([.touchUpInside, .touchUpOutside, .touchDragExit, .touchCancel])
            .asDriver(onErrorJustReturn: ())
            .drive(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.personalDataRequestContainer.alpha = 1
            })
            .disposed(by: disposeBag)
    }
    
    func showVideoRequestInform() {
        AlertViewController.showAlert(
            firstAction: (
                action: {
                },
                title: "cancel".localizedFromJSON,
                comleteAction: true,
                style: .normal
            ),
            secondAction: (
                action: { [self] in
                    viewModel.requestClientVideo()
                    videoRequestButtonState(.sent)
                },
                title: "yes".localizedFromJSON,
                style: .destructive
            ),
            title: "sendVideoRequest".localizedFromJSON,
            text: ""
        )
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.closeActionSheetView(duration: 0.5)
        }
    }
    
    func endVideoRequestInfrom() {
        AlertViewController.showAlert(
            firstAction: (
                action: {
                },
                title: "cancel".localizedFromJSON,
                comleteAction: true,
                style: .normal
            ),
            secondAction: (
                action: { [self] in
                    viewModel.stopClientVideo {
                        FPWCSApi2.releaseLocalMedia(self.clientVideoView)
                    }
                },
                title: "yes".localizedFromJSON,
                style: .destructive
            ),
            title: "endVideoRequest".localizedFromJSON,
            text: ""
        )
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.closeActionSheetView(duration: 0.5)
        }
    }
    
    private func recognizeBarcode() {
        scanBackView.addSubview(scanLoaderView)
        scanLoaderView.pin(to: scanBackView)
        takeScreenshot()
            .asObservable()
            .subscribe(onNext: { [weak self] screenshot in
                logEvents(ActionScanBarcodeSuccess)
                self?.detectBarcode(from: screenshot)
            }, onError: { [weak self] _ in
                DispatchQueue.main.async {
                    logEvents(ActionScanBarcodeError)
                    self?.scanLoaderView.removeFromSuperview()
                }
            })
            .disposed(by: disposeBag)
    }
    
    private func detectBarcode(from image: UIImage) {
        guard let cgImage = image.cgImage,
              let orientation = CGImagePropertyOrientation(rawValue: UInt32(image.imageOrientation.rawValue)) else {
            return
        }
        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
        let request = [barcodeDetectionRequest]
        DispatchQueue.global(qos: .background).async {
            do {
                try handler.perform(request)
            } catch let error {
                print(error.localizedDescription)
            }
        }
    }
    
    func barcodeDidNotRecognize() {
        AlertViewController.showAlert(
            firstAction: (
                action: {
                },
                title: "close".localizedFromJSON,
                comleteAction: true,
                style: .destructive
            ),
            secondAction: (
                action: nil,
                title: "",
                style: .normal
            ),
            title: "barcodeDidNotRecognized".localizedFromJSON,
            text: ""
        )
    }
    
    func showSubtitleRequestInform() {
        SubtitlePickerViewController.showActionSheet(
            confirmAction: (
                action: { [weak self] value in
                    logEvents(ActionSubtitlesAccepted)
                    self?.viewModel.startSubtitlesStream(with: value)
                },
                title: "confirmRequest".localizedFromJSON
            ),
            cancelAction: (
                action: { [weak self] in
                    self?.viewModel.cancelSubtitles()
                },
                title: "cancel".localizedFromJSON
            ),
            title: "subtitleRequestTitle".localizedFromJSON,
            subtitle: "subtitleRequestSubtitle".localizedFromJSON,
            onViewController: self
        )
    }
    
    func openAddSku() {
        closeActionSheetView()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            guard let vc = R.storyboard.addSku().instantiateViewController(identifier: R.storyboard.addSku.addSkuViewController.identifier) as? AddSkuViewController,
                  let currentStreamId = self.viewModel.currentStreamId,
                  let id = self.dialog?.id,
                  let buttonId = self.dialog?.buttonId,
                  let linkId = self.dialog?.linkId else {
                return
            }
            vc.streamId = currentStreamId
            vc.sessionId = id
            vc.buttonId = buttonId
            vc.linkId = linkId
            let nc = UINavigationController(rootViewController: vc)
            self.present(nc, animated: true)
        }
    }
}
