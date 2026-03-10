//
//  FPWCSCameraVideoCapturer.h
//  FPWCSApi2
//
//  Created by flashphoner on 09.10.2020.
//  Copyright © 2020 flashphoner. All rights reserved.
//
#import <Foundation/Foundation.h>
#import <AVFoundation/AVFoundation.h>

#import <WebRTC/RTCMacros.h>
#import <WebRTC/RTCVideoCapturer.h>
#import "FPWCSApi2Model.h"
NS_ASSUME_NONNULL_BEGIN


// Camera capture that implements RTCVideoCapturer. Delivers frames to a RTCVideoCapturerDelegate
// (usually RTCVideoSource).
@interface FPWCSCameraVideoCapturer : RTCVideoCapturer<FPWCSVideoCapturer>

// Capture session that is used for capturing. Valid from initialization to dealloc.
@property(readonly, nonatomic) AVCaptureSession *captureSession;

// Returns list of available capture devices that support video capture.
+ (NSArray<AVCaptureDevice *> *)captureDevices;
// Returns list of formats that are supported by this class for this device.
+ (NSArray<AVCaptureDeviceFormat *> *)supportedFormatsForDevice:(AVCaptureDevice *)device;

@end

NS_ASSUME_NONNULL_END
