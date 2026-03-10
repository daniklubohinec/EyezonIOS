//
//  ProfileViewController.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 15/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

class ProfileViewController: RootViewController {
    
    @IBOutlet weak var pointsCountLabel: UILabel!
    @IBOutlet weak var pointsLabel: UILabel!
    @IBOutlet weak var nameLabel: UILabel!
    @IBOutlet weak var settingsButton: UIButton!
    
    @IBOutlet weak var segmentedControll: UIView!
    
    @IBOutlet weak var historyButton: UIButton!
    @IBOutlet weak var myCouponsButton: UIButton!
    @IBOutlet weak var shopButton: UIButton!
    @IBOutlet weak var currentSegmentView: UIView!
    
    let disposeBag = DisposeBag()
    var viewModel: ProfileViewModel!
    
    public let segmentChanged = PublishSubject<Int>.init()
    private var segments: [UIButton] = []
    
    var currentIndex: Int = 0 {
        didSet {
            setCurrentSegment(currentIndex)
        }
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupInterface()
        
        viewModel = ProfileViewModel()
        
        segmentedControll.layer.shadowRadius = 10
        segmentedControll.layer.shadowOffset = CGSize(width: 0, height: -10)
        segmentedControll.layer.shadowOpacity = 0.25
        segmentedControll.layer.shadowColor = UIColor.black.cgColor
        
        currentSegmentView.frame.size.width = historyButton.frame.width
        
        segments = [historyButton, myCouponsButton, shopButton]
        bindButtons()
        
        viewModel.errors
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.showErrorAlert("connectingError".localizedFromJSON)
            })
            .subscribe()
            .disposed(by: disposeBag)
    }
    
    func setupInterface() {
        pointsLabel.text = "points".localizedFromJSON
        
        historyButton.setTitle("history".localizedFromJSON, for: .normal)
        myCouponsButton.setTitle("myCoupons".localizedFromJSON, for: .normal)
        shopButton.setTitle("shop".localizedFromJSON, for: .normal)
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
        let selectedButton = self.segments[segment]
        selectedButton.setTitleColor(.white, for: .normal)
        segmentChanged.onNext(segment)
        
        for button in self.segments where button != selectedButton {
            button.setTitleColor(R.color.c8E8E93(), for: .normal)
        }
        
        UIView.animate(withDuration: 0.25) {
            guard let current = self.currentSegmentView else { return }
            current.frame = CGRect(x: selectedButton.frame.origin.x, y: current.frame.origin.y, width: current.bounds.width, height: current.bounds.height)
        }
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        UserStore.shared.user
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] user in
                guard let strongSelf = self else { return }
                strongSelf.nameLabel.text = user?.fullName
            })
            .subscribe()
            .disposed(by: disposeBag)
        
                viewModel.repoints
                .subscribe(onNext: { [weak self] repoints in
                    guard let `self` = self else {
                        return
                    }
                    DispatchQueue.main.async {
                        self.pointsCountLabel.text = repoints
                    }
                })
                .disposed(by: disposeBag)
                }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard let profilePageViewController = segue.destination as? ProfilePageViewController else { return }
        profilePageViewController.profileViewController = self
        profilePageViewController.parentVC = self
    }
    
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }
}
