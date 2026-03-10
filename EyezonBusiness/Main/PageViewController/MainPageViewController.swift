//
//  MainPageViewController.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 15/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

class MainPageViewController: UIPageViewController, UIPageViewControllerDelegate, UIPageViewControllerDataSource {
    
    weak var mainViewController: MainViewController?
    weak var parentVC: UIViewController?
    var viewControllerIndex: Int!
    
    lazy var orderedViewControllers: [UIViewController?] = {
        if WidgetVersionManager.shared.isNewWidget {
            return [
                R.storyboard.home.homeViewController(),
                R.storyboard.profile.settingsTableViewController()
            ]
        } else {
            return [
                R.storyboard.home.homeViewController(),
                R.storyboard.profile.profileViewController()
            ]
        }
    }()
    
    let disposeBag = DisposeBag()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.dataSource = self
        self.delegate = self
        
        if let homeController = orderedViewControllers[0] as? HomeViewController {
            homeController.dialogIdFromPush = mainViewController?.dialogIdFromPush
        }
        if let vc = orderedViewControllers[0] {
            setViewControllers([vc], direction: .forward, animated: false, completion: nil)
        }
        
        mainViewController?.tabBar
            .asDriver(onErrorJustReturn: 0)
            .drive(onNext: { [weak self] value in
                guard let strongSelf = self, let vc = strongSelf.orderedViewControllers[value] else { return }
                strongSelf.setViewControllers([vc], direction: .forward, animated: false, completion: nil)
            })
            .disposed(by: disposeBag)
        
        isPagingEnabled = false
    }
    
    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        // Dispose of any resources that can be recreated.
    }
    
    func pageViewController(_ pageViewController: UIPageViewController, didFinishAnimating finished: Bool, previousViewControllers: [UIViewController], transitionCompleted completed: Bool) {
        guard let pageContentViewController = pageViewController.viewControllers else { return }
        guard let first = pageContentViewController.first else { return }
        guard let index = orderedViewControllers.firstIndex(of: first) else { return }
        mainViewController?.currentIndex = index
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
    
    func getDelegate() -> SwitchStateProtocol? {
        return orderedViewControllers[0] as? SwitchStateProtocol
    }
}
