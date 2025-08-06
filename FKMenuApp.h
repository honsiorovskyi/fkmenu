//
//  FKMenuApp.h
//  fkmenu
//
//  Created on August 6, 2025.
//

#import <Cocoa/Cocoa.h>

@interface FKMenuApp : NSObject <NSApplicationDelegate>

@property (strong, nonatomic) NSStatusItem *statusItem;
@property (assign, nonatomic) CFMachPortRef eventTap;
@property (strong, nonatomic) NSTimer *eventTapMonitor;

- (void)setupEventTap;
- (void)createStatusBarItem;
- (void)setStatusBarIcon:(NSString *)state;
- (void)checkEventTapStatus:(NSTimer *)timer;
- (void)openAccessibilityPrefs:(id)sender;

@end
