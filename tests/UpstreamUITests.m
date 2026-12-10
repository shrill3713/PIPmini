#import <Cocoa/Cocoa.h>
#import <objc/runtime.h>
#import "window.h"
#import "cgs.h"
#import "Localization.h"
#import "HLSPlayer.h"

static BOOL allowed;
static NSUInteger requests;
static NSMenu *menu;
static NSAlert *alert;
static NSURL *settingsURL;

bool PiPTestPermission(void) { return allowed; }
bool PiPTestRequestPermission(void) { requests++; return NO; }
CFArrayRef PiPTestWindowList(CGWindowListOption options, CGWindowID windowID) {
  NSArray *windows = @[@{(__bridge id)kCGWindowLayer: @0,
    (__bridge id)kCGWindowOwnerName: @"User app", (__bridge id)kCGWindowName: @"Original window title",
    (__bridge id)kCGWindowNumber: @42, (__bridge id)kCGWindowOwnerPID: @(getpid() + 100000),
    (__bridge id)kCGWindowBounds: @{@"X": @0, @"Y": @0, @"Width": @640, @"Height": @480}}];
  return (__bridge_retained CFArrayRef)windows;
}
CFArrayRef PiPTestSpaces(CGSConnectionID connection, CGSSpaceMask mask, CFArrayRef windows) {
  return (__bridge_retained CFArrayRef)@[@1];
}
static void CaptureMenu(id object, SEL command, NSMenu *value, NSEvent *event, NSView *view) { menu = value; }
static NSInteger CaptureAlert(id object, SEL command) { alert = object; return NSAlertFirstButtonReturn; }
static BOOL CaptureSettings(id object, SEL command, NSURL *url) { settingsURL = url; return YES; }
static void Check(BOOL condition, NSString *message) {
  if (!condition) { fprintf(stderr, "FAIL: %s\n", message.UTF8String); exit(1); }
}

int main(int argc, const char *argv[]) {
  @autoreleasepool {
    NSString *code = argc > 1 ? @(argv[1]) : @"en";
    [NSUserDefaults.standardUserDefaults setVolatileDomain:@{PiPLanguagePreference: code} forName:NSArgumentDomain];
    PiPConfigureLanguage();
    [NSApplication sharedApplication];
    Method popup = class_getClassMethod(NSMenu.class, @selector(popUpContextMenu:withEvent:forView:));
    Method modal = class_getInstanceMethod(NSAlert.class, @selector(runModal));
    Method workspace = class_getInstanceMethod(NSWorkspace.class, @selector(openURL:));
    IMP oldPopup = method_setImplementation(popup, (IMP)CaptureMenu);
    IMP oldModal = method_setImplementation(modal, (IMP)CaptureAlert);
    IMP oldWorkspace = method_setImplementation(workspace, (IMP)CaptureSettings);
    Window *window = [[Window alloc] initWithAirplay:NO andTitle:nil];
    [window rightMouseDown:nil];
    Check(requests == 1 && menu == nil, @"Upstream permission request occurs before source enumeration");
    Check([alert.messageText isEqualToString:[NSString stringWithFormat:L(@"%@ needs %s permission. Please enable it in System Settings."), PiPAppName(), "ScreenCapture"]], @"Permission alert is localized");
    Check([settingsURL.absoluteString isEqualToString:@"x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"], @"Original settings destination preserved");
    allowed = YES;
    [window rightMouseDown:nil];
    Check([menu itemWithTitle:L(@"Display")].submenu.numberOfItems > 0, @"Display menu appears after permission");
    NSMenu *windows = [menu itemWithTitle:L(@"Window")].submenu;
    Check(windows.numberOfItems == 1, @"Window source remains available");
    Check([windows.itemArray[0].title isEqualToString:@"User app - Original window title"], @"Source app/window names remain unchanged");
    Check([menu itemWithTitle:L(@"Stream HLS")].action == @selector(loadHLSStream:), @"HLS menu retains original action");
    [window performSelector:@selector(loadHLSStream:) withObject:nil];
    NSView *overlay = window.contentView.subviews.lastObject;
    NSPredicate *buttons = [NSPredicate predicateWithBlock:^BOOL(id view, NSDictionary *bindings) { return [view isKindOfClass:NSButton.class]; }];
    NSArray<NSButton *> *controls = [overlay.subviews filteredArrayUsingPredicate:buttons];
    Check(controls.count == 2, @"Original HLS input controls remain");
    Check([controls[0].title isEqualToString:L(@"Cancel")] && [controls[1].title isEqualToString:L(@"Load")], @"HLS button labels localized");
    Check(NSMaxX(controls[1].frame) <= NSMinX(controls[0].frame), @"Translated HLS buttons do not overlap");
    Check(controls[0].frame.size.width >= controls[0].intrinsicContentSize.width, @"Translated Cancel label fits");
    Check(controls[1].frame.size.width >= controls[1].intrinsicContentSize.width, @"Translated Load label fits");
    HLSPlayer *player = [[HLSPlayer alloc] init];
    NSDictionary *automatic = [player getAvailableQualities].firstObject;
    Check([automatic[@"name"] isEqualToString:@"Automatic"] && [automatic[@"resolution"] isEqualToString:@"Auto"], @"HLS model identifiers are unchanged");
    [window close];
    method_setImplementation(popup, oldPopup);
    method_setImplementation(modal, oldModal);
    method_setImplementation(workspace, oldWorkspace);
    printf("PASS: %s upstream permission flow, Display/Window/HLS menus, unchanged source names and localized HLS controls\n", code.UTF8String);
  }
  return 0;
}
