//
//  ActiveTableViewExtension.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 05.12.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit
import RxSwift

extension ActiveViewController: UITableViewDelegate {
    func setupDialogs() {
        viewModel.dialogs
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] sectionModels in
                guard let strongSelf = self else { return }
                strongSelf.refreshControl.endRefreshing()
                guard let state = UserStore.shared.user.value?.state else { return }
                if state == .Active {
                    if sectionModels.isEmpty || (sectionModels.first != nil && sectionModels.first?.items.isEmpty ?? false) {
                        strongSelf.acceptedTableView.isHidden = true
                    } else {
                        strongSelf.acceptedTableView.isHidden = false
                    }
                } else {
                    strongSelf.acceptedTableView.isHidden = false
                }
            })
            .bind(to: acceptedTableView.rx.items(dataSource: dataSource))
            .disposed(by: disposeBag)
        
        viewModel.dialogs
            .subscribe { [weak self] (event) in
                if !(event.element?.isEmpty ?? false) || event.isStopEvent || event.isCompleted {
                    DispatchQueue.main.async {
                        self?.showPlaceholder(true)
                        self?.preventLoading()
                    }
                }
            }
            .disposed(by: disposeBag)
    }
    
    func createCell(with dialog: Dialog, from table: UITableView) -> UITableViewCell {
        guard let cell = table.dequeueReusableCell(withIdentifier: R.reuseIdentifier.acceptedId.identifier) as? ActiveTableViewCell else {
            return UITableViewCell.init()
        }
        
        cell.configure(dialog: dialog, isSelected: viewModel.isSelected(dialog))
        
        cell.pageButton.rx.tap
            .asDriver()
            .drive(onNext: { [weak self] _ in
                guard let strongSelf = self, !strongSelf.isEditState else { return }
                strongSelf.openLink(cell.dialog.productUrl)
                logEvents(ScreenProductPage)
            })
            .disposed(by: cell.disposeBag)
        
        cell.moreButton.rx.tap
            .asDriver()
            .drive(onNext: { [weak self] _ in
                guard let strongSelf = self, !strongSelf.isEditState else { return }
                
                ActionSheetViewController.showActionSheet(
                    firstAction: (
                        action: {
                            if let indexPath = table.indexPath(for: cell) {
                                logEvents(ActionDialogDelete)
                                strongSelf.viewModel.removeItem(at: indexPath)
                            }
                        },
                        title: "endSession".localizedFromJSON,
                        style: .destructive
                    ),
                    cancelAction: (
                        action: { },
                        title: "cancel".localizedFromJSON
                    )
                )
            })
            .disposed(by: cell.disposeBag)
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard let cell = self.acceptedTableView.dataSource?.tableView(self.acceptedTableView, cellForRowAt: indexPath) as? ActiveTableViewCell else {
            return
        }
        
        if isEditState {
            viewModel.select(cell.dialog)
        } else {
            guard let state = UserStore.shared.user.value?.state else { return }
            if state == .Active {
                logEvents(ActionDialogClickAccepted)
                let chatVC = R.storyboard.chat.chatViewController()
                chatVC?.modalPresentationStyle = .fullScreen
                chatVC?.dialog = cell.dialog
                present(chatVC, animated: true, completion: nil)
            } else {
                onUserAwayStatusAlert(selectedDialog: cell.dialog)
            }
        }
    }
    
    func onUserAwayStatusAlert(selectedDialog: Dialog) {
        AlertViewController.showAlert(
            firstAction: (
                action: {
                },
                title: "cancel".localizedFromJSON,
                comleteAction: true,
                style: .normal
            ),
            secondAction: (
                action: {
                    self.viewModel.changeStatus()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        let chatVC = R.storyboard.chat.chatViewController()
                        chatVC?.modalPresentationStyle = .fullScreen
                        chatVC?.dialog = selectedDialog
                        self.present(chatVC, animated: true, completion: nil)
                    }
                },
                title: "change".localizedFromJSON,
                style: .destructive
            ),
            title: "changeStatusTitle".localizedFromJSON,
            text: "changeStatusSubtitle".localizedFromJSON
        )
    }
    
    func tableView(_ tableView: UITableView, didHighlightRowAt indexPath: IndexPath) {
        guard let cell = tableView.cellForRow(at: indexPath) as? ActiveTableViewCell else { return }
        UIView.animate(withDuration: 0.25) {  cell.backView.alpha = 0.5 }
    }
    
    func tableView(_ tableView: UITableView, didUnhighlightRowAt indexPath: IndexPath) {
        guard let cell = tableView.cellForRow(at: indexPath) as? ActiveTableViewCell else { return }
        UIView.animate(withDuration: 0.25) {  cell.backView.alpha = 1 }
    }
    
    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        return HomeConstants.headerHeight
    }
    
    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        return HomeConstants.footerHeight
    }
    
    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        // UITableView only moves in one direction, y axis
        let currentOffset = scrollView.contentOffset.y
        let maximumOffset = scrollView.contentSize.height - scrollView.frame.size.height
        
        // Change 10.0 to adjust the distance from bottom
        if maximumOffset - currentOffset <= HomeConstants.bottomDistanceForLoad {
            guard !dataSource.sectionModels.isEmpty else {
                return
            }
            self.showPlaceholder(false)
            if !viewModel.allDialogsLoaded {
                self.presentLoading()
            }
            viewModel.loadData(delay: .milliseconds(300), isNeedRaiseLimit: true)
        }
    }
}
