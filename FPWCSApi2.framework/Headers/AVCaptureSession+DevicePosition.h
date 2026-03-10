//
//  AVCaptureSession+DevicePosition.h.h
//  FPWCSApi2
//
//  Created by flashphoner on 09.10.2020.
//  Copyright © 2020 flashphoner. All rights reserved.
//

#import <AVFoundation/AVFoundation.h>
#import <CoreMedia/CoreMedia.h>

NS_ASSUME_NONNULL_BEGIN

@interface AVCaptureSession (DevicePosition)

// Check the image's EXIF for the camera the image came from.
+ (AVCaptureDevicePosition)devicePositionForSampleBuffer:(CMSampleBufferRef)sampleBuffer;

@end

NS_ASSUME_NONNULL_END
