//
// Created by Pavel Kuhayeu on 10/24/19.
// Copyright (c) 2019 Eyezon. All rights reserved.
//

import Photos
import FirebaseStorage
import SDWebImage
import RxSwift
import Alamofire
import RxAlamofire

class FileUploader {
    
    static let shared = FileUploader()
    
    lazy var storageRef: StorageReference = Storage.storage().reference()
    
    enum FilerUploaderErrors: Error {
        case imageCompressionError
        case downloadURLError
    }
    
    func uploadVideo(_ videoReferenceURL: URL, dialogId: String) -> Single<(videoURL: URL, thumbnailURL: URL)> {
        return Single<(videoURL: URL, thumbnailURL: URL)>.create { [videoReferenceURL] single -> Disposable in
            let meta = StorageMetadata()
            meta.contentType = "image/jpg"
            
            let date = Int32(Date.timeIntervalSinceReferenceDate)
            
            let pathVideo = "\(dialogId)/videos/\(date)\(videoReferenceURL.lastPathComponent)"  // "\(self.FB_PATH)/\(date)_video\(videoReferenceURL.lastPathComponent)"
            let pathThumb = "\(dialogId)/thumb/\(date).jpg"
            
            encodeVideo(videoURL: videoReferenceURL) { [weak self] (compressedVideoURL, thumbnailImage) -> Void in
                guard let strongSelf = self else { return }
                DispatchQueue.main.async {
                    if let URL = compressedVideoURL {
                        strongSelf.storageRef.child(pathVideo).putFile(from: URL, metadata: nil, completion: { [pathVideo] (_, error) in
                            if let error = error {
                                single(.failure(error))
                                return
                            }
                            guard let compressedImage = thumbnailImage.jpegData(compressionQuality: 0.9) else {
                                single(.failure(FilerUploaderErrors.imageCompressionError))
                                return
                            }
                            
                            strongSelf.storageRef.child(pathVideo).downloadURL(completion: { (url, error) in
                                guard let videoURL = url else {
                                    single(.failure(FilerUploaderErrors.downloadURLError))
                                    return
                                }
                                strongSelf.storageRef.child(pathThumb).putData(compressedImage, metadata: meta) { [pathThumb] (_, error) in
                                    if let error = error {
                                        single(.failure(error))
                                        return
                                    }
                                    strongSelf.storageRef.child(pathThumb).downloadURL(completion: { (url, _) in
                                        guard  let thumbURL = url else {
                                            single(.failure(FilerUploaderErrors.downloadURLError))
                                            return
                                        }
                                        SDImageCache.shared.store(thumbnailImage, forKey: thumbURL.absoluteString, toDisk: true, completion: nil)
                                        single(.success((videoURL: videoURL, thumbnailURL: thumbURL)))
                                    })
                                }
                                
                            })
                        })
                    }
                }
            }
            return Disposables.create()
        }
    }
    
    func uploadAudio(_ audioReferenceURL: URL, dialogId: String) -> Single<URL> {
        
        return Single<URL>.create { [audioReferenceURL] single -> Disposable in
            
            let date = Int32(Date.timeIntervalSinceReferenceDate)
            
            let pathAudio = "\(dialogId)/voices/\(date).mp4"
            
            var uploadTask: StorageUploadTask?
            
            encodeAudio(audioURL: audioReferenceURL) { [weak self] (compressedAudioURL) -> Void in
                guard let strongSelf = self else { return }
                DispatchQueue.main.async {
                    if let URL = compressedAudioURL {
                        uploadTask = strongSelf.storageRef.child(pathAudio).putFile(from: URL, metadata: nil, completion: { [pathAudio] (_, error) in
                            if let error = error {
                                single(.failure(error))
                                return
                            }
                            
                            strongSelf.storageRef.child(pathAudio).downloadURL(completion: { (url, _) in
                                guard let audioURL = url else {
                                    single(.failure(FilerUploaderErrors.downloadURLError))
                                    return
                                }
                                single(.success(audioURL))
                            })
                        })
                        
                    }
                }
            }
            return Disposables.create {
                uploadTask?.cancel()
                uploadTask?.removeAllObservers()
            }
        }
    }
    
    func uploadPhotoWithProgress(_ photoReference: UIImage, dialogId: String) -> Observable<(URL?, Progress?)> {
        return Observable<(URL?, Progress?)>.create { [photoReference] observable -> Disposable in
            let meta = StorageMetadata()
            meta.contentType = "image/jpg"
            
            let date = Int32(Date.timeIntervalSinceReferenceDate)
            let path = "\(dialogId)/photos/\(date).jpg"
            
            guard let compressedImage = photoReference.jpegData(compressionQuality: 0.9) else {
                observable.onError(FilerUploaderErrors.imageCompressionError)
                return Disposables.create()
            }
            
            let task = self.storageRef.child(path).putData(compressedImage, metadata: meta, completion: { [path] (_, error) in
                if let error = error {
                    observable.onError(error)
                    return
                }
                self.storageRef.child(path).downloadURL(completion: { (url, _) in
                    guard let url = url else {
                        observable.onError(FilerUploaderErrors.downloadURLError)
                        return
                    }
                    observable.onNext((url, nil))
                    observable.onCompleted()
                    
                    SDImageCache.shared.store(photoReference, forKey: url.absoluteString, toDisk: true, completion: nil)
                })
            })
            
            task.observe(.progress) { snapshot in
                observable.onNext((nil, snapshot.progress))
            }
            
            return Disposables.create {
                task.cancel()
                task.removeAllObservers()
            }
        }
    }
    
    func uploadPhoto(_ photoReference: UIImage, dialogId: String) -> Single<URL> {
        return Single<URL>.create { [photoReference] single -> Disposable in
            let meta = StorageMetadata()
            meta.contentType = "image/jpg"
            
            let date = Int32(Date.timeIntervalSinceReferenceDate)
            
            let path = "\(dialogId)/photos/\(date).jpg"
            
            guard let compressedImage = photoReference.jpegData(compressionQuality: 0.9) else {
                single(.failure(FilerUploaderErrors.imageCompressionError))
                return Disposables.create()
            }
            
            self.storageRef.child(path).putData(compressedImage, metadata: meta, completion: { [path] (_, error) in
                if let error = error {
                    single(.failure(error))
                    return
                }
                self.storageRef.child(path).downloadURL(completion: { (url, _) in
                    guard let url = url else {
                        single(.failure(FilerUploaderErrors.downloadURLError))
                        return
                    }
                    single(.success(url))
                    
                    SDImageCache.shared.store(photoReference, forKey: url.absoluteString, toDisk: true, completion: nil)
                })
            })
            return Disposables.create()
        }
    }
}
