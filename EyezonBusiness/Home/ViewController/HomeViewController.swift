//
//  HomeViewController.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 15/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa
import RxDataSources

class HomeViewController: RootViewController {
    @IBOutlet weak var categoryLabel: UILabel!
    @IBOutlet weak var requestCountLabel: UILabel!
    
    @IBOutlet weak var endDialogsButton: UIButton!
    @IBOutlet weak var cancelSelectButton: UIButton!
    
    @IBOutlet weak var segmentedControll: UIView!
    
    @IBOutlet weak var pendingButton: UIButton!
    @IBOutlet weak var sessionsButton: UIButton!
    @IBOutlet weak var historyButton: UIButton!
    @IBOutlet weak var currentSegmentView: UIView!
    
    let disposeBag = DisposeBag()
    
    let langCode = Locale.current.languageCode
    
    var dialogIdFromPush: String?
    var refreshControl = UIRefreshControl()
    
    public let segmentChanged = PublishSubject<Int>.init()
    private var segments: [UIButton] = []
    var selectedIndex: Int = 0
    var currentIndex: Int = 0 {
        didSet {
            setCurrentSegment(currentIndex)
        }
    }
    var endDialogsImpl: (() -> Void)?
    var cancelSelectingImpl: (() -> Void)?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupInterface()
        
        if langCode == "ar" {
            currentSegmentView.frame.size.width = sessionsButton.frame.width
            currentSegmentView.frame.origin.x = sessionsButton.frame.origin.x
        } else {
            currentSegmentView.frame.size.width = pendingButton.frame.width
        }
        
        segments = [pendingButton, sessionsButton]
        if WidgetVersionManager.shared.isNewWidget {
            ProfileNetwork.shared.updateLocale()
        }
        bindButtons()
    }
    
    func setupInterface() {
        categoryLabel.text = "myRequests".localizedFromJSON
        pendingButton.setTitle("incomingRequests".localizedFromJSON, for: .normal)
        sessionsButton.setTitle("activeRequests".localizedFromJSON, for: .normal)
        endDialogsButton.setTitle("end".localizedFromJSON, for: .normal)
    }
    
    private func bindButtons() {
        Observable
            .from(segments)
            .map { self.combineTapAndReference($0) }
            .merge()
            .subscribe(onNext: { [weak self] button in
                guard let strongSelf = self else { return }
                strongSelf.setCurrentSegment(strongSelf.segments.firstIndex(of: button.1) ?? 0)
            })
            .disposed(by: disposeBag)
    }
    
    func combineTapAndReference(_ button: UIButton) -> Observable<(Void, UIButton)> {
        return Observable.combineLatest(button.rx.tap, Observable.just(button))
    }
    
    // Segment button animation
    public func setCurrentSegment(_ segment: Int) {
        selectedIndex = segment
        let selectedButton = self.segments[segment]
        selectedButton.setTitleColor(.white, for: .normal)
        segmentChanged.onNext(segment)
        
        for button in self.segments where button != selectedButton {
            button.setTitleColor(R.color.c9F9F9F(), for: .normal)
        }
        
        if requestCountLabel.text == "0" {
            requestCountLabel.isHidden = true
        } else {
            requestCountLabel.isHidden = segment == 0 ? false : true
        }
        
        UIView.animate(withDuration: 0.25) {
            guard let current = self.currentSegmentView else { return }
            current.frame = CGRect(x: selectedButton.frame.origin.x, y: current.frame.origin.y, width: current.bounds.width, height: current.bounds.height)
        }
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard let homePageViewController = segue.destination as? HomePageViewController else { return }
        homePageViewController.homeViewController = self
        homePageViewController.parentVC = self
    }
    
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }
    
    func changeSegment(index: Int) {
        setCurrentSegment(index)
    }
    
    func setSelectingState(_ value: Bool) {
        categoryLabel.isHidden = value
        segmentedControll.isUserInteractionEnabled = !value
        
        endDialogsButton.isHidden = !value
        cancelSelectButton.isHidden = !value
        segmentedControll.isUserInteractionEnabled = !value
    }
    
    func changeSelectedCount(_ count: Int) {
        let text = count == 0 ? "     " : "     \(count)"
        cancelSelectButton.setTitle(text, for: .normal)
    }
    
    @IBAction func cancelSelecting() {
        cancelSelectingImpl?()
    }
    
    @IBAction func endDialogs() {
        logEvents(ActionDialogsDelete)
        endDialogsImpl?()
    }
}

extension HomeViewController: SwitchStateProtocol {
    func stateChanged() {
        cancelSelectingImpl?()
    }
}
