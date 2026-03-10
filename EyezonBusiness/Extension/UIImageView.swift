//
// Created by Pavel Kuhayeu on 10/10/19.
// Copyright (c) 2019 Eyezon. All rights reserved.
//

import Foundation
import SDWebImage
import AVFoundation

var imageCache = NSCache<AnyObject, AnyObject>()

extension UIImageView {
    public func imageFromUrl(urlString: String) {
        if let url = URL(string: urlString) {
            let task = URLSession.shared.dataTask(with: URLRequest(url: url), completionHandler: { (data, _, _) in
                if let imageData = data {
                    DispatchQueue.main.async {
                        self.image = UIImage(data: imageData)
                    }
                }
            })
            task.resume()
        }
    }
    
    public func imageFromUrl(url: URL) {
        sd_imageIndicator = SDWebImageActivityIndicator.large
        sd_imageIndicator?.startAnimatingIndicator()
        if let cacheImage = imageCache.object(forKey: url as AnyObject) as? UIImage {
            if let indicator = sd_imageIndicator {
                indicator.stopAnimatingIndicator()
            }
            self.image = cacheImage
            return
        }
        URLSession.shared.dataTask(with: URLRequest(url: url), completionHandler: { (data, _, _) in
            if let imageData = data {
                DispatchQueue.main.async { [weak self] in
                    guard let `self` = self else {
                        return
                    }
                    if let image = UIImage(data: imageData) {
                        if let indicator = self.sd_imageIndicator {
                            indicator.stopAnimatingIndicator()
                        }
                        imageCache.setObject(image, forKey: url as AnyObject)
                        self.image = image
                    }
                }
            }
        }).resume()
    }
    
    func setThumbnailImage(forUrl url: URL, retryCount: Int = 10, completion: @escaping(() -> Void)) {
        sd_imageIndicator = SDWebImageActivityIndicator.large
        sd_imageIndicator?.startAnimatingIndicator()
        if let cachedImage = imageCache.object(forKey: url as AnyObject) as? UIImage {
            if let indicator = self.sd_imageIndicator {
                indicator.stopAnimatingIndicator()
            }
            self.image = cachedImage
            completion()
            return
        }
        let asset: AVURLAsset = AVURLAsset(url: url)
        let assetImageGenerator = AVAssetImageGenerator(asset: asset)
        assetImageGenerator.apertureMode = .encodedPixels
        assetImageGenerator.requestedTimeToleranceAfter = .zero
        assetImageGenerator.requestedTimeToleranceBefore = .zero
        assetImageGenerator.appliesPreferredTrackTransform = true
        let time = NSValue(time: CMTimeMake(value: 0, timescale: 1))
        assetImageGenerator.generateCGImagesAsynchronously(forTimes: [time]) { [weak self, url] (_, cgImage, _, result, _) in
            switch result {
            case .succeeded:
                guard let cgImage = cgImage else {
                    return
                }
                let generatedImage = UIImage(cgImage: cgImage)
                imageCache.setObject(generatedImage, forKey: url as AnyObject)
                DispatchQueue.main.sync {
                    if let indicator = self?.sd_imageIndicator {
                        indicator.stopAnimatingIndicator()
                    }
                    self?.image = generatedImage
                    completion()
                }
            case .failed:
                DispatchQueue.main.async {
                    if retryCount != 0 {
                        let newCount = retryCount - 1
                        self?.setThumbnailImage(forUrl: url, retryCount: newCount, completion: completion)
                    } else {
                        // Meh, seems it can't generate image :(
                        completion()
                    }
                }
            default:
                break
            }
        }
    }
    
    func setImageWithLoader(url: URL?) {
        if sd_imageIndicator == nil {
            sd_imageIndicator = SDWebImageActivityIndicator.large
        }
        sd_imageIndicator?.startAnimatingIndicator()
        sd_setImage(with: url, placeholderImage: nil, options: .progressiveLoad) { [weak self] _, error, _, _ in
            guard error == nil else {
                return
            }
            if let indicator = self?.sd_imageIndicator {
                indicator.stopAnimatingIndicator()
            }
        }
    }
}
