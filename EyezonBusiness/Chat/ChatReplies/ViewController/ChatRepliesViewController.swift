//
//  TemplateRepliesViewController.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 20.05.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

protocol ChatRepliesDelegate: AnyObject {
    func sendReply(text: String)
}

class ChatRepliesViewController: UIViewController, UITableViewDelegate, UITableViewDataSource {
    
    @IBOutlet weak var navBarItem: UINavigationItem!
    @IBOutlet weak var closeButton: UIBarButtonItem!
    
    @IBOutlet weak var chatRepliesTableView: UITableView!
    
    let disposeBag = DisposeBag()
    
    private var answerTemplates: [TemplateReply] {
        UserStore.shared.user.value?.answerTemplates ?? []
    }
    weak var delegate: ChatRepliesDelegate?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.title = "templates"
        navBarItem.title = "chatRepliesTitle".localizedFromJSON
        closeButton.title = "close".localizedFromJSON
        
        let barFont = [NSAttributedString.Key.font: R.font.montserratSemiBold(size: 17.0)!]
        
        self.navigationController?.navigationBar.titleTextAttributes = barFont
        closeButton.setTitleTextAttributes(barFont, for: .normal)
        
        chatRepliesTableView.delegate = self
        chatRepliesTableView.dataSource = self
        
        closeButton.rx.tap
            .asObservable()
            .bind { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.dismiss(animated: true)
            }
            .disposed(by: disposeBag)
        
        chatRepliesTableView.contentInsetAdjustmentBehavior = .never
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: true)
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return answerTemplates.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: R.reuseIdentifier.chatRepliesID.identifier, for: indexPath) as? ChatRepliesTableViewCell else { return UITableViewCell.init() }
        cell.titleLabel.text = answerTemplates[indexPath.row].value
        return cell
    }
    
    func tableView(_ tableView: UITableView, didHighlightRowAt indexPath: IndexPath) {
        guard let cell = tableView.cellForRow(at: indexPath) as? ChatRepliesTableViewCell else { return }
        UIView.animate(withDuration: 0.25) {  cell.backView.alpha = 0.5 }
    }
    
    func tableView(_ tableView: UITableView, didUnhighlightRowAt indexPath: IndexPath) {
        guard let cell = tableView.cellForRow(at: indexPath) as? ChatRepliesTableViewCell else { return }
        UIView.animate(withDuration: 0.25) {  cell.backView.alpha = 1 }
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        logEvents(ActionUseAnswerTemplate)
        let replyItem = answerTemplates[indexPath.row]
        delegate?.sendReply(text: replyItem.value)
        self.dismiss(animated: true)
    }
    
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        UIView()
    }
    
    func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        UIView()
    }
    
    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        return HomeConstants.headerHeight
    }
    
    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        return HomeConstants.footerHeight
    }
}
