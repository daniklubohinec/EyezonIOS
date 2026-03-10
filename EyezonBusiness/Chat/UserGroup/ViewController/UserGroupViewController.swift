//
//  UserGroupViewController.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 26.08.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

class UserGroupViewController: UIViewController, UITableViewDelegate, UITableViewDataSource {
    
    @IBOutlet weak var navBarItem: UINavigationItem!
    @IBOutlet weak var closeButton: UIBarButtonItem!
    
    @IBOutlet weak var usersTableView: UITableView!
    
    let disposeBag = DisposeBag()
    
    var usersInGroup: [UserInGroup] = []
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        usersTableView.delegate = self
        usersTableView.dataSource = self
        
        setupInterface()
    }
    
    func setupInterface() {
        navBarItem.title = "usersGroupTitle".localizedFromJSON
        closeButton.title = "close".localizedFromJSON
        
        let barFont = [NSAttributedString.Key.font: R.font.montserratSemiBold(size: 17.0)!]
        
        self.navigationController?.navigationBar.titleTextAttributes = barFont
        closeButton.setTitleTextAttributes(barFont, for: .normal)
        
        closeButton.rx.tap
            .asObservable()
            .bind { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.dismiss(animated: true)
            }
            .disposed(by: disposeBag)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: true)
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return usersInGroup.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: R.reuseIdentifier.userGroupID.identifier, for: indexPath) as? UserGroupTableViewCell,
              let user = usersInGroup[safe: indexPath.row] else { return UITableViewCell.init() }
        cell.configure(userInGroup: user)
        return cell
    }
    
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        UIView()
    }
    
    func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        UIView()
    }
    
    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        return 16
    }
    
    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        return 16
    }
}
