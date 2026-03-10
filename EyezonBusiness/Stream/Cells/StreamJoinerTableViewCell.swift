//
//  StreamJoinerTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 30.10.2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit

class StreamJoinerTableViewCell: UITableViewCell {
    
    @IBOutlet weak var messageText: UILabel!
    @IBOutlet weak var userImageView: UIImageView!
    
    var message: Message! {
        didSet {
            setupView()
        }
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        // Configure the view for the selected state
    }
    
    private func setupView() {
        messageText.text = message.messageText
        
        let message = message.messageText
        if message.contains("clientDisconnected".localizedFromJSON) || message.contains("guestLeaveOnStreamTitle".localizedFromJSON) {
            userImageView.image = R.image.whiteUserLeave()
        } else {
            userImageView.image = R.image.whiteUserJoin()
        }
    }
    
    override func prepareForReuse() {
        messageText.text = nil
    }
}
