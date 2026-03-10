//
//  OutgoingTextTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 04/10/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import ActiveLabel

class OutTextTableViewCell: UITableViewCell, Deletable {
    
    @IBOutlet weak var backView: UIView!
    @IBOutlet weak var dashedView: DashedView!
    @IBOutlet private var readMessageImageView: UIImageView!
    @IBOutlet weak var readLeadingConstraint: NSLayoutConstraint!
    @IBOutlet weak var readWidthConstraint: NSLayoutConstraint!
    @IBOutlet weak var titleLabel: ActiveLabel! {
        didSet {
            titleLabel.enabledTypes = [.url]
            titleLabel.URLColor = .white
            titleLabel.URLSelectedColor = .lightGray
            titleLabel.configureLinkAttribute = { (type, attributes, _) in
                var atts = attributes
                switch type {
                case .url:
                    atts[NSAttributedString.Key.underlineStyle] = NSUnderlineStyle.single.rawValue
                default: ()
                }
                return atts
            }
        }
    }
    @IBOutlet weak var timeLabel: UILabel!
    
    var message: Message! {
        didSet {
            setupView()
        }
    }
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        // Configure the view for the selected state
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        backView.clipsToBounds = true
        backView.layer.cornerRadius = 10
        backView.layer.maskedCorners = [.layerMaxXMinYCorner, .layerMinXMinYCorner, .layerMinXMaxYCorner]
    }
    
    private func setupView() {
        titleLabel.text = message.messageText
        timeLabel.text = message.createdAtAsDate().timeHourMinutes()
        readMessageImageView.image = message.isRead ? R.image.whiteDoubleCheckmark() : R.image.whiteCheckmark()
        setupMessageHighlight()
    }
    
    func setupMessageHighlight() {
        switch message.highlight {
        case .success:
            backView.backgroundColor = R.color.c0BC286()
            // backViewBottomConstraint.constant = -7
            showReadImage(true)
            dashedView.isHidden = true
        case .fail:
            backView.backgroundColor = R.color.cFF2D55()
            // backViewBottomConstraint.constant = -7
            showReadImage(true)
            dashedView.isHidden = true
        case .streamerRequest:
            backView.backgroundColor = .clear
            // backViewBottomConstraint.constant = -7
            showReadImage(true)
            dashedView.isHidden = false
        case .returned:
            backView.backgroundColor = .clear
            // backViewBottomConstraint.constant = 48
            showReadImage(false)
            dashedView.isHidden = true
            // custom message text for localization
            titleLabel.text = "passRequestWasTransfered".localizedFromJSON
        case .accepted:
            backView.backgroundColor = .clear
            // backViewBottomConstraint.constant = -7
            showReadImage(false)
            dashedView.isHidden = true
            // custom message text for localization
            titleLabel.text = "passRequestWasAccepted".localizedFromJSON
        case .personalDataRequested:
            backView.backgroundColor = .clear
            // backViewBottomConstraint.constant = -7
            showReadImage(false)
            dashedView.isHidden = true
            // custom message text for localization
            titleLabel.text = "personalDataRequested".localizedFromJSON
        default:
            backView.backgroundColor = R.color.cFF2D55()
            // backViewBottomConstraint.constant = -7
            showReadImage(true)
            dashedView.isHidden = true
        }
    }
    
    func showReadImage(_ show: Bool) {
        readWidthConstraint.constant = show ? 16 : 0
        readLeadingConstraint.constant = show ? 4 : 0
        readMessageImageView.isHidden = !show
    }
    
    override func prepareForReuse() {
        titleLabel.text = nil
        timeLabel.text = nil
        readMessageImageView.image = nil
    }
}
