//
//  FKMenuApp.m
//  fkmenu
//
//  Created on August 6, 2025.
//

#import "FKMenuApp.h"
#import <Carbon/Carbon.h>

// Import the original mouse handling logic
#import "mouse.h"

@implementation FKMenuApp

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    // Hide from dock by setting activation policy to accessory
    [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
    
    // Create status bar item
    [self createStatusBarItem];
    
    // Setup the original event tap functionality
    [self setupEventTap];
    
    // Start monitoring event tap status every 5 seconds
    self.eventTapMonitor = [NSTimer scheduledTimerWithTimeInterval:5.0
                                                            target:self
                                                          selector:@selector(checkEventTapStatus:)
                                                          userInfo:nil
                                                           repeats:YES];
}

- (void)createStatusBarItem {
    // Create status item in the system status bar
    self.statusItem = [[NSStatusBar systemStatusBar] statusItemWithLength:NSSquareStatusItemLength];
    
    // Load and set the custom icon
    [self setStatusBarIcon:@"active"];
    self.statusItem.button.toolTip = @"FKMenu - Menu bar blocker active. Right-click to quit.";
    
    // Create context menu
    NSMenu *menu = [[NSMenu alloc] init];
    
    // Add a status item to show the app is active
    NSMenuItem *statusItem = [[NSMenuItem alloc] initWithTitle:@"FKMenu is active" 
                                                        action:nil 
                                                 keyEquivalent:@""];
    statusItem.enabled = NO; // Make it non-clickable (grayed out)
    [menu addItem:statusItem];
    
    // Add separator
    [menu addItem:[NSMenuItem separatorItem]];
    
    // Add quit menu item
    NSMenuItem *quitItem = [[NSMenuItem alloc] initWithTitle:@"Quit FKMenu" 
                                                      action:@selector(quitApplication:) 
                                               keyEquivalent:@"q"];
    quitItem.target = self;
    [menu addItem:quitItem];
    
    // Assign menu to status item
    self.statusItem.menu = menu;
}

- (void)setStatusBarIcon:(NSString *)state {
    NSImage *icon = nil;
    
    if ([state isEqualToString:@"error"]) {
        // Use SF Symbol for error state
        if (@available(macOS 11.0, *)) {
            icon = [NSImage imageWithSystemSymbolName:@"exclamationmark.triangle.fill" accessibilityDescription:@"Error"];
        } else {
            // Fallback for older macOS
            self.statusItem.button.title = @"❌";
            return;
        }
    } else if ([state isEqualToString:@"refresh"]) {
        // Use SF Symbol for refresh state
        if (@available(macOS 11.0, *)) {
            icon = [NSImage imageWithSystemSymbolName:@"arrow.clockwise" accessibilityDescription:@"Refreshing"];
        } else {
            self.statusItem.button.title = @"🔄";
            return;
        }
    } else {
        // Active state - try to load custom PNG with @2x support, fallback to SF Symbol
        NSString *iconPath = [[NSBundle mainBundle] pathForResource:@"icon-tray" ofType:@"png"];
        if (iconPath) {
            icon = [[NSImage alloc] initWithContentsOfFile:iconPath];
            
            // Also load the @2x version for Retina displays
            NSString *icon2xPath = [[NSBundle mainBundle] pathForResource:@"icon-tray@2x" ofType:@"png"];
            if (icon2xPath) {
                NSImage *icon2x = [[NSImage alloc] initWithContentsOfFile:icon2xPath];
                if (icon2x) {
                    // Add the @2x representation to the main image
                    NSImageRep *rep2x = [[icon2x representations] firstObject];
                    if (rep2x) {
                        [icon addRepresentation:rep2x];
                    }
                }
            }
        }
        
        if (!icon) {
            if (@available(macOS 11.0, *)) {
                // SF Symbol fallback
                icon = [NSImage imageWithSystemSymbolName:@"hand.raised.fill" accessibilityDescription:@"Block"];
            }
        }
        
        if (!icon) {
            // Ultimate fallback
            self.statusItem.button.title = @"🚫";
            return;
        }
    }
    
    if (icon) {
        // Configure icon for menu bar
        icon.size = NSMakeSize(18, 18);
        icon.template = YES; // This makes it adapt to light/dark mode automatically
        self.statusItem.button.image = icon;
        self.statusItem.button.title = @""; // Clear any text
    }
}

- (void)quitApplication:(id)sender {
    // Clean up the timer
    if (self.eventTapMonitor) {
        [self.eventTapMonitor invalidate];
        self.eventTapMonitor = nil;
    }
    
    // Clean up event tap
    if (self.eventTap) {
        CGEventTapEnable(self.eventTap, false);
        CFRelease(self.eventTap);
        self.eventTap = NULL;
    }
    
    [NSApplication.sharedApplication terminate:nil];
}

- (void)openAccessibilityPrefs:(id)sender {
    // Try different methods to open System Preferences/Settings
    NSURL *prefsURL = [NSURL URLWithString:@"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"];
    
    if ([[NSWorkspace sharedWorkspace] openURL:prefsURL]) {
        NSLog(@"Opened System Preferences");
    } else {
        // Fallback: just open System Preferences app
        NSURL *appURL = [NSURL fileURLWithPath:@"/System/Applications/System Preferences.app"];
        [[NSWorkspace sharedWorkspace] openURL:appURL];
        NSLog(@"Opened System Preferences (fallback)");
    }
}

// Event tap callback function (same as original C version)
CGEventRef eventTapCallback(CGEventTapProxy proxy, CGEventType type, CGEventRef event, void *refcon) {
    switch (type) {
        case kCGEventTapDisabledByTimeout:
        case kCGEventTapDisabledByUserInput:
            // Re-enable the event tap if it gets disabled
            NSLog(@"Event tap disabled, re-enabling...");
            if (refcon) {
                FKMenuApp *app = (__bridge FKMenuApp *)refcon;
                if (app.eventTap) {
                    CGEventTapEnable(app.eventTap, true);
                }
            }
            return event;
        case kCGEventMouseMoved:
            return handleMouseMoved(proxy, type, event, refcon);
        default:
            return event;
    }
}

- (void)setupEventTap {
    // Same logic as the original C implementation
    CGEventMask eventMask = (CGEventMaskBit(kCGEventMouseMoved));
    
    self.eventTap = CGEventTapCreate(
        kCGHIDEventTap,
        kCGHeadInsertEventTap,
        kCGEventTapOptionDefault,
        eventMask,
        &eventTapCallback,
        (__bridge void *)(self)); // Pass self as refcon to access eventTap
    
    if (!self.eventTap) {
        NSLog(@"Failed to create event tap - likely missing Accessibility permissions");
        
        // Instead of terminating, show a visual indicator and keep the app running
        // This allows the user to see the tray icon and get help
        dispatch_async(dispatch_get_main_queue(), ^{
            [self setStatusBarIcon:@"error"];
            self.statusItem.button.toolTip = @"FKMenu - ERROR: Missing Accessibility permissions. Check System Preferences > Security & Privacy > Accessibility";
            
            // Update the menu to show error status
            NSMenu *menu = [[NSMenu alloc] init];
            
            NSMenuItem *errorItem = [[NSMenuItem alloc] initWithTitle:@"❌ Missing Accessibility Permission" 
                                                               action:nil 
                                                        keyEquivalent:@""];
            errorItem.enabled = NO;
            [menu addItem:errorItem];
            
            NSMenuItem *helpItem = [[NSMenuItem alloc] initWithTitle:@"Open System Preferences..." 
                                                              action:@selector(openAccessibilityPrefs:) 
                                                       keyEquivalent:@""];
            helpItem.target = self;
            [menu addItem:helpItem];
            
            [menu addItem:[NSMenuItem separatorItem]];
            
            NSMenuItem *quitItem = [[NSMenuItem alloc] initWithTitle:@"Quit FKMenu" 
                                                              action:@selector(quitApplication:) 
                                                       keyEquivalent:@"q"];
            quitItem.target = self;
            [menu addItem:quitItem];
            
            self.statusItem.menu = menu;
        });
        
        return;
    }
    
    CFRunLoopSourceRef runLoopSourceRef = CFMachPortCreateRunLoopSource(NULL, self.eventTap, 0);
    
    CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSourceRef, kCFRunLoopDefaultMode);
    CFRelease(runLoopSourceRef);
    
    CGEventTapEnable(self.eventTap, true);
    NSLog(@"Event tap created and enabled successfully");
}

- (void)checkEventTapStatus:(NSTimer *)timer {
    if (self.eventTap) {
        if (!CGEventTapIsEnabled(self.eventTap)) {
            NSLog(@"Event tap found disabled, re-enabling...");
            CGEventTapEnable(self.eventTap, true);
            
            // Update status bar icon to show re-enabling
            dispatch_async(dispatch_get_main_queue(), ^{
                [self setStatusBarIcon:@"refresh"];
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    [self setStatusBarIcon:@"active"];
                });
            });
        }
    } else {
        NSLog(@"Event tap is NULL, attempting to recreate...");
        [self setupEventTap];
    }
}

@end
