//
//  HomePageViewController.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 16.05.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

class HomePageViewController: UIPageViewController, UIPageViewControllerDelegate, UIPageViewControllerDataSource, UIScrollViewDelegate {
    
    let disposeBag = DisposeBag()
    
    weak var homeViewController: HomeViewController?
    var viewControllerIndex: Int!
    weak var parentVC: UIViewController?
    private var previousIndex = 0
    
    let langCode = Locale.current.languageCode
    
    lazy var orderedViewControllers: [UIViewController?] = {
        return [
            R.storyboard.home.activeViewController(),
            R.storyboard.home.acceptedViewController()
        ]
    }()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.dataSource = self
        self.delegate = self
        
        if let scrollView = (view.subviews.filter { $0 is UIScrollView }.first) as? UIScrollView {
            scrollView.delegate = self
        }
        if let vc = orderedViewControllers[0] {
            setViewControllers([vc], direction: .forward, animated: true, completion: nil)
        }
        
        homeViewController?.segmentChanged
            .asDriver(onErrorJustReturn: 0)
            .drive(onNext: { [weak self] value in
                guard let strongSelf = self else { return }
                if strongSelf.previousIndex == 2, value <= 1, let vc = strongSelf.orderedViewControllers[value] {
                    if strongSelf.langCode == "ar" {
                        strongSelf.setViewControllers([vc], direction: .forward, animated: true, completion: nil)
                    } else {
                        strongSelf.setViewControllers([vc], direction: .reverse, animated: true, completion: nil)
                    }
                } else if let vc = strongSelf.orderedViewControllers[value] {
                    if strongSelf.langCode == "ar" {
                        strongSelf.setViewControllers([vc], direction: value == 0 ? .forward : .reverse, animated: true, completion: nil)
                    } else {
                        strongSelf.setViewControllers([vc], direction: value == 0 ? .reverse : .forward, animated: true, completion: nil)
                    }
                }
                strongSelf.previousIndex = value
            })
            .disposed(by: disposeBag)
    }
    
    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        // Dispose of any resources that can be recreated.
    }
    
    func pageViewController(_ pageViewController: UIPageViewController, didFinishAnimating finished: Bool, previousViewControllers: [UIViewController], transitionCompleted completed: Bool) {
        guard let pageContentViewController = pageViewController.viewControllers else { return }
        guard let first = pageContentViewController.first else { return }
        guard let index = orderedViewControllers.firstIndex(of: first) else { return }
        homeViewController?.currentIndex = index
    }
    
    func pageViewController(_ pageViewController: UIPageViewController, viewControllerBefore viewController: UIViewController) -> UIViewController? {
        viewControllerIndex = orderedViewControllers.firstIndex(of: viewController)
        
        let previousIndex = viewControllerIndex - 1
        // User is on the first view controller and swiped left to loop to
        // the last view controller.
        guard previousIndex >= 0 else {
            // return orderedViewControllers.last
            // Uncommment the line below, remove the line above if you don't want the page control to loop.
            return nil
        }
        guard orderedViewControllers.count > previousIndex else {
            return nil
        }
        return orderedViewControllers[previousIndex]
    }
    
    func pageViewController(_ pageViewController: UIPageViewController, viewControllerAfter viewController: UIViewController) -> UIViewController? {
        viewControllerIndex = orderedViewControllers.firstIndex(of: viewController)
        
        let nextIndex = viewControllerIndex + 1
        let orderedViewControllersCount = orderedViewControllers.count
        
        // User is on the last view controller and swiped right to loop to
        // the first view controller.
        guard orderedViewControllersCount != nextIndex else {
            // return orderedViewControllers.first
            // Uncommment the line below, remove the line above if you don't want the page control to loop.
            return nil
        }
        guard orderedViewControllersCount > nextIndex else {
            return nil
        }
        return orderedViewControllers[nextIndex]
    }
    
    func setSelectingState(_ value: Bool) {
        homeViewController?.setSelectingState(value)
        removeSwipeGesture(value)
    }
    
    func changeSelectedCount(_ count: Int) {
        homeViewController?.changeSelectedCount(count)
    }
    
    func setActions(
        cancelSelecting: (() -> Void)?,
        endDialogs: (() -> Void)?
    ) {
        homeViewController?.cancelSelectingImpl = cancelSelecting
        homeViewController?.endDialogsImpl = endDialogs
    }
    
    private func removeSwipeGesture(_ value: Bool) {
        for view in self.view.subviews {
            if let subView = view as? UIScrollView {
                subView.isScrollEnabled = !value
            }
        }
    }
}
