//
//  ChatViewController.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 03/10/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxDataSources
import RxCocoa
import Photos
import Lightbox
import UserNotifications
import AVKit

// swiftlint:disable type_body_length
class ChatViewController: RootViewController, UITextViewDelegate, UITableViewDelegate, UINavigationControllerDelegate, UIGestureRecognizerDelegate {
    
    @IBOutlet weak var inputBackViewBottomConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var inputTextViewHeightConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var titleLabel: UILabel!
    
    @IBOutlet weak var hintLabel: UILabel!
    @IBOutlet weak var hintLabelTopConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var closeButton: UIButton!
    @IBOutlet weak var productPageButton: UIButton!
    
    @IBOutlet weak var contentTableView: UITableView!
    
    @IBOutlet weak var inputBackView: UIView!
    @IBOutlet weak var inputTextView: UITextView!
    @IBOutlet weak var sendButton: UIButton!
    @IBOutlet weak var streamButton: UIButton!
    @IBOutlet weak var streamButtonImage: UIImageView!
    @IBOutlet weak var streamButtonLabel: UILabel!
    @IBOutlet weak var streamButtonBackView: UIView!
    
    @IBOutlet weak var onlyStreamButtonBackView: UIView!
    @IBOutlet weak var onlyStreamButton: UIButton!
    @IBOutlet weak var onlyStreamButtonLabel: UILabel!
    @IBOutlet weak var onlyStreamButtonImage: UIImageView!
    
    @IBOutlet weak var attachContentButton: UIButton!
    @IBOutlet weak var voiceButton: UIButton!
    @IBOutlet weak var templateRepliesButton: UIButton!
    
    @IBOutlet weak var templateRepliesButtonLeadingConstraint: NSLayoutConstraint!
    @IBOutlet weak var templateRepliesButtonWidthConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var putInCartButton: UIButton!
    @IBOutlet weak var putInCartButtonWidthConstraint: NSLayoutConstraint!
    @IBOutlet weak var putInCartButtonLeadingConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var moreButton: UIButton!
    
    @IBOutlet weak var voiceBackView: UIView!
    @IBOutlet weak var recView: UIView!
    @IBOutlet weak var cancelLabel: UILabel!
    @IBOutlet weak var stopwatchLabel: UILabel!
    
    @IBOutlet weak var userGroupButton: UIButton!
    @IBOutlet weak var userGroupButtonWidthConstraint: NSLayoutConstraint!
    @IBOutlet weak var userGroupButtonTrailingConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var userGroupLabel: UILabel!
    @IBOutlet weak var userGroupLabelHeightConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var openPositionView: UIView!
    
    @IBOutlet weak var bottomSheetView: UIView!
    @IBOutlet weak var bottomSheetShadowOverlay: UIButton!
    
    @IBOutlet weak var bottomSheetTitleLabel: UILabel!
    @IBOutlet weak var bottomSheetSubtitleLabel: UILabel!
    
    @IBOutlet weak var bottomSheetPutInCartView: UIView!
    @IBOutlet weak var bottomSheetPutInCartButton: UIButton!
    
    @IBOutlet weak var bottomSheetSKUView: UIView!
    @IBOutlet weak var bottomSheetSKUButton: UIButton!
    
    @IBOutlet weak var cartStatusView: UIView! {
        didSet {
            cartStatusView.backgroundColor = .white
            cartStatusView.alpha = 0
        }
    }
    @IBOutlet weak var cartStatusImage: UIImageView!
    @IBOutlet weak var cartStatusText: UILabel! {
        didSet {
            cartStatusText.font = R.font.montserratRegular(size: 12.0)
        }
    }
    @IBOutlet weak var cartStatusCloseButton: UIButton!
    
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }
    
    let stopwatch = Stopwatch()
    
    let disposeBag = DisposeBag()
    
    var viewModel: ChatViewModel!
    
    var dialog: Dialog?
    
    var dataSource: RxTableViewSectionedReloadDataSourceWithReloadSignal<AnimatableSectionModel<String, MessageCellModel>>!
    let playerViewController = AVPlayerViewController()
    var playerViewControllerObserver: NSKeyValueObservation?
    var isStreamStarted = false
    
    var openPosition: CGFloat = 0
    var closePosition: CGFloat = 0
    var bottomSafeAreaHeight: CGFloat = 0
    
    var addOtherSkuTapped = false
    
    // swiftlint:disable function_body_length cyclomatic_complexity
    override func viewDidLoad() {
        super.viewDidLoad()
        
        let gesture = UIPanGestureRecognizer.init(target: self, action: #selector(self.panGesture))
        bottomSheetView.addGestureRecognizer(gesture)
        
        self.presentLoading()
        
        guard let _dialog = dialog else {
            self.preventLoading()
            return
        }
        
        titleLabel.text = _dialog.title
        
        viewModel = ChatViewModel(dialog: _dialog, workerId: _dialog.worker)
        setupInterface()
        
        viewModel.clientLeaveHandler = { [weak self] in
            guard let strongSelf = self else { return }
            strongSelf.clientLeaveAlert()
            guard let dialog = strongSelf.dialog else { return }
            strongSelf.viewModel.emit(socketEvent: ReadAllMessagesEvent(dialogId: dialog._id))
            do {
                try AVAudioSession.sharedInstance().setActive(false)
            } catch _ { }
        }
        
        dataSource = RxTableViewSectionedReloadDataSourceWithReloadSignal<AnimatableSectionModel<String, MessageCellModel>>(configureCell: { [weak self] (_, table, indexPath, item) -> UITableViewCell in
            guard let self = self else {
                return UITableViewCell()
            }
            if self.userGroupButton.isHidden {
                self.showUserGroupButton(!self.viewModel.usersInGroup.isEmpty && (self.dialog?.isCoopChat ?? false))
            }
            switch item {
            case .TextMessage(let message):
                return self.createCell(with: message, from: table, indexPath: indexPath)
            case .ImageMessage(let message):
                return self.createCell(with: message, from: table, indexPath: indexPath)
            case .VideoMessage(let message):
                return self.createCell(with: message, from: table, indexPath: indexPath)
            case .VoiceMessage(let message):
                return self.createCell(with: message, from: table, indexPath: indexPath)
            case .DialogEnd(let message):
                return self.createCell(with: message, from: table, indexPath: indexPath, isEndDialog: true)
            }
        }, canEditRowAtIndexPath: { _, _ in
            return false
        })
        
        dataSource.animationConfiguration = AnimationConfiguration(insertAnimation: .bottom,
                                                                   reloadAnimation: .fade,
                                                                   deleteAnimation: .fade)
        
        contentTableView.rx.setDelegate(self)
            .disposed(by: disposeBag)
        
        dataSource.dataReloaded.emit(onNext: { [weak self] in
            guard let self = self else {
                return
            }
            self.scrollToBotom(self.contentTableView)
        }).disposed(by: disposeBag)
        
        bindHeaderButtons()
        bindInputButton()
        bindVoiceButton()
        bindStreamButton(streamButton, streamButtonImage, streamButtonLabel)
        bindStreamButton(onlyStreamButton, onlyStreamButtonImage, onlyStreamButtonLabel)
        hideKeyboardWhenTappedAround(self.contentTableView)
        
        inputTextView.rx.setDelegate(self)
            .disposed(by: disposeBag)
        
        NotificationCenter.default.addObserver(self, selector: #selector(self.keyboard(notification:)), name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(self.keyboard(notification:)), name: UIResponder.keyboardWillHideNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(self.keyboard(notification:)), name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
        
        viewModel.messages
            .observe(on: MainScheduler.asyncInstance)
            .subscribe()
            .disposed(by: disposeBag)
        
        viewModel.messages
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                if WidgetVersionManager.shared.isNewWidget {
                    if strongSelf.viewModel.needShowButtons.value == false {
                        strongSelf.showTemplateReplies(false)
                    } else {
                        strongSelf.showTemplateReplies(UserStore.shared.user.value?.answerTemplatesEnabled ?? false)
                    }
                } else {
                    strongSelf.showTemplateReplies(UserStore.shared.user.value?.answerTemplatesEnabled ?? false)
                }
            })
            .bind(to: contentTableView.rx.items(dataSource: dataSource))
            .disposed(by: disposeBag)
        
        viewModel.isNeedReload
            .asObservable()
            .observe(on: MainScheduler.asyncInstance)
            .subscribe(onNext: { [weak self] (isNeedReload) in
                guard let strongSelf = self else { return }
                if isNeedReload {
                    strongSelf.contentTableView.reloadData()
                    if strongSelf.viewModel.dialogInvitation {
                        strongSelf.viewModel.dialogInvitation = false
                        strongSelf.showUserGroupButton(true)
                    }
                }
            }).disposed(by: disposeBag)
        
        viewModel.isPutInCartEnabled
            .asObservable()
            .observe(on: MainScheduler.asyncInstance)
            .subscribe(onNext: { [weak self] (enabled) in
                guard let strongSelf = self else { return }
                strongSelf.putInCartButton.isEnabled = enabled
            }).disposed(by: disposeBag)
        
        viewModel
            .uiEventsObservable
            .observe(on: MainScheduler.asyncInstance)
            .subscribe(onNext: { [weak self] event in
                switch event {
                case .guestJoined(let dialog):
                    self?.dialog?.guests = dialog?.guests ?? []
                    self?.showUserGroupButton(true)
                case .loaded:
                    if WidgetVersionManager.shared.isNewWidget {
                        self?.viewModel.readMessages()
                    }
                case .initial:
                    break
                }
            })
            .disposed(by: disposeBag)
        
        viewModel.putInCartStatus
            .asObservable()
            .observe(on: MainScheduler.asyncInstance)
            .subscribe(onNext: { [weak self] (status) in
                guard let strongSelf = self else { return }
                if status == "READY" {
                    strongSelf.putInCartButtonState(.ready)
                } else if status == "STREAMER_REQUESTED" {
                    strongSelf.putInCartButtonState(.sent)
                } else if status == "REQUESTED" {
                    strongSelf.putInCartButtonState(.sent)
                } else if status == "ACCEPTED" {
                    strongSelf.putInCartButtonState(.accepted)
                    strongSelf.makePutInCartReady()
                } else {
                    strongSelf.putInCartButtonState(.declined)
                    strongSelf.makePutInCartReady()
                }
            })
            .disposed(by: ProfileNetwork.shared.pushRequestDisposeBag)
        
        showUserGroupButton(dialog?.isCoopChat ?? false || !viewModel.usersInGroup.isEmpty)
        
        let window = UIApplication.shared.windows[0]
        let safeFrame = window.safeAreaLayoutGuide.layoutFrame
        viewModel.start()
        print(window.frame.maxY - safeFrame.maxY)
        
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: nil) { [weak self] (_) in
            guard let strongSelf = self else { return }
            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 0.2, execute: {
                strongSelf.viewModel?.loadData()
            })
            strongSelf.viewModel?.start()
        }
        
        NotificationCenter.default.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: nil) { [weak self] (_) in
            guard let strongSelf = self else { return }
            strongSelf.viewModel?.sendTimeStatistic()
        }
    }
    
    func makePutInCartReady() {
        if WidgetVersionManager.shared.isNewWidget {
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                self.putInCartButtonState(.ready)
            }
        }
    }
    
    func clientLeaveAlert() {
        DispatchQueue.main.async {
            AlertViewController.showAlert(
                firstAction: (
                    action: {
                        guard let delegate = UIApplication.shared.delegate as? AppDelegate,
                              let topVC = delegate.window?.topViewController() else { return }
                        if topVC is StreamViewController {
                            self.presentingViewController?.dismiss(animated: true)
                        }
                        self.dismissChatVC()
                    },
                    title: "close".localizedFromJSON,
                    comleteAction: true,
                    style: .destructive
                ),
                title: "clientLeaveSessionTitle".localizedFromJSON,
                text: "clientLeaveSessionSubtitle".localizedFromJSON
            )
        }
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        
        let openPositionHeight = view.frame.height - openPositionView.frame.height
        openPosition = openPositionHeight
        closePosition = UIScreen.main.bounds.height
        
        UIView.animate(withDuration: 0.25) {
            self.closeActionSheetView()
        }
        
        self.preventLoading()
        if isStreamStarted {
            self.viewModel.loadData()
            isStreamStarted = false
        }
        if let id = dialog?._id {
            PushNotificationHandler.shared.setCurrentDialogId(id)
        }
    }
    
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        
        self.viewModel.sendTimeStatistic()
        
        if WidgetVersionManager.shared.isNewWidget {
            NotificationToastController.shared.setCurrentSessionId(0)
        }
        
        NotificationCenter.default.removeObserver(UIResponder.keyboardWillChangeFrameNotification)
        NotificationCenter.default.removeObserver(UIResponder.keyboardWillHideNotification)
        NotificationCenter.default.removeObserver(UIResponder.keyboardWillShowNotification)
        NotificationCenter.default.removeObserver(UIApplication.didBecomeActiveNotification)
    }
    
    deinit {
        PushNotificationHandler.shared.setCurrentDialogId(nil)
        NotificationToastController.shared.setCurrentDialogId(nil)
        print("----CHAT----DEINIT-----")
    }
    
    // MARK: Bottom Sheet
    func openActionSheetView() {
        UIView.animate(withDuration: 0.25) {
            let yComponent = self.openPosition
            self.bottomSheetView.frame = CGRect(x: 0, y: yComponent, width: self.view.frame.width, height: self.bottomSheetView.frame.height)
            UIView.animate(withDuration: 0.25) {
                self.openPositionView.alpha = 1
                self.showBottomSheetShadowOverlay(true)
            }
        }
    }
    
    func closeActionSheetView(duration: CGFloat = 0.25) {
        UIView.animate(withDuration: duration) {
            let yComponent = self.closePosition
            self.bottomSheetView.frame = CGRect(x: 0, y: yComponent, width: self.view.frame.width, height: self.bottomSheetView.frame.height)
            UIView.animate(withDuration: 0.25) {
                self.openPositionView.alpha = 0
                self.showBottomSheetShadowOverlay(false)
            }
        }
    }
    
    @objc func panGesture(_ recognizer: UIPanGestureRecognizer) {
        let translation = recognizer.translation(in: self.bottomSheetView)
        let velocity = recognizer.velocity(in: self.bottomSheetView)
        let y = self.bottomSheetView.frame.minY
        if ( y + translation.y >= openPosition) && (y + translation.y <= closePosition ) {
            self.bottomSheetView.frame = CGRect(x: 0, y: y + translation.y, width: view.frame.width, height: bottomSheetView.frame.height)
            recognizer.setTranslation(CGPoint.zero, in: self.bottomSheetView)
        }
        
        if recognizer.state == .ended {
            UIView.animate(withDuration: 0.25, delay: 0.0, options: [.allowUserInteraction], animations: {
                if  velocity.y >= 0 {
                    self.closeActionSheetView()
                }
            }, completion: nil)
        }
    }
    
    private func generateDeletedCell(message: Message, isOutgoing: Bool, in table: UITableView) -> UITableViewCell {
        if isOutgoing {
            guard let cell = table.dequeueReusableCell(withIdentifier: R.reuseIdentifier.outDeletedId.identifier) as? OutDeletedTableViewCell else {
                return UITableViewCell.init()
            }
            cell.configure(message: message)
            return cell
        } else {
            guard let cell = table.dequeueReusableCell(withIdentifier: R.reuseIdentifier.inDeletedId.identifier) as? InDeletedTableViewCell else {
                return UITableViewCell.init()
            }
            cell.message = message
            if dialog?.isCoopChat ?? false || viewModel.dialogInvitation {
                let name = viewModel.getName(for: message.user)
                guard let user = viewModel.usersInGroup.first(where: { $0.name == name }) else {
                    return .init()
                }
                cell.configure(user: user)
            }
            return cell
        }
    }
    
    // swiftlint:disable cyclomatic_complexity
    private func createCell(with message: Message, from table: UITableView, indexPath: IndexPath, isEndDialog: Bool = false) -> UITableViewCell {
        guard let _dialog = self.dialog else { return UITableViewCell() }
        guard let userId = UserStore.shared.user.value?._id else {
            return UITableViewCell.init()
        }
        if message.user == userId && (message.isDeleted || viewModel.deletedMessagesId.contains(message._id)) {
            return generateDeletedCell(message: message, isOutgoing: true, in: table)
        } else if message.user != userId && (message.isDeleted || viewModel.deletedMessagesId.contains(message._id)) {
            return generateDeletedCell(message: message, isOutgoing: false, in: table)
        }
        if message.user == userId || _dialog.workersHistory.map({ $0.workerId }).contains(message.user) && message.user != _dialog.worker {
            if message.attachment == nil {
                if let highlight = message.highlight, highlight == .appointmentAccepted || highlight == .appointmentCanceled || highlight == .appointmentRejected || highlight == .appointmentRequest {
                    guard let cell = table.dequeueReusableCell(withIdentifier: R.reuseIdentifier.outAppointmentId.identifier, for: indexPath) as? OutAppointmentTableViewCell else {
                        return UITableViewCell.init()
                    }
                    cell.configure(highlight: highlight)
                    return cell
                }
                if let highlight = message.highlight, highlight == .personalDataRequested {
                    guard let cell = table.dequeueReusableCell(withIdentifier: R.reuseIdentifier.outAppointmentId.identifier, for: indexPath) as? OutAppointmentTableViewCell else {
                        return UITableViewCell.init()
                    }
                    cell.configure(highlight: highlight)
                    return cell
                }
                guard let cell = table.dequeueReusableCell(withIdentifier: R.reuseIdentifier.outTextId.identifier, for: indexPath) as? OutTextTableViewCell else {
                    return UITableViewCell.init()
                }
                cell.message = message
                cell.titleLabel.handleURLTap { [weak self] (url) in
                    self?.openLink(url.absoluteString)
                }
                return cell
            } else {
                guard let attachment = message.attachment else {
                    return UITableViewCell.init()
                }
                switch attachment.type {
                case .Audio:
                    guard let cell = table.dequeueReusableCell(withIdentifier: R.reuseIdentifier.outVoiceId.identifier, for: indexPath) as? OutVoiceTableViewCell else {
                        return UITableViewCell.init()
                    }
                    cell.dialog = dialog
                    cell.configure(message: message)
                    return cell
                case .Photo:
                    guard let cell = table.dequeueReusableCell(withIdentifier: R.reuseIdentifier.outPhotoId.identifier, for: indexPath) as? OutPhotoTableViewCell else {
                        return UITableViewCell.init()
                    }
                    cell.tapGesture.rx.event
                        .bind(onNext: { [weak self] _ in
                            guard let strongSelf = self else { return }
                            logEvents(ActionOpenImageAccepted)
                            let images = [LightboxImage(imageURL: cell.message.attachment?.src ?? URL.init(fileURLWithPath: ""), text: "")]
                            let controller = LightboxController(images: images)
                            controller.modalPresentationStyle = .fullScreen
                            controller.dynamicBackground = false
                            LightboxConfig.hideStatusBar = true
                            LightboxConfig.PageIndicator.enabled = false
                            LightboxConfig.CloseButton.enabled = true
                            strongSelf.present(controller, animated: true)
                        })
                        .disposed(by: self.disposeBag)
                    cell.configure(message: message)
                    return cell
                case .Video, .Stream:
                    guard let cell = table.dequeueReusableCell(withIdentifier: R.reuseIdentifier.outVideoId.identifier, for: indexPath) as? OutVideoTableViewCell else {
                        return UITableViewCell.init()
                    }
                    cell.message = message
                    cell.playButton.rx.controlEvent(.touchUpInside)
                        .asDriver()
                        .drive(onNext: { [weak self] _ in
                            guard let strongSelf = self else { return }
                            logEvents(ActionOpenVideoAccepted)
                            strongSelf.openVideo(videoUrl: cell.videoURL, isStream: attachment.type == .Stream)
                        })
                        .disposed(by: self.disposeBag)
                    return cell
                default:
                    return UITableViewCell.init()
                }
            }
        } else {
            if message.attachment == nil {
                if let highlight = message.highlight, highlight == .appointmentAccepted || highlight == .appointmentCanceled || highlight == .appointmentRejected || highlight == .appointmentRequest {
                    guard let cell = table.dequeueReusableCell(withIdentifier: R.reuseIdentifier.inAppointmentId.identifier, for: indexPath) as? InAppointmentTableViewCell else {
                        return UITableViewCell.init()
                    }
                    cell.configure(highlight: highlight)
                    return cell
                } else if message.highlight == .guestJoined {
                    guard let cell = table.dequeueReusableCell(withIdentifier: R.reuseIdentifier.guestJoined.identifier, for: indexPath) as? GuestJoinedTableViewCell else {
                        return .init()
                    }
                    cell.configure(guestName: message.messageText)
                    return cell
                }
                guard let cell = table.dequeueReusableCell(withIdentifier: R.reuseIdentifier.inTextId.identifier, for: indexPath) as? InTextTableViewCell else {
                    return UITableViewCell.init()
                }
                cell.message = message
                //                if WidgetVersionManager.shared.isNewWidget && (dialog?.isCoopChat ?? false) && !viewModel.usersInGroup.isEmpty || viewModel.dialogInvitation {
                //                    let name = viewModel.getName(for: message.user)
                //                    guard let user = viewModel.usersInGroup.first(where: { $0.name == name }) else {
                //                        return .init()
                //                    }
                //                    cell.configure(user: user)
                //                    cell.titleLabel.handleURLTap { [weak self] (url) in
                //                        self?.openLink(url.absoluteString)
                //                    }
                //                    return cell
                //                }
                if dialog?.isCoopChat ?? false || viewModel.dialogInvitation || !viewModel.usersInGroup.isEmpty {
                    let name = viewModel.getName(for: message.user)
                    guard let user = viewModel.usersInGroup.first(where: { $0.name == name }) else {
                        return .init()
                    }
                    cell.configure(user: user)
                }
                cell.titleLabel.handleURLTap { [weak self] (url) in
                    self?.openLink(url.absoluteString)
                }
                return cell
            } else {
                guard let attachment = message.attachment else {
                    return UITableViewCell()
                }
                switch attachment.type {
                case .Audio:
                    guard let cell = table.dequeueReusableCell(withIdentifier: R.reuseIdentifier.inVoiceId.identifier, for: indexPath) as? InVoiceTableViewCell else {
                        return UITableViewCell.init()
                    }
                    cell.dialog = dialog
                    //                    if WidgetVersionManager.shared.isNewWidget && (dialog?.isCoopChat ?? false) && !viewModel.usersInGroup.isEmpty || viewModel.dialogInvitation {
                    //                        let name = viewModel.getName(for: message.user)
                    //                        guard let user = viewModel.usersInGroup.first(where: { $0.name == name }) else {
                    //                            return .init()
                    //                        }
                    //                        cell.configure(user: user)
                    //                    }
                    cell.configure(message: message)
                    if dialog?.isCoopChat ?? false || viewModel.dialogInvitation {
                        let name = viewModel.getName(for: message.user)
                        guard let user = viewModel.usersInGroup.first(where: { $0.name == name }) else {
                            return .init()
                        }
                        cell.configure(user: user)
                    }
                    return cell
                case .Photo:
                    guard let cell = table.dequeueReusableCell(withIdentifier: R.reuseIdentifier.inPhotoId.identifier, for: indexPath) as? InPhotoTableViewCell else {
                        return .init()
                    }
                    cell.message = message
                    cell.tapGesture.rx.event
                        .bind(onNext: { [weak self] _ in
                            guard let strongSelf = self else { return }
                            logEvents(ActionOpenImageAccepted)
                            let images = [LightboxImage(imageURL: cell.message.attachment?.src ?? URL.init(fileURLWithPath: ""), text: "")]
                            let controller = LightboxController(images: images)
                            controller.modalPresentationStyle = .fullScreen
                            controller.dynamicBackground = false
                            LightboxConfig.hideStatusBar = true
                            LightboxConfig.PageIndicator.enabled = false
                            LightboxConfig.CloseButton.enabled = true
                            strongSelf.present(controller, animated: true)
                        })
                        .disposed(by: self.disposeBag)
                    //                    if WidgetVersionManager.shared.isNewWidget && (dialog?.isCoopChat ?? false) && !viewModel.usersInGroup.isEmpty || viewModel.dialogInvitation {
                    //                        let name = viewModel.getName(for: message.user)
                    //                        guard let user = viewModel.usersInGroup.first(where: { $0.name == name }) else {
                    //                            return .init()
                    //                        }
                    //                        cell.configure(user: user)
                    //                    }
                    if dialog?.isCoopChat ?? false || viewModel.dialogInvitation {
                        let name = viewModel.getName(for: message.user)
                        guard let user = viewModel.usersInGroup.first(where: { $0.name == name }) else {
                            return .init()
                        }
                        cell.configure(user: user)
                    }
                    return cell
                default:
                    return UITableViewCell()
                }
            }
        }
    }
    // swiftlint:enable cyclomatic_complexity
    
    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        return 16
    }
    
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        return UIView()
    }
    
    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        return 16
    }
    
    func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        return UIView()
    }
    
    func tableView(_ tableView: UITableView, contextMenuConfigurationForRowAt indexPath: IndexPath, point: CGPoint) -> UIContextMenuConfiguration? {
        let id = "\(indexPath.row)" as NSString
        guard let _dialog = self.dialog else { return nil }
        if let cell = tableView.cellForRow(at: indexPath) as? InTextTableViewCell {
            switch cell.message.highlight {
            case .success, .fail, .streamerRequest, .returned, .accepted:
                return nil
            default:
                return createConfiguration(with: id, at: indexPath, for: cell.titleLabel.text ?? "", requestIsDelete: _dialog.isDeleted,
                                           deleteActionEnabled: cell.message.user == UserStore.shared.user.value?._id)
            }
        }
        if let cell = tableView.cellForRow(at: indexPath) as? OutTextTableViewCell {
            switch cell.message.highlight {
            case .success, .fail, .streamerRequest, .returned, .accepted:
                return nil
            default:
                return createConfiguration(with: id, at: indexPath, for: cell.titleLabel.text ?? "", requestIsDelete: _dialog.isDeleted,
                                           deleteActionEnabled: cell.message.user == UserStore.shared.user.value?._id)
            }
        }
        if let cell = tableView.cellForRow(at: indexPath) as? OutPhotoTableViewCell {
            return createConfiguration(with: id, at: indexPath, for: cell.message.attachment?.src.absoluteString ?? "",
                                       isLinks: true, requestIsDelete: _dialog.isDeleted, deleteActionEnabled: cell.message.user == UserStore.shared.user.value?._id)
        }
        if let cell = tableView.cellForRow(at: indexPath) as? OutVideoTableViewCell {
            return createConfiguration(with: id, at: indexPath, for: cell.message.attachment?.src.absoluteString ?? "",
                                       isLinks: true, requestIsDelete: _dialog.isDeleted, deleteActionEnabled: cell.message.user == UserStore.shared.user.value?._id)
        }
        if let cell = tableView.cellForRow(at: indexPath) as? OutVoiceTableViewCell {
            return createConfiguration(with: id, at: indexPath, for: cell.message.attachment?.src.absoluteString ?? "",
                                       isLinks: true, requestIsDelete: _dialog.isDeleted, deleteActionEnabled: cell.message.user == UserStore.shared.user.value?._id)
        }
        return nil
    }
    
    func tableView(_ tableView: UITableView, previewForHighlightingContextMenuWithConfiguration configuration: UIContextMenuConfiguration) -> UITargetedPreview? {
        guard let id = configuration.identifier as? String, let index = Int(id) else {
            return nil
        }
        let indexPath = IndexPath(row: index, section: 0)
        if let cell = tableView.cellForRow(at: indexPath) as? InTextTableViewCell {
            return UITargetedPreview(view: cell.backView)
        } else if let cell = tableView.cellForRow(at: indexPath) as? OutTextTableViewCell {
            return UITargetedPreview(view: cell.backView)
        } else if let cell = tableView.cellForRow(at: indexPath) as? OutPhotoTableViewCell {
            return UITargetedPreview(view: cell.photoImageView)
        } else if let cell = tableView.cellForRow(at: indexPath) as? OutVideoTableViewCell {
            return UITargetedPreview(view: cell.thumbnailImageView)
        } else if let cell = tableView.cellForRow(at: indexPath) as? OutVoiceTableViewCell {
            return UITargetedPreview(view: cell.backView)
        }
        return nil
    }
    
    private func createConfiguration(with id: NSCopying, at indexPath: IndexPath,
                                     for text: String, isLinks: Bool = false, requestIsDelete: Bool,
                                     deleteActionEnabled: Bool) -> UIContextMenuConfiguration {
        return UIContextMenuConfiguration(identifier: id, previewProvider: nil) { [weak self] _ in
            let copyAction = UIAction(title: isLinks ? "copyLink".localizedFromJSON : "copy".localizedFromJSON) { (_) in
                self?.copyText(text: text)
            }
            copyAction.image = UIImage(systemName: "doc.on.doc.fill")
            var actions = [copyAction]
            
            logEvents(ActionSelectContentAccepted)
            
            if !WidgetVersionManager.shared.isNewWidget {
                if requestIsDelete == false {
                    if deleteActionEnabled {
                        let deleteAction = UIAction(title: "deleteMessageButton".localizedFromJSON) { [weak self] (_) in
                            self?.showDeleteInform(indexPath: indexPath)
                        }
                        deleteAction.image = UIImage(systemName: "trash")
                        actions.append(deleteAction)
                    }
                }
            }
            return UIMenu(title: "", image: nil, identifier: nil, options: .destructive, children: actions)
        }
    }
    
    private func copyText(text: String) {
        let pasteboard = UIPasteboard.general
        pasteboard.string = text
    }
    
    private func showDeleteInform(indexPath: IndexPath) {
        AlertViewController.showAlert(
            firstAction: (
                action: {
                },
                title: "no".localizedFromJSON,
                comleteAction: true,
                style: .normal
            ),
            secondAction: (
                action: {
                    let cell = self.contentTableView.cellForRow(at: indexPath)
                    if let deletable = cell as? Deletable {
                        guard let dialogId = self.dialog?._id else { return }
                        logEvents(ActionMessageDelete)
                        self.viewModel.removeMessage(dialogId, messageId: deletable.message._id)
                    }
                },
                title: "yes".localizedFromJSON,
                style: .destructive
            ),
            title: "deleteMessageTitle".localizedFromJSON,
            text: ""
        )
    }
    
    var isEdited = false
    
    func textViewDidBeginEditing(_ textView: UITextView) {
        isEdited = true
        UIView.animate(withDuration: 0.25) {
            if textView.textColor == R.color.cEBEBF5o60() {
                textView.text = nil
                textView.textColor = UIColor.white
                // Dual purpose, because the first call does not change the color
                textView.tintColor = .systemPink
                textView.tintColor = R.color.cFF2D55()
                self.sendButton.alpha = 1
            }
        }
        self.view.layoutIfNeeded()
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
        
        if text.count > 1 {
            sendButton.isEnabled = numberOfChars > 0 ? true : false
        } else {
            if validate(textView: inputTextView) {
                sendButton.isEnabled = numberOfChars > 0 ? true : false
            } else {
                sendButton.isEnabled = false
            }
        }
        inputTextView.isScrollEnabled = numberOfChars > 200 ? true : false
        return true
    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        isEdited = false
        UIView.animate(withDuration: 0.25) {
            if textView.text.isEmpty {
                textView.text = "message".localizedFromJSON
                textView.textColor = R.color.cEBEBF5o60()
                textView.tintColor = R.color.cFF2D55()
                self.sendButton.alpha = 0
            } else {
                self.sendButton.alpha = 1
            }
        }
        self.view.layoutIfNeeded()
    }
    
    @objc func keyboard(notification: Notification) {
        UIView.animate(withDuration: 0.25) {
            guard let keyboardReact = (notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue else { return }
            if notification.name == UIResponder.keyboardWillShowNotification || notification.name == UIResponder.keyboardWillChangeFrameNotification {
                self.view.frame.origin.y = -keyboardReact.height + 58
                self.scrollToBotom(self.contentTableView)
            } else {
                self.view.frame.origin.y = 0
            }
        }
        self.view.layoutIfNeeded()
    }
    
    func scrollToBotom(_ tableView: UITableView) {
        if tableView.numberOfSections > 0 {
            if tableView.numberOfRows(inSection: 0) > 0 {
                if tableView.numberOfSections > 1 {
                    if tableView.numberOfRows(inSection: 1) > 0 {
                        let lastItemIndex = tableView.numberOfRows(inSection: 1) - 1
                        tableView.scrollToRow(at: IndexPath(item: lastItemIndex, section: 1), at: .bottom, animated: true)
                    }
                } else {
                    let lastItemIndex = tableView.numberOfRows(inSection: 0) - 1
                    tableView.scrollToRow(at: IndexPath(item: lastItemIndex, section: 0), at: .bottom, animated: true)
                }
            }
        }
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == R.segue.chatViewController.userGroup.identifier,
           let userGroupVC = segue.destination as? UserGroupViewController {
            userGroupVC.usersInGroup = viewModel.usersInGroup
        }
    }
}
