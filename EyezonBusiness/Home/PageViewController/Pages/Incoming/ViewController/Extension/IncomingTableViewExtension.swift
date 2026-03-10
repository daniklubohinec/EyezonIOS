//
//  IncomingTableViewExtension.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 29.10.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit
import RxSwift

extension IncomingViewController: UITableViewDelegate {
    func setupDialogs() {
        viewModel.dialogs
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] sectionModels in
                guard let strongSelf = self else { return }
                strongSelf.refreshControl.endRefreshing()
                guard let state = UserStore.shared.user.value?.state else { return }
                if state == .Active {
                    if sectionModels.isEmpty || (sectionModels.first != nil && sectionModels.first?.items.isEmpty ?? false) {
                        strongSelf.activeTableView.isHidden = true
                    } else {
                        strongSelf.activeTableView.isHidden = false
                    }
                } else {
                    strongSelf.activeTableView.isHidden = true
                }
            })
            .bind(to: activeTableView.rx.items(dataSource: dataSource))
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
        
        viewModel.isNeedOpenNewDialog
            .asObservable()
            .observe(on: MainScheduler.asyncInstance)
            .subscribe(onNext: { [weak self] (data) in
                guard let strongSelf = self else { return }
                guard let isNeedOpen = data?.isSucceed, let dialog = data?.acceptedDialog else {
                    return
                }
                if isNeedOpen {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        let chatVC = R.storyboard.chat.chatViewController()
                        chatVC?.modalPresentationStyle = .fullScreen
                        chatVC?.dialog = dialog
                        strongSelf.present(chatVC, animated: true, completion: nil)
                    }
                } else {
                    AlertViewController.showAlert(
                        firstAction: (
                            action: {  },
                            title: "close".localizedFromJSON,
                            comleteAction: true,
                            style: .destructive
                        ),
                        secondAction: (
                            action: nil,
                            title: "",
                            style: .normal
                        ),
                        title: "error".localizedFromJSON,
                        text: "replyDialogErrorSubtitle".localizedFromJSON
                    )
                }
                strongSelf.viewModel.isNeedOpenNewDialog.accept(nil)
            })
            .disposed(by: self.disposeBag)
    }
    
    func createCell(with dialog: Dialog, from table: UITableView) -> UITableViewCell {
        guard let cell = table.dequeueReusableCell(withIdentifier: R.reuseIdentifier.activeId.identifier) as? IncomingTableViewCell else {
            return UITableViewCell.init()
        }
        cell.configure(dialog: dialog)
        
        cell.pageButton.rx.tap
            .asDriver()
            .drive(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                strongSelf.openLink(cell.dialog.productUrl)
                logEvents(ScreenProductPage)
            })
            .disposed(by: cell.disposeBag)
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard let cell = self.activeTableView.dataSource?.tableView(self.activeTableView, cellForRowAt: indexPath) as? IncomingTableViewCell else {
            return
        }
        logEvents(ActionDialogClickActive)
        if !cell.dialog.workersHistory.filter({ $0.workerId == UserStore.shared.user.value?._id }).isEmpty {
            AlertViewController.showAlert(
                firstAction: (
                    action: {
                    },
                    title: "close".localizedFromJSON,
                    comleteAction: true,
                    style: .destructive
                ),
                secondAction: (
                    action: nil,
                    title: "",
                    style: .normal
                ),
                title: "passRequestCantAnswer".localizedFromJSON,
                text: "passRequestCantAnswerHint".localizedFromJSON
            )
            return
        }
        AlertViewController.showAlert(
            firstAction: (
                action: {
                },
                title: "no".localizedFromJSON,
                comleteAction: true,
                style: .normal
            ),
            secondAction: (
                action: {
                    self.viewModel.acceptDialog(at: indexPath) { [weak self] in
                        logEvents(ActionDialogAccept)
                        self?.dialogAcceptedSomeoneElse()
                    }
                },
                title: "yes".localizedFromJSON,
                style: .destructive
            ),
            title: "replyDialogTitle".localizedFromJSON,
            text: cell.dialog.title
        )
        tableView.deselectRow(at: indexPath, animated: true)
    }
    
    func tableView(_ tableView: UITableView, didHighlightRowAt indexPath: IndexPath) {
        guard let cell = tableView.cellForRow(at: indexPath) as? IncomingTableViewCell else { return }
        UIView.animate(withDuration: 0.25) {  cell.backView.alpha = 0.5 }
    }
    
    func tableView(_ tableView: UITableView, didUnhighlightRowAt indexPath: IndexPath) {
        guard let cell = tableView.cellForRow(at: indexPath) as? IncomingTableViewCell else { return }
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
    
    func dialogAcceptedSomeoneElse() {
        AlertViewController.showAlert(
            firstAction: (
                action: {
                },
                title: "close".localizedFromJSON,
                comleteAction: true,
                style: .destructive
            ),
            secondAction: (
                action: nil,
                title: "",
                style: .normal
            ),
            title: "acceptedByOtherTitle".localizedFromJSON,
            text: "acceptedByOtherSubtitle".localizedFromJSON
        )
    }
}
