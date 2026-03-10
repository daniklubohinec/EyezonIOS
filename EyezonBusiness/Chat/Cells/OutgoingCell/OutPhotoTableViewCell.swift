//
//  OutPhotoTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 04/10/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import SDWebImage

class OutPhotoTableViewCell: UITableViewCell, Deletable {
    
    @IBOutlet weak var backView: UIView!
    @IBOutlet weak var timeLabel: UILabel!
    @IBOutlet weak var photoImageView: UIImageView!
    @IBOutlet private var readMessageImageView: UIImageView!
    
    let tapGesture = UITapGestureRecognizer()
    
    var message: Message!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        backView.layer.cornerRadius = 10
        backView.layer.masksToBounds = true
        
        photoImageView.layer.cornerRadius = 10
        photoImageView.layer.masksToBounds = true
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        // Configure the view for the selected state
    }
    
    func configure(message: Message) {
        self.message = message
        guard let attachment = message.attachment else {
            return
        }
        
        if attachment.type == .Photo {
            photoImageView.setImageWithLoader(url: attachment.src)
            photoImageView.addGestureRecognizer(tapGesture)
            photoImageView.isUserInteractionEnabled = true
        }
        timeLabel.text = message.createdAtAsDate().timeHourMinutes()
        readMessageImageView.image = message.isRead ? R.image.whiteDoubleCheckmark() : R.image.whiteCheckmark()
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        photoImageView.image = nil
        timeLabel.text = nil
        readMessageImageView.image = nil
    }
}
