//
//  RootViewController.swift
//  EyezonBusiness
//
//  Created by Ivan Shokurov on 12/2/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit

class RootViewController: UIViewController, Loadable {
    
    // MARK: – Loading View
    let loadingView: LoadingView = .fromNib()
    
    func presentLoading() {
        DispatchQueue.main.async {
            UIView.animate(withDuration: 0.25) {
                self.loadingView.alpha = 1
                guard let window = UIApplication.shared.windows.first else { return }
                window.addSubview(self.loadingView)
            }
        }
    }
    
    func preventLoading() {
        DispatchQueue.main.async {
            UIView.animate(withDuration: 0.25, delay: 0.5) {
                self.loadingView.alpha = 0
                guard let window = UIApplication.shared.windows.first else { return }
                window.willRemoveSubview(self.loadingView)
            }
        }
    }
    
    // MARK: – View Life Cycle
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        guard let window = UIApplication.shared.windows.first else { return }
        if window.subviews.contains(self.loadingView) {
            self.loadingView.removeFromSuperview()
        }
    }
}
