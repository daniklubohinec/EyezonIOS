//
//  FPWCSApi2AudioManager.h
//  FPWCSApi2
//
//  Created by flashphoner on 15.02.2021.
//  Copyright © 2021 flashphoner. All rights reserved.
//
#import <Foundation/Foundation.h>
#import "MediaPlayer/MPVolumeView.h"
#import <CoreMedia/CMSampleBuffer.h>
#import <WebRTC/RTCAudioDeviceModule.h>

@class FPWCSApi2AudioManager;

@interface FPWCSApi2AudioManager : NSObject

- (float)getVolume;

- (void)muteAudio;

- (void)unmuteAudio;

- (void) useAudioModule:(BOOL) use;

- (RTCAudioDeviceModule *)getAudioModule;

@end
