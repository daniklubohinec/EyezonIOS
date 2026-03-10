//
//  StreamChatExtension.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 29.10.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import RxSwift
import RxDataSources

extension StreamViewController {
    func sendMessage(messageText: String, attachment: Attachment? = nil) {
        guard let user = UserStore.shared.user.value else { return }
        guard let messageDialogId = dialog?._id else { return }
        
        let socketMessage = SocketMessage()
        socketMessage.userId = user._id
        socketMessage.dialogId = messageDialogId
        socketMessage.messageText = messageText
        if let messageAttachment = attachment {
            socketMessage.attachmentType = messageAttachment.type.rawValue
            socketMessage.attachmentUrl = "\(messageAttachment.src)"
            socketMessage.attachmentThumb = "\(messageAttachment.thumbnail ?? URL.init(fileURLWithPath: ""))"
        }
        if let status = dialog?.appointmentStatus, status == .expired {
            viewModel.check {
                Socket.shared.emit(event: SendMessageEvent(message: socketMessage)) { [weak self] in
                    guard let strongSelf = self else { return }
                    strongSelf.sendStartedEvent = true
                }
            }
        } else {
            Socket.shared.emit(event: SendMessageEvent(message: socketMessage)) { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.sendStartedEvent = true
            }
        }
    }
    
    func createAttachment(type: AttachmentType, src: URL, thumbnail: URL) -> Attachment {
        let attachment = Attachment()
        attachment.type = type
        attachment.src = src
        attachment.thumbnail = thumbnail
        return attachment
    }
    
    func createMessageCell(with message: Message, and name: String, from table: UITableView) -> UITableViewCell {
        guard let cell = table.dequeueReusableCell(withIdentifier: R.reuseIdentifier.streamTextId.identifier) as? StreamTextTableViewCell else {
            return UITableViewCell.init()
        }
        let name = (dialog?.isCoopChat ?? false) ? name : nil
        guard let user = viewModel.usersInGroup.first(where: { $0.name == name }) else {
            cell.configure(with: message, and: nil, isCoop: dialog?.isCoopChat ?? false)
            return cell
        }
        cell.configure(with: message, and: user, isCoop: dialog?.isCoopChat ?? false)
        return cell
    }
    
    func createUserStreamCell(with message: Message, from table: UITableView) -> UITableViewCell {
        guard let cell = table.dequeueReusableCell(withIdentifier: R.reuseIdentifier.streamJoinerId.identifier) as? StreamJoinerTableViewCell else {
            return UITableViewCell.init()
        }
        cell.message = message
        return cell
    }
    
    func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        return UIView()
    }
    
    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        return 16
    }
}
