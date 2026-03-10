//
//  Attachment.swift
//  EyezonBusiness
//
//  Created by  MoreBlood on 7/27/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

enum AttachmentType: String, Codable, Hashable {
    case Video = "VIDEO"
    case Audio = "AUDIO"
    case Stream = "STREAM"
    case Photo = "PHOTO"
    case Document = "DOCUMENT"
    case Link = "LINK"
    case Good = "GOOD"
    case Geo = "GEO"
}

class Attachment: Codable {
    
    var updatedAt: String = ""
    var createdAt: String = ""
    var type: AttachmentType = .Photo
    var src: URL = URL.init(fileURLWithPath: "") {
        didSet {
            if type == .Audio {
                DispatchQueue.global(qos: .background).async { [weak self] in
                    self?.download()
                }
            }
        }
    }
    var thumbnail: URL?
    var message: String = ""
    var _id: String = ""
    var localPath: URL?
    
    init() {}
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        _id = try container.decode(String.self, forKey: ._id)
        updatedAt = (try? container.decode(String.self, forKey: .updatedAt)) ?? ""
        createdAt = (try? container.decode(String.self, forKey: .createdAt)) ?? ""
        type = (try? container.decode(AttachmentType.self, forKey: .type)) ?? .Photo
        src = try container.decode(URL.self, forKey: .src)
        thumbnail = try? container.decode(URL.self, forKey: .thumbnail)
        message = (try? container.decode(String.self, forKey: .message)) ?? ""
        if type == .Audio {
            DispatchQueue.global(qos: .background).async { [weak self] in
                self?.download()
            }
        }
    }
    
    private func download() {
        guard let docDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return
        }
        let file: String = {
            if message.isEmpty {
                return src.lastPathComponent
            }
            return "\(message)_\(src.lastPathComponent)"
        }()
        let filePath = docDir.appendingPathComponent(file)
        
        let request = URLRequest(url: src)
        let task = URLSession.shared.dataTask(with: request) { [weak self] data, _, error in
            guard error == nil, let data = data else {
                return
            }
            FileManager.default.createFile(atPath: filePath.path, contents: data, attributes: [:])
            self?.localPath = filePath
        }
        task.resume()
    }
}

extension Attachment: Hashable {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(updatedAt)
        hasher.combine(createdAt)
        hasher.combine(type)
        hasher.combine(src)
        hasher.combine(thumbnail)
        hasher.combine(message)
        hasher.combine(_id)
    }
    
    public static func == (lhs: Attachment, rhs: Attachment) -> Bool {
        if lhs === rhs {
            return true
        }
        if lhs.updatedAt != rhs.updatedAt {
            return false
        }
        if lhs.createdAt != rhs.createdAt {
            return false
        }
        if lhs.type != rhs.type {
            return false
        }
        if lhs.src != rhs.src {
            return false
        }
        if lhs.thumbnail != rhs.thumbnail {
            return false
        }
        if lhs.message != rhs.message {
            return false
        }
        if lhs._id != rhs._id {
            return false
        }
        return true
    }
}
