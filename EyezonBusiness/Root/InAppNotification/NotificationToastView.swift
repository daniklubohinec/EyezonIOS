//
//  NotificationToastView.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 26.07.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import UIKit

typealias NotificationActions = (accept: EmptyAction, reject: EmptyAction)

enum ToastType {
    case request(String, NotificationActions)
    case message(String, EmptyAction)
    case none
    
    var title: String {
        switch self {
        case .request:
            return "push_title_new_request".localizedFromJSON
        case .message:
            return "push_title_new_message".localizedFromJSON
        case .none:
            return "push_title_service".localizedFromJSON
        }
    }
}

final class NotificationToastView: UIView {
    private lazy var containerView: UIView = {
        let view = UIView()
        view.backgroundColor = R.color.notificationToast.background()
        view.layer.cornerRadius = 16
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.textColor = R.color.notificationToast.title()
        label.font = UIFont(name: R.font.montserratBold.fontName, size: 17)
        label.text = type.title
        return label
    }()
    private lazy var descriptionLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.textColor = R.color.notificationToast.subtitle()
        label.numberOfLines = 2
        label.font = UIFont(name: R.font.montserratRegular.fontName, size: 13)
        switch type {
        case .message(let value, _), .request(let value, _):
            label.text = value
        default:
            label.text = ""
        }
        return label
    }()
    private lazy var acceptButton: UIButton = {
        let button = UIButton(frame: .zero)
        button.setTitle("acceptRequest".localizedFromJSON, for: .normal)
        button.addTarget(self, action: #selector(accept), for: .touchUpInside)
        button.backgroundColor = R.color.notificationToast.acceptBackground()
        button.setTitleColor(R.color.notificationToast.acceptTitle(), for: .normal)
        button.titleLabel?.font = UIFont(name: R.font.montserratSemiBold.fontName, size: 12)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.layer.cornerRadius = 8
        return button
    }()
    private lazy var rejectButton: UIButton = {
        let button = UIButton(frame: .zero)
        button.setTitle("decline".localizedFromJSON, for: .normal)
        button.addTarget(self, action: #selector(reject), for: .touchUpInside)
        button.backgroundColor = R.color.notificationToast.rejectBackground()
        button.setTitleColor(R.color.notificationToast.rejectTitle(), for: .normal)
        button.titleLabel?.font = UIFont(name: R.font.montserratSemiBold.fontName, size: 12)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.layer.cornerRadius = 8
        return button
    }()
    private let type: ToastType
    private var currentConstraints: [NSLayoutConstraint] = []

    var height: CGFloat {
        switch type {
        case .request(let text, _):
            var counter = 0
            text.enumerateLines { _, _ in
                counter += 1
            }
            return counter == 1 ? 116 : 134
        case .message(let text, _):
            var counter = 0
            text.enumerateLines { _, _ in
                counter += 1
            }
            return counter == 1 ? 76 : 94
        case .none:
            return 0
        }
    }
    
    init(type: ToastType) {
        self.type = type
        super.init(frame: .zero)
        
        configureUI()
    }
    
    required init?(coder: NSCoder) {
        self.type = .none
        super.init(coder: coder)
        
        configureUI()
    }
    
    private func configureUI() {
        translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(titleLabel)
        containerView.addSubview(descriptionLabel)
        currentConstraints = [
            containerView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            containerView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            containerView.topAnchor.constraint(equalTo: topAnchor),
            containerView.bottomAnchor.constraint(equalTo: bottomAnchor),
            titleLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 16),
            titleLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 16),
            titleLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -16),
            descriptionLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 16),
            descriptionLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -16),
            descriptionLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4)
        ]
        if case .request = type {
            containerView.addSubview(acceptButton)
            containerView.addSubview(rejectButton)
            let buttonConstraints = [
                rejectButton.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 16),
                rejectButton.heightAnchor.constraint(equalToConstant: 28),
                rejectButton.topAnchor.constraint(equalTo: descriptionLabel.bottomAnchor, constant: 12),
                rejectButton.trailingAnchor.constraint(equalTo: acceptButton.leadingAnchor, constant: -10.0),
                rejectButton.widthAnchor.constraint(equalTo: acceptButton.widthAnchor, multiplier: 1.0),
                acceptButton.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -16),
                acceptButton.heightAnchor.constraint(equalToConstant: 28),
                acceptButton.topAnchor.constraint(equalTo: descriptionLabel.bottomAnchor, constant: 12)
            ]
            currentConstraints.append(contentsOf: buttonConstraints)
        } else if case .message = type {
            containerView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(openChat)))
        }
        addSubview(containerView)
        NSLayoutConstraint.activate(currentConstraints)
    }
    
    @objc
    private func accept() {
        if case .request(_, let actions) = type {
            actions.accept()
            acceptButton.isUserInteractionEnabled = false
        }
    }
    
    @objc
    private func reject() {
        if case .request(_, let actions) = type {
            actions.reject()
        }
    }
    
    @objc
    private func openChat() {
        if case .message(_, let action) = type {
            action()
        }
    }
}
