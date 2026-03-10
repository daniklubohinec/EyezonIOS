//
//  OutVideoTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 04/10/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import Lightbox

class OutVideoTableViewCell: UITableViewCell, Deletable {
    
    @IBOutlet weak var backView: UIView!
    @IBOutlet weak var playButton: UIButton!
    @IBOutlet weak var timeLabel: UILabel!
    @IBOutlet weak var thumbnailImageView: UIImageView!
    @IBOutlet private var readMessageImageView: UIImageView!
    
    var message: Message! {
        didSet {
            setupView()
        }
    }
    
    var videoURL: URL?
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        backView.layer.cornerRadius = 10
        backView.layer.masksToBounds = true
        
        thumbnailImageView.layer.cornerRadius = 10
        thumbnailImageView.layer.masksToBounds = true
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        // Configure the view for the selected state
    }
    
    private func setupView() {
        guard let attachment = message.attachment else {
            return
        }
        videoURL = attachment.src
        if attachment.type == .Video || attachment.type == .Stream {
            if let thumbnail = attachment.thumbnail {
                thumbnailImageView.sd_setImage(with: thumbnail, completed: nil)
            } else {
                playButton.isHidden = true
                thumbnailImageView.setThumbnailImage(forUrl: attachment.src) { [weak self] in
                    self?.playButton.isHidden = false
                }
            }
        }
        timeLabel.text = message.createdAtAsDate().timeHourMinutes()
        readMessageImageView.image = message.isRead ? R.image.whiteDoubleCheckmark() : R.image.whiteCheckmark()
    }
    
    override func prepareForReuse() {
        thumbnailImageView.image = nil
        timeLabel.text = nil
        readMessageImageView.image = nil
    }
}
