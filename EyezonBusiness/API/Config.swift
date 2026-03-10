//
//  config.swift
//  EyezonBusiness
//
//  Created by  MoreBlood on 7/27/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

let RU_SERVERS = (api: "https://serverru.eyezon.online/api", publishingStream: "https://recordsru.eyezon.online", stream: "wss://wssru.eyezon.online")
let EU_SERVERS = (api: "https://servereu.eyezon.online/api", publishingStream: "https://recordseu.eyezon.online", stream: "wss://wsseu.eyezon.online")
let US_SERVERS = (api: "https://serverus.eyezon.online/api", publishingStream: "https://recordsus.eyezon.online", stream: "wss://wssus.eyezon.online")
let SANDBOX_SERVERS = (api: "https://serversandbox.eyezon.online/api", publishingStream: "https://recordssandbox.eyezon.online", stream: "wss://wsssandbox.eyezon.online")

let EU_SERVERS2 =  (api: "https://newserver.witheyezon.com", publishingStream: "https://recordseu.eyezon.online", stream: "wss://wsseu.eyezon.online")
let SANDBOX_SERVERS2 = (api: "https://eu-sandbox-server1.ezn.live", publishingStream: "https://recordssandbox.eyezon.online", stream: "wss://wsssandbox.eyezon.online")

var BASE_HOST = RU_SERVERS.api
var SCHEME = "http"
var TOKEN: String? = "token"

var streamConnectURL = RU_SERVERS.stream
var publishingStreamURL = RU_SERVERS.publishingStream

var newAppStoreVersionAlertShown = false

let RTMP_HOST = "rtmp://176.9.29.30:1935/"
let RTMP_MEDIA_HOST = "https://static.eyezon.app/"

let GOOGLE_PLACES_API_KEY = "AIzaSyB4Kj82oh3gxTEoisilvXRGRWivTIHK7Vc"
let MIN_BITRATE = 150000
