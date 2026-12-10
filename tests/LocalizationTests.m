#import <Cocoa/Cocoa.h>
#import <objc/runtime.h>
#import "Localization.h"
#import "preferences.h"

// Link the production Preferences table without starting an AirPlay server.
void airplay_receiver_start(void) {}
void airplay_receiver_stop(void) {}

static NSUInteger promptCount, restartCount;
static NSAlert *restartAlert;
static NSModalResponse restartResponse = NSAlertSecondButtonReturn;
static NSModalResponse CaptureRestartAlert(id object, SEL command) {
  restartAlert = object;
  promptCount++;
  return restartResponse;
}
@interface TestPreferences : Preferences
@end
@implementation TestPreferences
- (void)restartForLanguageChange { restartCount++; }
@end

static void Check(BOOL condition, NSString *message) {
  if (!condition) { fprintf(stderr, "FAIL: %s\n", message.UTF8String); exit(1); }
}
static NSView *ValueControl(Preferences *panel, NSTableView *table, NSInteger row) {
  NSView *cell = [panel tableView:table viewForTableColumn:table.tableColumns[1] row:row];
  return cell.subviews.firstObject;
}

int main(int argc, const char *argv[]) {
  @autoreleasepool {
    NSString *requested = argc > 1 ? @(argv[1]) : @"en";
    NSString *expected = argc > 2 ? @(argv[2]) : @"Preferences";
    NSString *domain = NSBundle.mainBundle.bundleIdentifier ?: NSProcessInfo.processInfo.processName;
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults removePersistentDomainForName:domain];
    NSMutableDictionary *arguments = [NSMutableDictionary dictionary];
    if ([requested hasPrefix:@"system:"]) {
      arguments[@"AppleLanguages"] = @[[requested substringFromIndex:7]];
    } else {
      arguments[PiPLanguagePreference] = requested;
      arguments[@"AppleLanguages"] = @[@"ru"];
    }
    [defaults setVolatileDomain:arguments forName:NSArgumentDomain];
    PiPConfigureLanguage();
    Check([L(@"Preferences") isEqualToString:expected], @"Selected/system language lookup");
    Check([L(@"test.missing.key") isEqualToString:@"test.missing.key"], @"Unknown-key fallback");
    if ([requested isEqualToString:@"ru"]) Check([L(@"OK") isEqualToString:@"OK"], @"Missing translation falls back to English");
    [NSApplication sharedApplication];
    Preferences *panel = [[TestPreferences alloc] init];
    Check([panel.title isEqualToString:[NSString stringWithFormat:L(@"%@ Preferences"), PiPAppName()]], @"Localized panel title");
    NSScrollView *scroll = (NSScrollView *)panel.contentView.subviews.firstObject;
    NSTableView *table = scroll.documentView;
    Check(table.numberOfRows >= 14, @"Original AirPlay and capture preferences remain");
    for (NSInteger row = 0; row < table.numberOfRows; row++) {
      for (NSInteger col = 0; col < 2; col++) {
        NSView *cell = [panel tableView:table viewForTableColumn:table.tableColumns[col] row:row];
        NSView *control = cell.subviews.firstObject;
        Check(control != nil, @"Every preference row has its original label/control");
        if ([control isKindOfClass:NSControl.class]) {
          Check(control.intrinsicContentSize.width <= table.tableColumns[col].width - 26,
                @"Translated preference text fits its column");
        }
      }
    }
    [panel.contentView layoutSubtreeIfNeeded];
    [table scrollRowToVisible:table.numberOfRows - 1];
    [panel focusLanguageSelector];
    Check(NSContainsRect(table.visibleRect, [table frameOfCellAtColumn:1 row:0]), @"Language shortcut reveals the first row after scrolling");
    Check([panel.firstResponder isKindOfClass:NSPopUpButton.class], @"Language shortcut focuses the picker");
    Check([PiPAppName() isEqualToString:@"PIPmini"], @"Settings identify the renamed app");
    NSPopUpButton *language = (NSPopUpButton *)ValueControl(panel, table, 0);
    Check(language.numberOfItems == 7, @"System Default plus six languages");
    // Startup arguments select the language for this test. Subsequent actions
    // use an ordinary saved preference, as in the shipping app.
    NSMutableDictionary *actionArguments = [[defaults volatileDomainForName:NSArgumentDomain] mutableCopy];
    [actionArguments removeObjectForKey:PiPLanguagePreference];
    [defaults setVolatileDomain:actionArguments forName:NSArgumentDomain];
    if (![requested hasPrefix:@"system:"]) [defaults setObject:requested forKey:PiPLanguagePreference];
    Method modal = class_getInstanceMethod(NSAlert.class, @selector(runModal));
    IMP originalModal = method_setImplementation(modal, (IMP)CaptureRestartAlert);
    NSString *pending = [requested isEqualToString:@"zh-Hans"] ? @"ja" : @"zh-Hans";
    [language selectItemAtIndex:[pending isEqualToString:@"ja"] ? 4 : 2];
    [NSApp sendAction:language.action to:language.target from:language];
    Check(promptCount == 1 && restartCount == 0, @"Language change prompts and Later does not restart");
    Check([restartAlert.messageText isEqualToString:[NSString stringWithFormat:L(@"Restart %@?"), PiPAppName()]], @"Restart prompt identifies the app in the current language");
    Check([restartAlert.buttons[0].title isEqualToString:L(@"Restart Now")] && [restartAlert.buttons[1].title isEqualToString:L(@"Later")], @"Localized restart choices");
    Check([[[defaults persistentDomainForName:domain] objectForKey:PiPLanguagePreference] isEqualToString:pending], @"Later preserves the saved language");
    Check([L(@"Preferences") isEqualToString:expected], @"Later preserves the running UI language");
    [NSApp sendAction:language.action to:language.target from:language];
    Check(promptCount == 1, @"Selecting the saved language again does not prompt");
    restartResponse = NSAlertFirstButtonReturn;
    [language selectItemAtIndex:5]; // Korean is different from either pending choice.
    [NSApp sendAction:language.action to:language.target from:language];
    Check(promptCount == 2 && restartCount == 1, @"Restart Now invokes relaunch after saving the change");
    Check([[defaults stringForKey:PiPLanguagePreference] isEqualToString:@"ko"], @"Restart Now stores the selected language first");
    restartResponse = NSAlertSecondButtonReturn;
    [language selectItemAtIndex:0];
    [NSApp sendAction:language.action to:language.target from:language];
    Check([defaults persistentDomainForName:domain][PiPLanguagePreference] == nil && promptCount == 3, @"System Default clears override and prompts");
    [NSApp sendAction:language.action to:language.target from:language];
    Check(promptCount == 3, @"Unchanged System Default does not prompt");
    method_setImplementation(modal, originalModal);

    NSPopUpButton *scale = (NSPopUpButton *)ValueControl(panel, table, 4);
    Check(scale.numberOfItems == 4, @"Original AirPlay scale choices");
    NSMenuItem *defaultScale = scale.itemArray[3];
    Check([defaultScale.title isEqualToString:L(@"Default")], @"Translated scale label");
    [NSApp sendAction:defaultScale.action to:defaultScale.target from:defaultScale];
    Check([(NSNumber *)getPref(@"airplay_scale_factor") integerValue] == 3, @"Translated selection keeps original numeric index");
    Check([(NSString *)getPrefOption(@"airplay_scale_factor") isEqualToString:@"Default"], @"Model option remains untranslated");
    NSPopUpButton *quality = (NSPopUpButton *)ValueControl(panel, table, 6);
    NSMenuItem *high = quality.itemArray[2];
    [NSApp sendAction:high.action to:high.target from:high];
    Check([(NSNumber *)getPref(@"airplay_sender_quality") integerValue] == 2, @"Translated quality keeps original index");
    Check([(NSString *)getPrefOption(@"airplay_sender_quality") isEqualToString:@"High"], @"Raw quality model is unchanged");
    [panel close];
    [defaults removePersistentDomainForName:domain];
    printf("PASS: %s localization, fallback, layout, picker and original preference values\n", requested.UTF8String);
  }
  return 0;
}
