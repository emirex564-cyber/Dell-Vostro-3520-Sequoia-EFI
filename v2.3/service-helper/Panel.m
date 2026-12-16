#import <Cocoa/Cocoa.h>
#import <math.h>

static BOOL covers(CGRect window, CGRect screen) {
    return fabs(CGRectGetMinX(window)-CGRectGetMinX(screen)) <= 2 &&
           fabs(CGRectGetMinY(window)-CGRectGetMinY(screen)) <= 2 &&
           fabs(window.size.width-screen.size.width) <= 2 &&
           fabs(window.size.height-screen.size.height) <= 2;
}

static NSScreen *activeScreen(void) {
    pid_t pid = NSWorkspace.sharedWorkspace.frontmostApplication.processIdentifier;
    if (pid <= 0) return nil;
    NSArray *windows = CFBridgingRelease(CGWindowListCopyWindowInfo(
        kCGWindowListOptionOnScreenOnly | kCGWindowListExcludeDesktopElements, kCGNullWindowID));
    for (NSDictionary *entry in windows) {
        if ([entry[(id)kCGWindowOwnerPID] intValue] != pid ||
            [entry[(id)kCGWindowLayer] intValue] != 0 ||
            [entry[(id)kCGWindowAlpha] doubleValue] <= 0) continue;
        CGRect bounds;
        if (!CGRectMakeWithDictionaryRepresentation((__bridge CFDictionaryRef)entry[(id)kCGWindowBounds], &bounds)) continue;
        for (NSScreen *screen in NSScreen.screens) {
            CGDirectDisplayID display = [screen.deviceDescription[@"NSScreenNumber"] unsignedIntValue];
            if (CGDisplayIsBuiltin(display) && covers(bounds, CGDisplayBounds(display))) return screen;
        }
    }
    return nil;
}

int main(int argc, const char **argv) {
    @autoreleasepool {
        if (argc == 2 && strcmp(argv[1],"--check")==0) {
            CGRect full = CGRectMake(0,0,1920,1080);
            return !(covers(full,full) && !covers(CGRectMake(0,25,1920,1055),full)
                     && !covers(CGRectMake(1920,0,1920,1080),full));
        }
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyProhibited];
        NSPanel *panel = [[NSPanel alloc] initWithContentRect:NSMakeRect(0,0,3,3)
            styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel
            backing:NSBackingStoreBuffered defer:NO];
        panel.hidesOnDeactivate = NO;
        panel.opaque = NO;
        panel.hasShadow = NO;
        panel.ignoresMouseEvents = YES;
        panel.level = NSStatusWindowLevel;
        panel.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces |
            NSWindowCollectionBehaviorFullScreenAuxiliary | NSWindowCollectionBehaviorIgnoresCycle |
            NSWindowCollectionBehaviorStationary;
        panel.backgroundColor = NSColor.grayColor;
        panel.animationBehavior = NSWindowAnimationBehaviorNone;
        NSTimer *timer = [NSTimer scheduledTimerWithTimeInterval:0.75 repeats:YES block:^(NSTimer *t) {
            NSScreen *screen = activeScreen();
            if (!screen) {
                if (panel.visible) [panel orderOut:nil];
                return;
            }
            panel.alphaValue = panel.alphaValue < 0.045 ? 0.06 : 0.03;
            if (!panel.visible || panel.screen != screen) {
                [panel setFrameOrigin:NSMakePoint(NSMinX(screen.frame)+1,NSMinY(screen.frame)+1)];
                [panel orderFrontRegardless];
            }
        }];
        timer.tolerance = 0.08;
        [NSApp run];
    }
    return 0;
}
