//
//  StreamViewController.swift
//  EyezonBusiness
//
//  Created by Pavel Kuhayeu on 9/10/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa
import RxDataSources
import RxKeyboard
import ReplayKit
import Vision
import Lottie

// swiftlint:disable type_body_length function_body_length
class StreamViewController: UIViewController, UIScrollViewDelegate, UITableViewDelegate, UITableViewDataSource {
    @IBOutlet weak var bottomSheetButtonsShape: UIView!
    
    @IBOutlet weak var shadowButton: UIButton!
    
    @IBOutlet weak var streamContainerView: UIView!
    
    @IBOutlet weak var streamPreviewContainer: UIView!
    lazy var streamPreview: RTCMTLVideoView = {
        let view = RTCMTLVideoView()
        view.contentMode = .scaleAspectFit
        return view
    }()
    lazy var organizatorPreview: RTCMTLVideoView = {
        let view = RTCMTLVideoView()
        view.contentMode = .scaleAspectFit
        return view
    }()
    lazy var organizatorViewButton: UIButton = {
        let button = UIButton()
        button.setTitle(nil, for: .normal)
        button.addTarget(self, action: #selector(changeStreamViews), for: .touchUpInside)
        return button
    }()
    @IBOutlet weak var streamPreviewHeightConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var drawView: DrawView!
    
    @IBOutlet weak var screenSharingInProgressView: UIView! {
        didSet {
            screenSharingInProgressView.isHidden = true
        }
    }
    
    @IBOutlet weak var screenSharingItemsView: UIView! {
        didSet {
            screenSharingItemsView.isHidden = true
        }
    }
    @IBOutlet weak var screenSharingInProgressLabel: UILabel!
    
    @IBOutlet weak var endScreenSharingView: UIView! {
        didSet {
            if WidgetVersionManager.shared.isNewWidget {
                return
            }
            let pickerView = RPSystemBroadcastPickerView(
                frame: CGRect(
                    origin: .zero,
                    size: CGSize(width: 44.0, height: 44.0)
                )
            )
            pickerView.showsMicrophoneButton = false
            pickerView.preferredExtension = "com.eyezon.dev.EyezonBusiness.EyezonScreenShare"
            if let button = pickerView.subviews.first as? UIButton {
                button.setTitleColor(.white, for: .normal)
                button.setTitle("end".localizedFromJSON, for: .normal)
                button.setImage(nil, for: .normal)
            }
            pickerView.backgroundColor = R.color.c787880o24()
            endScreenSharingView.addSubview(pickerView)
            pickerView.pin(to: endScreenSharingView)
            pickerView.frame = endScreenSharingView.bounds
            pickerView.layer.cornerRadius = 8.0
        }
    }
    
    @IBOutlet weak var streamDurationLabel: UILabel!
    
    @IBOutlet weak var closeButton: UIButton!
    @IBOutlet weak var switchCameraButton: UIButton!
    @IBOutlet weak var flashlightButton: UIButton!
    
    @IBOutlet weak var screenCaptureContainerView: UIView! {
        didSet {
            screenCaptureContainerView.isHidden = WidgetVersionManager.shared.isNewWidget
        }
    }
    
    @IBOutlet weak var screenCaptureContainerWidthConstraint: NSLayoutConstraint! {
        didSet {
            if WidgetVersionManager.shared.isNewWidget {
                screenCaptureContainerWidthConstraint.constant = 0.0
            }
        }
    }
    
    lazy var screenCapturePickerView: RPSystemBroadcastPickerView = {
        let pickerView = RPSystemBroadcastPickerView(
            frame: CGRect(
                origin: .zero,
                size: CGSize(width: 44.0, height: 44.0)
            )
        )
        pickerView.showsMicrophoneButton = false
        pickerView.preferredExtension = "com.eyezon.dev.EyezonBusiness.EyezonScreenShare"
        if let button = pickerView.subviews.first as? UIButton {
            button.frame.size = CGSize(width: 44.0, height: 44.0)
            button.frame.origin = .zero
            button.setImage(R.image.whiteScreenRecording(), for: .normal)
        }
        return pickerView
    }()
    
    @IBOutlet weak var streamTableView: UITableView!
    @IBOutlet weak var streamTableViewBottomConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var onFlowConnetcionHintBackView: UIView!
    @IBOutlet weak var onFlowConnectionTitleLabel: UILabel!
    @IBOutlet weak var onFlowConnectionCloseButton: UIButton!
    
    @IBOutlet weak var viewersConnectionHintTitleLabel: UILabel!
    @IBOutlet weak var viewersConnectionHintBackView: UIView!
    @IBOutlet weak var viewersConnectionHintCloseButton: UIButton!
    
    @IBOutlet weak var userVoiceBackView: UIView!
    @IBOutlet weak var userVoiceNameLabel: UILabel!
    @IBOutlet weak var dotMarkerImageView: UIImageView!
    
    lazy var dotView: LottieAnimationView = {
        let url = R.file.dotJson()!
        let data = try? Data(contentsOf: url)
        let animation = try? LottieAnimation.from(data: data!)
        let view = LottieAnimationView(animation: animation)
        view.loopMode = .loop
        view.contentMode = .center
        view.play()
        view.alpha = 0.0
        return view
    }()
    
    // bottom sheet outlets
    @IBOutlet weak var bottomSheetView: UIView!
    @IBOutlet weak var bottomSheetBottomConstraint: NSLayoutConstraint!
    @IBOutlet weak var closePositionContainer: UIView!
    @IBOutlet weak var openPositionContainer: UIView!
    
    @IBOutlet weak var productDescription: UILabel!
    @IBOutlet weak var productDescriptionBottomConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var productTitle: UILabel!
    @IBOutlet weak var productDescriptionHint: UILabel!
    
    @IBOutlet weak var putIncartStackViewTopConstraint: NSLayoutConstraint!
    @IBOutlet weak var putIncartStackViewBottomConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var putInCartButton: UIButton!
    @IBOutlet weak var putInCartContainer: UIView!
    
    @IBOutlet weak var barcodeButton: UIButton!
    @IBOutlet weak var barcodeButtonLeadingConstraint: NSLayoutConstraint!
    @IBOutlet weak var barcodeButtonWidthConstraint: NSLayoutConstraint! {
        didSet {
            if WidgetVersionManager.shared.isNewWidget {
                barcodeButtonWidthConstraint.constant = 0
                barcodeButtonLeadingConstraint.constant = 0
            }
        }
    }
    
    @IBOutlet weak var scanBackView: UIView!
    @IBOutlet weak var scanImageView: UIImageView!
    @IBOutlet weak var scanButton: UIButton!
    @IBOutlet weak var closeScanButton: UIButton!
    lazy var scaningLabel: UILabel = {
        let label = UILabel()
        label.text = "scaning".localizedFromJSON
        label.font = R.font.montserratSemiBold(size: 17.0)
        label.textAlignment = .center
        label.textColor = .white
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    lazy var scanLoaderView: UIView = {
        let view = UIView()
        view.backgroundColor = R.color.c000000o60()
        let loader = UIActivityIndicatorView()
        loader.style = .medium
        view.addSubview(loader)
        loader.pin(to: view)
        loader.startAnimating()
        view.addSubview(scaningLabel)
        return view
    }()
    
    @IBOutlet weak var videoRequestButton: UIButton!
    @IBOutlet weak var videoRequestContainer: UIView!
    @IBOutlet weak var videoRequestContainerHeightConstraint: NSLayoutConstraint!
    @IBOutlet weak var videoRequestContainerBottomConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var personalDataRequestButton: UIButton!
    @IBOutlet weak var personalDataRequestContainer: UIView!
    @IBOutlet weak var personalDataContainerHeightConstraint: NSLayoutConstraint!
    @IBOutlet weak var personalDataContainerBottomConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var clientVideoContainer: UIView!
    @IBOutlet weak var clientVideoView: RTCMTLVideoView!
    @IBOutlet weak var endClientVideoButton: UIButton!
    
    @IBOutlet weak var bottomSheetSeperatorLineView: UIView!
    
    @IBOutlet weak var bottomSheetUserGroupLabel: UILabel! {
        didSet {
            bottomSheetUserGroupLabel.text = "viewersHint".localizedFromJSON
        }
    }
    
    @IBOutlet weak var userGroupTableView: UITableView!
    @IBOutlet weak var userGroupTableViewHeightConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var userGroupBackView: UIView!
    @IBOutlet weak var userGroupCountLabel: UILabel!
    @IBOutlet weak var skuDescriptionView: UIView! {
        didSet {
            skuDescriptionView.isHidden = !WidgetVersionManager.shared.isNewWidget
        }
    }
    @IBOutlet weak var skuDescriptionTitle: UILabel! {
        didSet {
            skuDescriptionTitle.text = "skuDescriptionTitle".localizedFromJSON
        }
    }
    @IBOutlet weak var skuDescriptionInfo: UILabel! {
        didSet {
            skuDescriptionInfo.text = "skuDescriptionInfo".localizedFromJSON
        }
    }
    @IBOutlet weak var addSkuView: UIView! {
        didSet {
            addSkuView.isHidden = !WidgetVersionManager.shared.isNewWidget
        }
    }
    @IBOutlet weak var addSkuButton: UIButton! {
        didSet {
            addSkuButton.setTitle("addSkuButton".localizedFromJSON, for: .normal)
        }
    }
    @IBOutlet weak var cartStatusView: UIView! {
        didSet {
            cartStatusView.backgroundColor = .white
            cartStatusView.isHidden = true
        }
    }
    @IBOutlet weak var cartStatusText: UILabel! {
        didSet {
            cartStatusText.font = R.font.montserratRegular(size: 12.0)
        }
    }
    @IBOutlet weak var cartStatusImage: UIImageView!
    @IBOutlet weak var cartStatusCloseButton: UIButton!
    
    //
    // On start outlets
    @IBOutlet weak var loaderIndicatorView: UIActivityIndicatorView!
    
    @IBOutlet weak var startStreamView: UIView!
    @IBOutlet weak var startStreamTimerLabel: UILabel!
    @IBOutlet weak var startStreamHintLabel: UILabel!
    @IBOutlet weak var startStreamTitleLabel: UILabel!
    @IBOutlet weak var startStreamSubtitleLabel: UILabel!
    
    @IBOutlet weak var startStreamBlurView: UIVisualEffectView!
    @IBOutlet weak var badConnectionStartView: UIView!
    @IBOutlet weak var badConnectionStartTitleLabel: UILabel!
    @IBOutlet weak var badConnectionStartSubtitleLabel: UILabel!
    
    @IBOutlet weak var closeOnFlowButton: UIButton!
    @IBOutlet weak var startWithBadConnectionButton: UIButton!
    @IBOutlet weak var closeBadConnectionButton: UIButton!
    
    @IBOutlet weak var noConnectionStartView: UIView!
    @IBOutlet weak var noConnectionStartTitleLabel: UILabel!
    @IBOutlet weak var noConnectionStartSubtitleLabel: UILabel!
    @IBOutlet weak var noConnectionCloseButton: UIButton!
    
    @IBOutlet weak var chatBackView: UIView!
    
    var connected = false
    let disposeBag = DisposeBag()
    
    var dataSource: RxTableViewSectionedReloadDataSourceWithReloadSignal<AnimatableSectionModel<String, StreamMessageCellModel>>!
    
    var viewModel: StreamViewModel!
    weak var chatViewController: ChatViewController?
    
    var sendStartedEvent = false
    var isCameraSwitched = false
    
    var dialog: Dialog?
    
    var durationTimer: Timer?
    var isBadConnection = false
    var isNoConnection = false
    
    var openPosition: CGFloat = 0
    var closePosition: CGFloat = 0
    var bottomSafeAreaHeight: CGFloat = 0
    var currentState: VideoRequestState = .ready
    var streamViewsPositionChanged = false
    lazy var barcodeDetectionRequest: VNDetectBarcodesRequest = {
        let request = VNDetectBarcodesRequest { [weak self] request, error in
            guard error == nil, let observations = request.results as? [VNBarcodeObservation] else {
                print("Error in detecting - \(String(describing: error?.localizedDescription))")
                return
            }
            var detectedStrings = observations.compactMap { $0.payloadStringValue }.reduce([String]()) { result, element in
                var result = result
                if !result.contains(element) {
                    result.append(element)
                }
                return result
            }
            DispatchQueue.main.async {
                self?.scanLoaderView.removeFromSuperview()
            }
            if detectedStrings.count == 1, let code = detectedStrings.first {
                self?.viewModel.setDetectedBarcode(code)
                DispatchQueue.main.async {
                    self?.showPutInCartInform()
                }
                print("Recognized Barcode: \(code)")
            } else if detectedStrings.isEmpty {
                DispatchQueue.main.async {
                    self?.barcodeDidNotRecognize()
                }
            }
        }
        request.revision = 2
        return request
    }()
    var addOtherSkuTapped = false
    
    var userTableViewTableViewHeight: CGFloat = 0
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        let gesture = UIPanGestureRecognizer.init(target: self, action: #selector(self.panGesture))
        bottomSheetView.addGestureRecognizer(gesture)
        
        screenCaptureContainerView.addSubview(screenCapturePickerView)
        screenCapturePickerView.pin(to: screenCaptureContainerView)
        
        guard let _dialog = dialog else { return }
        viewModel = StreamViewModel(streamPreview, _dialog, drawView: drawView, clientPreview: organizatorPreview)
        
        dataSource = RxTableViewSectionedReloadDataSourceWithReloadSignal<AnimatableSectionModel<String, StreamMessageCellModel>>(configureCell: { [weak self] (_, table, _, item) -> UITableViewCell in
            guard let strongSelf = self else { return UITableViewCell() }
            switch item {
            case .TextMessage(let message):
                let senderName = strongSelf.viewModel.getName(for: message.user)
                return strongSelf.createMessageCell(with: message, and: senderName, from: table)
            case .UserEnteredStream(let message):
                return strongSelf.createUserStreamCell(with: message, from: table)
            case .UserLeavedStream(let message):
                return strongSelf.createUserStreamCell(with: message, from: table)
            }
        }, canEditRowAtIndexPath: { _, _ in
            return false
        })
        
        dataSource.animationConfiguration = AnimationConfiguration(insertAnimation: .bottom,
                                                                   reloadAnimation: .fade,
                                                                   deleteAnimation: .fade)
        
        streamTableView.rx.setDelegate(self)
            .disposed(by: disposeBag)
        
        dataSource.dataReloaded.emit(onNext: { [weak self] in
            guard let strongSelf = self else { return }
            if strongSelf.streamTableView.numberOfSections > 0 {
                let numRows = strongSelf.streamTableView.numberOfRows(inSection: 0)
                var contentInsetTop = strongSelf.streamTableView.bounds.size.height
                for i in 0..<numRows {
                    let rowRect = strongSelf.streamTableView.rectForRow(at: IndexPath(item: i, section: 0))
                    contentInsetTop -= rowRect.size.height
                    if contentInsetTop <= 0 {
                        contentInsetTop = 0
                    }
                }
                strongSelf.streamTableView.contentInset = UIEdgeInsets(top: contentInsetTop, left: 0, bottom: 0, right: 0)
                
                if strongSelf.streamTableView.numberOfRows(inSection: 0) > 0 {
                    let lastItemIndex = strongSelf.streamTableView.numberOfRows(inSection: 0) - 1
                    strongSelf.streamTableView.scrollToRow(at: IndexPath(item: lastItemIndex, section: 0), at: .bottom, animated: true)
                }
            }
        }).disposed(by: disposeBag)
        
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
            .disposed(by: disposeBag)
        
        viewModel.personalDataRequestAvailable
            .asObservable()
            .observe(on: MainScheduler.asyncInstance)
            .subscribe(onNext: { [weak self] available in
                var personalDataAllowed = false
                if let dialog = self?.dialog, let form = dialog.personalDataForm {
                    personalDataAllowed = !form.isEmpty && available
                }
                self?.personalDataRequestIsAvailable(personalDataAllowed)
            })
            .disposed(by: disposeBag)
        
        userGroupTableView.delegate = self
        userGroupTableView.dataSource = self
        userGroupTableView.tableFooterView = UIView()
        
        setupInterface()
        bindOnStartButtons()
        bindOnFlowButtons()
        bindVideRequestButton()
        bindPersonalDataRequestButton()
        setupStreamSession()
        setupTrasparency(streamTableView)
        notifivationObserver()
    }
    
    func notifivationObserver() {
        NotificationCenter.default.addObserver(
            forName: UIScreen.capturedDidChangeNotification,
            object: UIScreen.main,
            queue: .main) { [weak self] _ in
                guard let strongSelf = self else { return }
                let isCaptured = UIScreen.main.isCaptured
                strongSelf.screenSharingInProgressView.isHidden = !isCaptured
                strongSelf.screenSharingItemsView.isHidden = !isCaptured
                if isCaptured {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        strongSelf.viewModel.startStreamAudio()
                    }
                } else {
                    strongSelf.viewModel.stopStreamAudio()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        strongSelf.viewModel.loadData()
                    }
                }
                if WidgetVersionManager.shared.isNewWidget {
                    guard let putInCartEnabled = strongSelf.dialog?.putInCartEnabled else { return }
                    if putInCartEnabled {
                        strongSelf.barcodeIsAvailable(!isCaptured)
                    }
                } else {
                    guard let canPutInCart = strongSelf.dialog?.canPutInCart else { return }
                    if canPutInCart {
                        strongSelf.barcodeIsAvailable(!isCaptured)
                    }
                }
            }
    }
    
    func makePutInCartReady() {
        if WidgetVersionManager.shared.isNewWidget {
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                self.putInCartButtonState(.ready)
            }
        }
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        
        guard let _dialog = dialog else { return }
        
        let window = UIApplication.shared.windows[0]
        let safeFrame = window.safeAreaLayoutGuide.layoutFrame
        bottomSafeAreaHeight = window.frame.maxY - safeFrame.maxY
        
        showUserGroupInterface(_dialog.isCoopChat || !viewModel.usersInGroup.isEmpty)
        
        if _dialog.isCoopChat || !viewModel.usersInGroup.isEmpty {
            let userTableViewDistanceHeight = (closePositionContainer.frame.height + bottomSheetButtonsShape.frame.height + productDescription.frame.height + productDescriptionHint.frame.height + bottomSafeAreaHeight + 16)
            userTableViewTableViewHeight = view.frame.height - userTableViewDistanceHeight
        } else {
            userTableViewTableViewHeight = 0
        }
        userGroupTableViewHeightConstraint.constant = userTableViewTableViewHeight
        
        let openPositionHeight = view.frame.height - openPositionContainer.frame.height - userTableViewTableViewHeight + bottomSafeAreaHeight
        openPosition = openPositionHeight
        
        bottomSheetBottomConstraint.constant = bottomSheetButtonsShape.frame.height + userTableViewTableViewHeight + 26
        closePosition = UIScreen.main.bounds.height - closePositionContainer.frame.height - bottomSafeAreaHeight
        
        UIView.animate(withDuration: 0.25) {
            self.closeActionSheetView()
        }
        
        if streamPreview.superview == nil {
            streamPreviewContainer.addSubview(streamPreview)
            streamPreview.pin(to: streamPreviewContainer)
        }
        if organizatorPreview.superview == nil {
            organizatorPreview.alpha = 0.0
            streamPreviewContainer.addSubview(organizatorPreview)
            organizatorPreview.pin(to: streamContainerView)
        }
        if !connected {
            viewModel.connect { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.viewModel.startBitrateTimer(initial: true)
                strongSelf.publishStream()
                strongSelf.loaderIndicatorView.stopAnimating()
                strongSelf.connectionStatusOnStart(.goodConnection)
                strongSelf.startTimer()
                strongSelf.connected = true
            }
        }
    }
    
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        UIApplication.shared.isIdleTimerDisabled = false
        viewModel.stopSubtitles()
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        print("----STREAM----DEINIT-----")
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.usersInGroup.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: R.reuseIdentifier.userGroupStreamID.identifier, for: indexPath) as? UserGroupStreamTableViewCell,
              let user = viewModel.usersInGroup[safe: indexPath.row] else {
            return UITableViewCell.init()
        }
        cell.configure(userInGroup: user)
        return cell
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
                } else {
                    self.openActionSheetView()
                }
            }, completion: nil)
        }
    }
    
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }
    
    func setupStreamSession() {
        viewModel.messages
            .observe(on: MainScheduler.asyncInstance)
            .bind(to: streamTableView.rx.items(dataSource: dataSource))
            .disposed(by: disposeBag)
        
        viewModel.streams
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] stream in
                guard let strongSelf = self else { return }
                switch stream.streamStatus {
                case .fpwcsStreamStatusPublishing:
                    strongSelf.viewModel.startBitrateTimer()
                case .fpwcsStreamStatusUnpublished:
                    strongSelf.onStreamUnpublished()
                    strongSelf.viewModel.onStreamUnpublishedOrFailed(closing: true)
                    strongSelf.isNoConnection = true
                case .fpwcsStreamStatusFailed:
                    strongSelf.onStreamFailed()
                    strongSelf.viewModel.onStreamUnpublishedOrFailed()
                    strongSelf.isNoConnection = true
                default:
                    return
                }
            })
            .subscribe()
            .disposed(by: disposeBag)
        
        viewModel.session
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] session in
                guard let strongSelf = self else { return }
                switch session.sessionStatus {
                case .fpwcsSessionStatusEstablished:
                    strongSelf.viewModel.onSessionEstablished()
                case .fpwcsSessionStatusDisconnected, .fpwcsSessionStatusFailed:
                    strongSelf.viewModel.onStreamUnpublishedOrFailed()
                default:
                    return
                }
            })
            .subscribe()
            .disposed(by: disposeBag)
        
                viewModel.bitrate
                .observe(on: MainScheduler.asyncInstance)
                .subscribe { [weak self] (bitrate) in
                    guard let tuple = bitrate, let strongSelf = self else { return }
                    
                    DispatchQueue.main.async {
                        if strongSelf.viewModel.badConnectionCount == 3 {
                            strongSelf.сonnectionStatusOnFlow(strongSelf.viewModel.isBadQuality ? .badConnection : .goodConnection)
                        } else {
                            strongSelf.сonnectionStatusOnFlow(.goodConnection)
                        }
                    }
                    
                    if tuple.bitrate.videoRate <= 0, tuple.isTimer == false {
                        // 0 bitrate at start
                        strongSelf.isNoConnection = true
                    } else if tuple.bitrate.videoRate < MIN_BITRATE, tuple.isTimer == false {
                        // low bitrate at start
                        strongSelf.isBadConnection = true
                    }
                } onError: { _ in }
            .disposed(by: disposeBag)
        
        viewModel.streamMayStart
            .observe(on: MainScheduler.asyncInstance)
            .subscribe { [weak self] (mayStart) in
                guard let mayStart = mayStart, let strongSelf = self else { return  }
                DispatchQueue.main.async {
                    if mayStart {
                        strongSelf.isBadConnection = false
                        strongSelf.viewModel.publishStreamManual()
                    } else {
                        strongSelf.isBadConnection = true
                    }
                }
            } onError: { (_) in }
            .disposed(by: disposeBag)
    }
    
    private func startTimer() {
        var count = 5
        startStreamTimerLabel.text = "\(count)"
        UIView.animate(withDuration: 0.25) {
            Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] timer in
                guard let strongSelf = self else { return }
                DispatchQueue.main.async {
                    strongSelf.startStreamTimerLabel.text = "\(count)"
                    count -= 1
                    if count < 0 {
                        if strongSelf.isNoConnection == true {
                            strongSelf.connectionStatusOnStart(.noConnection)
                        } else {
                            if strongSelf.isBadConnection == true {
                                strongSelf.connectionStatusOnStart(.badConnection)
                            } else {
                                strongSelf.showBlurViewOnStart(false)
                                strongSelf.startStreamTimer()
                            }
                        }
                        timer.invalidate()
                    }
                }
            }
        }
    }
    
    func startStreamTimer() {
        let startDate = Date()
        self.durationTimer = Timer.scheduledTimer(withTimeInterval: 0, repeats: true) { [weak self] (_) in
            guard let strongSelf = self else { return }
            let components = Calendar.current.dateComponents([.hour, .minute, .second], from: startDate, to: Date())
            DispatchQueue.main.async {
                if let seconds = components.second, let minutes = components.minute, let hours = components.hour {
                    strongSelf.streamDurationLabel.text = strongSelf.formattingTime(seconds: seconds, minutes: minutes, hours: hours)
                }
            }
        }
    }
    
    private func formattingTime(seconds: Int, minutes: Int, hours: Int) -> String {
        var resultString = ""
        if seconds < 10 && minutes == 0 {
            resultString.append("0:0\(seconds)")
        } else {
            if seconds < 10 {
                resultString.append("\(minutes):0\(seconds)")
            } else {
                resultString.append("\(minutes):\(seconds)")
            }
        }
        if hours > 0 {
            resultString.insert(contentsOf: "\(hours):", at: resultString.startIndex)
        }
        return resultString
    }
    
    func publishStream() {
        viewModel.streams
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] stream in
                guard let strongSelf = self else { return }
                switch stream.streamStatus {
                case .fpwcsStreamStatusPublishing:
                    logEvents(ActionSendStream)
                    strongSelf.viewModel.onStreamPublishing(stream: stream.fpwcsStream)
                case .fpwcsStreamStatusUnpublished:
                    strongSelf.сonnectionStatusOnFlow(.noConnection)
                case .fpwcsStreamStatusFailed:
                    strongSelf.сonnectionStatusOnFlow(.noConnection)
                default:
                    return
                }
            })
            .subscribe()
            .disposed(by: disposeBag)
    }
    
    func onPublishing(stream: FPWCSApi2Stream!, dialogId: String) {
        takeScreenshot()
            .flatMap { image -> Single<URL> in
                FileUploader.shared.uploadPhoto(image.resizeImage(targetSize: CGSize(width: 1280, height: 960)), dialogId: dialogId)
            }
            .observe(on: MainScheduler.asyncInstance)
            .do(onSuccess: { [weak self] in
                guard let strongSelf = self else {  return }
                guard let streamName = stream.getName() else {  return }
                guard let safeDialog = strongSelf.dialog else { return }
                
                let recordsUrl = safeDialog.trimdPublishingUrl().isEmpty ? publishingStreamURL : safeDialog.trimdPublishingUrl()
                guard let url = URL(string: "\(recordsUrl)/client/records/\(streamName).mp4") else { return }
                
                strongSelf.viewModel.streamStarted()
                
                strongSelf.sendMessage(messageText: "", attachment: strongSelf.createAttachment(type: .Stream, src: url, thumbnail: $0))
            })
            .do(onError: { error in
                self.showErrorAlert(error.localizedDescription)
            })
            .subscribe()
            .disposed(by: self.disposeBag)
    }
    
    func onStreamUnpublished() {
        FPWCSApi2.releaseLocalMedia(streamPreview)
        FPWCSApi2.releaseLocalMedia(organizatorPreview)
        guard let dialogId = dialog?._id else {  return }
        if sendStartedEvent {
            if WidgetVersionManager.shared.isNewWidget {
                if let sessionId = dialog?.id, let streamId = viewModel.currentStreamId {
                    Socket.shared.emitNew(
                        payload: StreamFinishPayload(
                            streamId: streamId,
                            sessionId: sessionId
                        ),
                        completion: { }
                    )
                }
            } else {
                Socket.shared.emit(event: StreamFinishedEvent(dialogId: dialogId))
            }
        }
    }
    
    func onStreamFailed() {
        FPWCSApi2.releaseLocalMedia(streamPreview)
    }
    
    private func sessionFailed(session: FPWCSApi2Session) {
        session.disconnect()
    }
    
    func takeScreenshot() -> Single<UIImage> {
        return Single<UIImage>.create { [weak self] single in
            guard let strongSelf = self else {
                single(.failure(ScreenshotError.screenshotError("ViewController is nil")))
                return Disposables.create()
            }
            UIGraphicsBeginImageContextWithOptions(strongSelf.streamPreview.bounds.size, strongSelf.streamPreview.isOpaque, 0.0)
            strongSelf.streamPreview.drawHierarchy(in: strongSelf.streamPreview.bounds, afterScreenUpdates: false)
            let snapshotImageFromMyView = UIGraphicsGetImageFromCurrentImageContext()
            UIGraphicsEndImageContext()
            if let image = snapshotImageFromMyView {
                single(.success(image))
                return Disposables.create()
            } else {
                single(.failure(ScreenshotError.screenshotError("Screenshot nil")))
                return Disposables.create()
            }
        }
    }
    
    @objc func changeStreamViews() {
        if !streamViewsPositionChanged {
            streamViewsPositionChanged = true
            
            // Changing our stream view from little to big one
            streamPreview.removeFromSuperview()
            streamPreviewContainer.addSubview(streamPreview)
            streamPreview.pin(to: streamContainerView)
            
            // Changing client stream from bit to little one
            organizatorPreview.removeFromSuperview()
            clientVideoView.addSubview(organizatorPreview)
            organizatorPreview.pin(to: clientVideoView)
            clientVideoView.addSubview(organizatorViewButton)
            organizatorViewButton.pin(to: clientVideoView)
        } else {
            streamViewsPositionChanged = false
            
            // Changing our stream from big to little one
            streamPreview.removeFromSuperview()
            clientVideoView.addSubview(streamPreview)
            clientVideoView.addSubview(organizatorViewButton)
            streamPreview.pin(to: clientVideoView)
            organizatorViewButton.pin(to: clientVideoView)
            
            // Changing client stream from little to big one
            organizatorPreview.removeFromSuperview()
            streamPreviewContainer.addSubview(organizatorPreview)
            organizatorPreview.pin(to: streamContainerView)
        }
    }
}
