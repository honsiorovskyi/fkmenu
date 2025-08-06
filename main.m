//
//  main.m
//  fkmenu
//
//  Created on August 6, 2025.
//

#import <Cocoa/Cocoa.h>
#import "FKMenuApp.h"

int main(int argc, const char * argv[]) {
    @autoreleasepool {
        // Create the application
        NSApplication *app = [NSApplication sharedApplication];
        
        // Create and set our custom app delegate
        FKMenuApp *appDelegate = [[FKMenuApp alloc] init];
        [app setDelegate:appDelegate];
        
        // Run the application
        [app run];
    }
    
    return 0;
}
