#import "Localization.h"
//
//  preferences.m
//  PiP
//
//  Created by Amit Verma on 28/04/22.
//  Copyright © 2022 boggyb. All rights reserved.
//

#import "preferences.h"
#import <QuartzCore/QuartzCore.h>
#if __has_include(<ScreenCaptureKit/ScreenCaptureKit.h>)
#import <ScreenCaptureKit/ScreenCaptureKit.h>
#endif

Preferences* global_pref = nil;

typedef enum{
  OptionTypeNumber,
  OptionTypeLanguage,
  OptionTypeSelect,
  OptionTypeCheckBox,
  OptionTypeTextInput,
} OptionType;

#define OPTION(name, text, type, options, value, desc) \
  @{@"name": @#name, @"text": @text, @"type": [NSNumber numberWithInt:OptionType##type], @"options": options, @"value": value, @"desc": desc}

static NSArray* getPrefsArray(void){
  NSMutableArray* prefs = [NSMutableArray arrayWithArray:@[
    OPTION(uiLanguage, "UI language (restart required)", Language, [NSNull null], @0, [NSNull null]),
    OPTION(hidpi, "Use HiDPI mode", CheckBox, [NSNull null], @1, @"on supported displays"),
    OPTION(renderer, "Display Renderer", Select, (@[@"Metal", @"Opengl"]), [NSNumber numberWithInt:DisplayRendererTypeOpenGL], [NSNull null]),
    #ifndef NO_AIRPLAY
    OPTION(airplay, "AirPlay Receiver", CheckBox, [NSNull null], @0, @"Use PiP as Airplay receiver"),
    OPTION(airplay_scale_factor, "AirPlay Scale factor", Select, (@[@"1.00", @"2.00", @"3.00", @"Default"]), @3, [NSNull null]),
    OPTION(airplay_sender, "AirPlay Sender", CheckBox, [NSNull null], @0, @"Enable AirPlay mirroring to other devices"),
    OPTION(airplay_sender_quality, "Mirroring Quality", Select, (@[@"Low", @"Medium", @"High"]), @1, @"Video quality preset for mirroring"),
    OPTION(airplay_sender_audio, "Mirror Audio", CheckBox, [NSNull null], @1, @"Include audio when mirroring"),
    #endif
    OPTION(wfilter_null_title, "Exclude windows", CheckBox, [NSNull null], @0, @"when title is null"),
    OPTION(wfilter_epmty_title, "Exclude windows", CheckBox, [NSNull null], @0, @"when title is empty"),
    OPTION(wfilter_floating, "Exclude windows", CheckBox, [NSNull null], @1, @"that are floating"),
    OPTION(wfilter_desktop_elemnts, "Exclude windows", CheckBox, [NSNull null], @1, @"that are desktop elements"),
    OPTION(mouse_capture, "Show mouse cursor", CheckBox, [NSNull null], @0, @"when pipping screen"),
  ]];

  // Add ScreenCaptureKit option only on macOS 12.3+
  if (@available(macOS 12.3, *)) {
    #if __has_include(<ScreenCaptureKit/ScreenCaptureKit.h>)
    // ScreenCaptureKit headers are available, check if class is available at runtime
    NSLog(@"SCStream class: %@", [SCStream class]);
    if ([SCStream class] != nil) {
      [prefs addObject:OPTION(use_screencapturekit, "Use ScreenCaptureKit", CheckBox, [NSNull null], @1, @"for window capture (macOS 12.3+)")];
    }
    #endif
  }

  return prefs;
}

static NSDictionary* getDefaultPrefs(void){
  NSMutableDictionary* prefs = [[NSMutableDictionary alloc] init];
  for(NSDictionary* opt in getPrefsArray()) [prefs setObject:opt forKey:opt[@"name"]];
  return prefs;
}

void setPref(NSString* key, NSObject* val){
//  NSLog(@"setPref %@ -> %@", key, val);
  [[NSUserDefaults standardUserDefaults] setObject:val forKey:key];
}

NSObject* getPref(NSString* key){
  NSObject* val = [[NSUserDefaults standardUserDefaults] objectForKey:key];
  if(!val) val = getDefaultPrefs()[key][@"value"];
//  NSLog(@"getPref %@ -> %@", key, val);
  return val;
}

NSObject* getPrefOption(NSString* key){
  NSArray* options = getDefaultPrefs()[key][@"options"];
  return [options objectAtIndex:[(NSNumber*)getPref(key) intValue]];
}

@implementation Preferences{
  NSViewController* nvc;
  NSArray* opts;
  NSTableView* preferencesTable;
}

-(id)init{
  self = [super
          initWithContentRect:NSMakeRect(0, 0, 450, 230)
          styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskNonactivatingPanel
          backing:NSBackingStoreBuffered defer:YES
  ];
  self.delegate = self;
  self.level = NSFloatingWindowLevel;
  self.collectionBehavior = NSWindowCollectionBehaviorManaged | NSWindowCollectionBehaviorParticipatesInCycle;
  [self setTitle:[NSString stringWithFormat:L(@"%@ Preferences"), PiPAppName()]];

  opts = getPrefsArray();
  // Keep the existing two-column Preferences table; size its columns for the
  // translated labels instead of clipping them to the original English width.
  CGFloat labelWidth = 180, valueWidth = 240;
  NSDictionary *font = @{NSFontAttributeName: [NSFont systemFontOfSize:NSFont.systemFontSize]};
  for (NSDictionary *option in opts) {
    labelWidth = MAX(labelWidth, [L(option[@"text"]) sizeWithAttributes:font].width + 32);
    if ([option[@"desc"] isKindOfClass:NSString.class]) {
      valueWidth = MAX(valueWidth, [L(option[@"desc"]) sizeWithAttributes:font].width + 56);
    }
  }
  CGFloat idealWidth = labelWidth + valueWidth + 20;
  [self setContentSize:NSMakeSize(MIN(idealWidth, NSScreen.mainScreen.visibleFrame.size.width - 48), 300)];

  NSScrollView* scrollView = [[NSScrollView alloc] init];
  scrollView.hasHorizontalScroller = true;
  scrollView.hasVerticalScroller = true;
  scrollView.contentInsets = NSEdgeInsetsMake(0,0,0,0);
  scrollView.automaticallyAdjustsContentInsets = false;
  scrollView.translatesAutoresizingMaskIntoConstraints = false;

  NSView* rootView = [[NSView alloc] init];
  [rootView addSubview:scrollView];

  for(NSInteger attr = NSLayoutAttributeLeft; attr <= NSLayoutAttributeBottom; attr++){
    [rootView addConstraint:[NSLayoutConstraint constraintWithItem:scrollView attribute:attr relatedBy:NSLayoutRelationEqual toItem:rootView attribute:attr multiplier:1 constant:0]];
  }

//  NSDictionary *viewBindings = NSDictionaryOfVariableBindings(rootView,scrollView);
//  [rootView addConstraints: [NSLayoutConstraint constraintsWithVisualFormat:@"H:|-(0)-[scrollView]-(0)-|" options:0 metrics:nil views:viewBindings]];
//  [rootView addConstraints: [NSLayoutConstraint constraintsWithVisualFormat:@"V:|-(0)-[scrollView]-(0)-|" options:0 metrics:nil views:viewBindings]];

  NSTableView* tableView = [[NSTableView alloc] init];;
  preferencesTable = tableView;
  tableView.frame = NSMakeRect(0, 0, labelWidth + valueWidth, opts.count * 28);
  tableView.rowHeight = 28;
  tableView.headerView.hidden = true;
  tableView.delegate = self;
  tableView.dataSource = self;
  tableView.headerView = nil;
  tableView.intercellSpacing = NSMakeSize(0,0);
  tableView.translatesAutoresizingMaskIntoConstraints = YES;
  tableView.layer.borderWidth = 0;

//  tableView.allowsColumnResizing = true;
//  tableView.usesAutomaticRowHeights = YES;
  tableView.columnAutoresizingStyle = NSTableViewNoColumnAutoresizing;

  NSTableColumn *labelColumn = [[NSTableColumn alloc] initWithIdentifier:@"option"];
  labelColumn.width = labelWidth;
  [tableView addTableColumn:labelColumn];
  NSTableColumn *valueColumn = [[NSTableColumn alloc] initWithIdentifier:@"value"];
  valueColumn.width = valueWidth;
  [tableView addTableColumn:valueColumn];

  scrollView.documentView = tableView;

  rootView.translatesAutoresizingMaskIntoConstraints = false;
//  [rootView addConstraint:[NSLayoutConstraint constraintWithItem:rootView attribute:NSLayoutAttributeWidth relatedBy:NSLayoutRelationEqual toItem:nil attribute:NSLayoutAttributeNotAnAttribute multiplier:1 constant:450]];

  [self setContentView:rootView];

  NSSize windowSize = [self frame].size;
  NSSize screenSize = [[self screen] visibleFrame].size;
  NSPoint point = NSMakePoint(screenSize.width/2 - windowSize.width/2, screenSize.height/2 - windowSize.height/2);
  [self setFrameOrigin:point];

  return self;
}

- (void)focusLanguageSelector {
  [self.contentView layoutSubtreeIfNeeded];
  [preferencesTable scrollRowToVisible:0];
  [preferencesTable scrollRectToVisible:[preferencesTable frameOfCellAtColumn:1 row:0]];
  NSTableCellView *cell = [preferencesTable viewAtColumn:1 row:0 makeIfNecessary:YES];
  [self makeFirstResponder:cell.subviews.firstObject];
}

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tableView{
  return opts.count;
}

- (void)onCheck:(NSButton*)sender{
//  NSLog(@"onCheck: %@ -> %ld", sender.identifier, sender.state);
  setPref(sender.identifier, [NSNumber numberWithLong:sender.state]);
  #ifndef NO_AIRPLAY
  void airplay_receiver_start(void);
  void airplay_receiver_stop(void);
  if([sender.identifier isEqual:@"airplay"]){
    if(sender.state) airplay_receiver_start();
    else airplay_receiver_stop();
  }
  #endif
}

- (void)onSelect:(NSMenuItem*)sender{
  // Tags are stable upstream option indices; translated titles are display only.
  setPref(sender.identifier, @(sender.tag));
}

- (void)restartForLanguageChange {
  [NSUserDefaults.standardUserDefaults synchronize];
  NSBundle *bundle = NSBundle.mainBundle;
  BOOL isAppBundle = [bundle.bundleURL.pathExtension isEqualToString:@"app"];
  NSString *destination = isAppBundle ? bundle.bundlePath : bundle.executablePath;

  // A separate process waits for normal shutdown, including AirPlay cleanup,
  // before reopening this exact build. Arguments are passed separately so app
  // paths containing spaces or shell metacharacters are safe.
  NSTask *helper = [[NSTask alloc] init];
  helper.executableURL = [NSURL fileURLWithPath:@"/bin/sh"];
  NSString *script = @"while /bin/kill -0 \"$1\" 2>/dev/null; do /bin/sleep 0.1; done; "
     "if [ \"$3\" = app ]; then exec /usr/bin/open -n \"$2\"; else exec \"$2\"; fi";
  helper.arguments = @[@"-c", script, @"pipmini-relaunch", [NSString stringWithFormat:@"%d", NSProcessInfo.processInfo.processIdentifier],
    destination, isAppBundle ? @"app" : @"executable"];
  helper.standardInput = NSFileHandle.fileHandleWithNullDevice;
  helper.standardOutput = NSFileHandle.fileHandleWithNullDevice;
  helper.standardError = NSFileHandle.fileHandleWithNullDevice;
  NSError *error = nil;
  if (![helper launchAndReturnError:&error]) {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = [NSString stringWithFormat:L(@"Unable to restart %@"), PiPAppName()];
    alert.informativeText = [NSString stringWithFormat:L(@"Please quit and reopen the app to apply the language change.\n\n%@"), error.localizedDescription ?: @""];
    [alert addButtonWithTitle:L(@"OK")];
    [alert runModal];
    return;
  }
  [NSApp terminate:self];
}

- (void)onLanguageSelect:(NSPopUpButton *)sender {
  NSString *code = sender.selectedItem.representedObject;
  NSString *previous = [NSUserDefaults.standardUserDefaults stringForKey:PiPLanguagePreference] ?: @"system";
  if ([code isEqualToString:previous]) return;
  if ([code isEqualToString:@"system"]) {
    [NSUserDefaults.standardUserDefaults removeObjectForKey:PiPLanguagePreference];
  } else {
    setPref(PiPLanguagePreference, code);
  }

  NSAlert *alert = [[NSAlert alloc] init];
  alert.messageText = [NSString stringWithFormat:L(@"Restart %@?"), PiPAppName()];
  alert.informativeText = L(@"Restart to apply the new language. Active previews and AirPlay sessions will close.");
  [alert addButtonWithTitle:L(@"Restart Now")];
  [[alert addButtonWithTitle:L(@"Later")] setKeyEquivalent:@"\e"];
  if ([alert runModal] == NSAlertFirstButtonReturn) [self restartForLanguageChange];
}

- (nullable NSView *)tableView:(NSTableView *)tableView viewForTableColumn:(nullable NSTableColumn *)tableColumn row:(NSInteger)row{
  NSInteger col = [[tableView tableColumns] indexOfObject:tableColumn];
//  NSLog(@"row: %ld, col: %ld", row, col);
  NSView* view;
  NSTableCellView* cell = [[NSTableCellView alloc] init];
  NSDictionary* pref = opts[row];
  if(col == 0){
    NSTextField* text = [[NSTextField alloc] init];
    text.alignment = NSTextAlignmentRight;
    text.editable = false;
    text.stringValue = L(pref[@"text"]);
    text.drawsBackground = false;
    text.bordered = false;
    text.translatesAutoresizingMaskIntoConstraints = false;
    view = text;
  }
  else if(col == 1){
//    NSLog(@"option: %@", option);
    NSInteger type = [pref[@"type"] intValue];
    NSString* key = pref[@"name"];
    NSObject* value = getPref(key);
    if(!value) value = pref[@"value"];
    switch(type){
      case OptionTypeLanguage: {
        NSPopUpButton *button = [[NSPopUpButton alloc] init];
        button.translatesAutoresizingMaskIntoConstraints = NO;
        button.target = self;
        button.action = @selector(onLanguageSelect:);
        NSArray *codes = [@[@"system"] arrayByAddingObjectsFromArray:PiPLanguageCodes()];
        NSArray *names = @[L(@"System Default"), @"English", @"简体中文", @"繁體中文", @"日本語", @"한국어", @"Русский"];
        NSString *selected = [NSUserDefaults.standardUserDefaults stringForKey:PiPLanguagePreference] ?: @"system";
        for (NSUInteger i = 0; i < codes.count; i++) {
          [button addItemWithTitle:names[i]];
          button.lastItem.representedObject = codes[i];
          if ([codes[i] isEqualToString:selected]) [button selectItem:button.lastItem];
        }
        button.toolTip = L(@"Language changes apply after quitting and reopening PiP.");
        [button setAccessibilityLabel:L(pref[@"text"])];
        view = button;
        break;
      }
      case OptionTypeNumber:
        break;
      case OptionTypeSelect:{
        NSPopUpButton* button = [[NSPopUpButton alloc] init];
        button.translatesAutoresizingMaskIntoConstraints = false;
        button.menu = [[NSMenu alloc] init];

        NSArray* options = pref[@"options"];
        for(int i = 0; i < options.count; i++){
          NSMenuItem* item = [[NSMenuItem alloc] initWithTitle:L(options[i]) action:@selector(onSelect:) keyEquivalent:@""];
          item.target = self;
          item.identifier = key;
          item.tag = i;
          [button.menu addItem:item];
        }
        [button selectItem:[button.menu itemArray][[(NSNumber*)value intValue]]];
        [button setAccessibilityLabel:L(pref[@"text"])];
        view = button;
        break;
      }
      case OptionTypeCheckBox:{
        NSButton* checkBox = [NSButton checkboxWithTitle:L(pref[@"desc"]) target:self action:@selector(onCheck:)];
        checkBox.translatesAutoresizingMaskIntoConstraints = false;
        checkBox.state = [(NSNumber*)value intValue] > 0 ? NSOnState : NSOffState;
        checkBox.identifier = key;
        [checkBox setAccessibilityLabel:[NSString stringWithFormat:@"%@ — %@", L(pref[@"text"]), L(pref[@"desc"])]];
        view = checkBox;
        break;
      }
      case OptionTypeTextInput:
        break;
    }
  }
  if(!view) goto end;

  [cell addSubview:view];
  [cell addConstraint:[NSLayoutConstraint constraintWithItem:view attribute:NSLayoutAttributeCenterY relatedBy:NSLayoutRelationEqual toItem:cell attribute:NSLayoutAttributeCenterY multiplier:1 constant:0]];
  [cell addConstraint:[NSLayoutConstraint constraintWithItem:view attribute:NSLayoutAttributeLeft relatedBy:NSLayoutRelationEqual toItem:cell attribute:NSLayoutAttributeLeft multiplier:1 constant:13]];
  [cell addConstraint:[NSLayoutConstraint constraintWithItem:view attribute:NSLayoutAttributeRight relatedBy:NSLayoutRelationEqual toItem:cell attribute:NSLayoutAttributeRight multiplier:1 constant:-13]];

  end:
  return  cell;
}

- (nullable NSTableRowView *)tableView:(NSTableView *)tableView rowViewForRow:(NSInteger)row{
  NSTableRowView* rowView = [[NSTableRowView alloc] init];
  rowView.emphasized = false;
  return rowView;
}

- (BOOL)tableView:(NSTableView *)aTableView shouldSelectRow:(NSInteger)rowIndex{
    return NO;
}

- (void)windowDidBecomeKey:(NSNotification *)notification{
  [[NSApplication sharedApplication] activateIgnoringOtherApps:YES];
}

- (void)windowWillClose:(NSNotification *)notification{
  global_pref = nil;
}

@end
