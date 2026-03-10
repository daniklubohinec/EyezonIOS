//
//  OutgoingVoiceTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 04/10/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import AVKit
import FDWaveformView

class OutVoiceTableViewCell: UITableViewCell, Deletable {
    
    @IBOutlet weak var backView: UIView!
    @IBOutlet weak var timeLabel: UILabel!
    @IBOutlet weak var playButton: UIButton!
    @IBOutlet weak var stopButton: UIButton!
    @IBOutlet weak var waveform: FDWaveformView!
    @IBOutlet private var readMessageImageView: UIImageView!
    
    var playerItem: AVPlayerItem?
    var disposeBag = DisposeBag()
    var timer: Timer!
    var isCached: Bool = false
    var dialog: Dialog?
    
    var message: Message!
    private var localPathExistTimer: Timer?
    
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
    
    override func prepareForReuse() {
        timeLabel.text = nil
        playerItem = nil
        if readMessageImageView != nil {
            readMessageImageView.image = nil
        }
    }
    
    func updateTimeLine() {
        playStop(false)
        waveform.highlightedSamples = 0..<1
        waveform.doesAllowScrubbing = true
        
        timer = Timer.scheduledTimer(withTimeInterval: 0.025, repeats: true) { [weak self] timer in
            guard let strongSelf = self else { return }
            guard let duration = VoicePlayer.shared.player.currentItem?.asset.duration.seconds else { return }
            let currentTime = VoicePlayer.shared.player.currentTime().seconds
            
            if duration <= currentTime {
                VoicePlayer.shared.player.currentItem != strongSelf.playerItem ? timer.invalidate() : ()
                strongSelf.waveform.highlightedSamples = 0..<1
                strongSelf.waveform.doesAllowScrubbing = false
                strongSelf.playStop(true)
                return
            }
            guard currentTime > 0.0 else {
                return
            }
            strongSelf.waveform.highlightedSamples = 0..<Int(((currentTime < 0 ? 0 : currentTime) / duration) * Double(strongSelf.waveform.totalSamples))
        }
        RunLoop.main.add(timer, forMode: RunLoop.Mode.common)
    }
    
    func configure(message: Message) {
        self.message = message
        timeLabel.text = message.createdAtAsDate().timeHourMinutes()
        if readMessageImageView != nil {
            readMessageImageView.image = message.isRead ? R.image.whiteDoubleCheckmark() : R.image.whiteCheckmark()
        }
        
        waveform.wavesColor = UIColor(red: 1, green: 1, blue: 1, alpha: 0.5)
        waveform.progressColor = UIColor.white
        playButton.isEnabled = isCached
        stopButton.isHidden = true
        waveform.delegate = self

        waveform.doesAllowStretch = false
        waveform.doesAllowScrubbing = false
        
        if let audio = message.attachment?.localPath {
            playerItem = AVPlayerItem(url: audio)
            updateWaveform(audio)
        }
        
        playButton.rx.tap
            .asDriver()
            .drive(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                guard let _dialog = strongSelf.dialog else { return }
                logEvents(ActionOpenVoiceAccepted)
                do {
                    try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
                    try AVAudioSession.sharedInstance().setActive(true)
                    // try AVAudioSession.sharedInstance().setCategory(AVAudioSession.Category(rawValue: convertFromAVAudioSessionCategory(AVAudioSession.Category.ambient)), mode: .default)
                    // try AVAudioSession.sharedInstance().setMode(AVAudioSession.Mode.moviePlayback)
                } catch let error {
                    print(error)
                }
                
                VoicePlayer.shared.replaceCurrentItem(with: strongSelf.playerItem)
                VoicePlayer.shared.player.automaticallyWaitsToMinimizeStalling = false
                VoicePlayer.shared.player.seek(to: CMTime.zero)
                try? AVAudioSession.sharedInstance().setCategory(AVAudioSession.Category.playback, mode: AVAudioSession.Mode.voiceChat)
                VoicePlayer.shared.player.play()
                strongSelf.updateTimeLine()
                
            })
            .disposed(by: disposeBag)
        
        stopButton.rx.tap
            .asDriver()
            .drive(onNext: { [weak self] _ in
                guard let strongSelf = self else { return }
                VoicePlayer.shared.player.seek(to: CMTime.zero)
                VoicePlayer.shared.player.pause()
                strongSelf.playStop(true)
            })
            .disposed(by: disposeBag)
        isCached = message.attachment?.localPath != nil
        if let type = message.attachment?.type, type == .Audio, message.attachment?.localPath == nil {
            localPathExistTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true, block: { [weak self] timer in
                guard let path = self?.message.attachment?.localPath else {
                    return
                }
                self?.isCached = true
                self?.playerItem = AVPlayerItem(url: path)
                self?.updateWaveform(path)
                self?.playButton.isEnabled = true
                timer.invalidate()
                self?.localPathExistTimer = nil
            })
        }
        if let audio = message.attachment?.localPath {
            VoicePlayer.shared.addHandler(value: { [weak self] currentPlayer in
                if currentPlayer {
                    self?.waveform.highlightedSamples = nil
                    VoicePlayer.shared.player.seek(to: CMTime.zero)
                    VoicePlayer.shared.player.pause()
                    self?.playStop(currentPlayer)
                    self?.timer?.invalidate()
                }
            }, for: audio)
        }
    }
    
    func updateWaveform(_ url: URL) {
        waveform.audioURL = url
        // progress.isHidden = true
        playStop(true)
    }
    
    func playStop(_ play: Bool = true) {
        playButton.isEnabled = true
        
        playButton.isHidden = !play
        stopButton.isHidden = play
    }
}

extension OutVoiceTableViewCell: AVAudioPlayerDelegate, FDWaveformViewDelegate {
    func waveformDidEndScrubbing(_ waveformView: FDWaveformView) {
        guard let duration = playerItem?.asset.duration.seconds else {
            return
        }
        guard let timeScale = VoicePlayer.shared.player.currentItem?.asset.duration.timescale else {
            return
        }
        guard let elapsed = waveformView.highlightedSamples?.upperBound else {
            return
        }
        
        let seconds: Double = duration * Double(elapsed) / Double(waveformView.totalSamples)
        let time = CMTimeMakeWithSeconds(seconds, preferredTimescale: timeScale)
        
        VoicePlayer.shared.player.seek(to: time)
    }
}

private func convertFromAVAudioSessionCategory(_ input: AVAudioSession.Category) -> String {
    return input.rawValue
}
