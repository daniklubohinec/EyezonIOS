
#import <Foundation/Foundation.h>
//API errors

FOUNDATION_EXPORT NSString *const FPWCSApi2ErrorDomain;

typedef NS_ENUM(NSInteger, FPWCSApi2Error) {
    FPWCSApi2ErrorInvalidInput = 1000,
    FPWCSApi2ErrorBadSessionState,
    FPWCSApi2ErrorBadStreamState
};
