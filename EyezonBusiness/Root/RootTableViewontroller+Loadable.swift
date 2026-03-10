//
//  RootTableViewontroller.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 24.05.23.
//  Copyright © 2023 Eyezon. All rights reserved.
//

import UIKit

class RootTableViewController: UITableViewController, Loadable {
    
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
            UIView.animate(withDuration: 0.25) {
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
