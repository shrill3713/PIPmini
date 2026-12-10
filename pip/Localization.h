#import <Foundation/Foundation.h>

FOUNDATION_EXPORT NSString * const PiPLanguagePreference;
FOUNDATION_EXPORT NSString *PiPAppName(void);
FOUNDATION_EXPORT NSArray<NSString *> *PiPLanguageCodes(void);
FOUNDATION_EXPORT void PiPConfigureLanguage(void);
FOUNDATION_EXPORT NSString *PiPLocalizedString(NSString *key);
#define L(key) PiPLocalizedString(key)
