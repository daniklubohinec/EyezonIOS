//
//  TemplateRepliesViewController.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 12.07.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

class TemplateRepliesViewController: RootViewController, UITableViewDelegate, UITableViewDataSource {
    
    @IBOutlet weak var templateRepliesTableView: UITableView!
    
    @IBOutlet weak var navBarItem: UINavigationItem!
    @IBOutlet weak var editNavButton: UIBarButtonItem!
    
    let disposeBag = DisposeBag()
    
    var viewModel: TemplateRepliesViewModel!
    
    private var isEdit = false
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        viewModel = TemplateRepliesViewModel()
        
        templateRepliesTableView.delegate = self
        templateRepliesTableView.dataSource = self
        
        viewModel.answerTemplatesEvents
            .observe(on: MainScheduler.asyncInstance)
            .subscribe(onNext: { [weak self] (_) in
                guard let strongSelf = self else {
                    return
                }
                strongSelf.templateRepliesTableView.reloadData()
            })
            .disposed(by: disposeBag)
        
        setupInterface()
        bindButtons()
    }
    
    func setupInterface() {
        
        showEditNavButton(viewModel.isTemplatesEnabled)
        
        navBarItem.title = "templateReplies".localizedFromJSON
        editNavButton.title = "edit".localizedFromJSON
        
        let barFont = [NSAttributedString.Key.font: R.font.montserratSemiBold(size: 17.0)!]
        editNavButton.setTitleTextAttributes(barFont, for: .normal)
    }
    
    func bindButtons() {
        editNavButton.rx.tap
            .asObservable()
            .bind { [weak self] _ in
                guard let strongSelf = self else { return }
                if strongSelf.isEdit {
                    strongSelf.presentLoading()
                    strongSelf.isEdit = false
                    strongSelf.editNavButton.title = "edit".localizedFromJSON
                    strongSelf.templateRepliesTableView.setEditing(false, animated: true)
                    strongSelf.viewModel.saveOrder {
                        strongSelf.preventLoading()
                    }
                } else {
                    strongSelf.editNavButton.title = "done".localizedFromJSON
                    strongSelf.templateRepliesTableView.setEditing(true, animated: true)
                    strongSelf.isEdit = true
                }
            }
            .disposed(by: disposeBag)
    }
    
    func showEditNavButton(_ show: Bool) {
        if #available(iOS 16.0, *) {
            editNavButton.isHidden = !show
        } else {
            // Fallback on earlier versions
            editNavButton.isEnabled = show
            editNavButton.tintColor = show ? R.color.cFF2D55() : .clear
        }
    }
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return viewModel.isTemplatesEnabled ? 2 : 1
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch section {
        case 0:
            return 1
        case 1:
            return viewModel.answerTemplates.count + 1
        default:
            return 0
        }
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if indexPath.section == 0 {
            guard let cell = tableView.dequeueReusableCell(withIdentifier: "repliesSwitchID") as? RepliesSwitchTableViewCell else { return UITableViewCell.init() }
            cell.repliesSwitch.rx.isOn
                .changed
                .subscribe(onNext: { [weak self] isOn in
                    guard let strongSelf = self else { return }
                    strongSelf.presentLoading()
                    strongSelf.showEditNavButton(isOn)
                    strongSelf.viewModel.enableTemplates(isOn, completion: {
                        strongSelf.preventLoading()
                    })
                    strongSelf.templateRepliesTableView.reloadData()
                })
                .disposed(by: disposeBag)
            return cell
        } else {
            if indexPath == lastIndexPath(tableView) {
                guard let cell = tableView.dequeueReusableCell(withIdentifier: "addRepliesID") as? AddRepliesTableViewCell else { return UITableViewCell.init() }
                return cell
            } else {
                guard let cell = tableView.dequeueReusableCell(withIdentifier: "repliesTextID") as? RepliesTextTableViewCell else { return UITableViewCell.init() }
                cell.configure(template: viewModel.answerTemplates[indexPath.row])
                return cell
            }
        }
    }
    
    func tableView(_ tableView: UITableView, canMoveRowAt indexPath: IndexPath) -> Bool {
        return indexPath.section != 0 && indexPath != lastIndexPath(tableView)
    }
    
    func tableView(_ tableView: UITableView, moveRowAt sourceIndexPath: IndexPath, to destinationIndexPath: IndexPath) {
        viewModel.setNewIndex(oldIndex: sourceIndexPath.row, newIndex: destinationIndexPath.row)
    }
    
    func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        return indexPath.section != 0 && indexPath != lastIndexPath(tableView)
    }
    
    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            presentLoading()
            viewModel.deleteTemplate(index: indexPath.row) {
                self.preventLoading()
            }
        }
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if indexPath != [0, 0] {
            let replyIndex = indexPath.row <= viewModel.answerTemplates.count - 1 ? viewModel.answerTemplates[indexPath.row] : nil
            
            guard let chatRepliesVC = TemplateRepliesAssembly.controller(delegate: self, index: replyIndex) else { return }
            self.present(chatRepliesVC, animated: true, completion: nil)
            
            tableView.deselectRow(at: indexPath, animated: true)
        }
    }
    
    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        switch section {
        case 0:
            return "templateRepliesSwitchTip".localizedFromJSON
        default:
            return ""
        }
    }
}

extension TemplateRepliesViewController: TemplateRepliesInputViewControllerDelegate {
    func didEndEditing(reply: TemplateReply) {
        presentLoading()
        viewModel.updateValue(reply: reply) {
            self.preventLoading()
        }
    }
}
