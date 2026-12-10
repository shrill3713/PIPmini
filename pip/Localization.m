#import "Localization.h"

NSString * const PiPLanguagePreference = @"uiLanguage";

NSString *PiPAppName(void) {
  return [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleDisplayName"] ?: @"PIPmini";
}

NSArray<NSString *> *PiPLanguageCodes(void) {
  return @[@"en", @"zh-Hans", @"zh-Hant", @"ja", @"ko", @"ru"];
}

void PiPConfigureLanguage(void) {
  NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
  NSString *code = [defaults stringForKey:PiPLanguagePreference];
  if ([PiPLanguageCodes() containsObject:code]) {
    // Override only this process, preserving macOS's per-app preference for
    // when the user switches back to System Default.
    NSMutableDictionary *arguments = [[defaults volatileDomainForName:NSArgumentDomain] mutableCopy];
    arguments[@"AppleLanguages"] = @[code, @"en"];
    [defaults setVolatileDomain:arguments forName:NSArgumentDomain];
  }
}

NSString *PiPLocalizedString(NSString *key) {
  static NSBundle *selected, *english;
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    NSBundle *main = NSBundle.mainBundle;
    NSString *code = [NSUserDefaults.standardUserDefaults stringForKey:PiPLanguagePreference];
    if (![PiPLanguageCodes() containsObject:code]) {
      code = [NSBundle preferredLocalizationsFromArray:PiPLanguageCodes()
                                      forPreferences:NSLocale.preferredLanguages].firstObject ?: @"en";
    }
    // Xcode uses Resources/*.lproj. The upstream command-line builds copy the
    // same directories beside the executable, which is their main bundle root.
    selected = [NSBundle bundleWithPath:[main pathForResource:code ofType:@"lproj"]];
    english = [NSBundle bundleWithPath:[main pathForResource:@"en" ofType:@"lproj"]];
  });
  NSString *fallback = [english localizedStringForKey:key value:key table:nil] ?: key;
  return [selected localizedStringForKey:key value:fallback table:nil] ?: fallback;
}
