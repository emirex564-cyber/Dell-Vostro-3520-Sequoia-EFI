#import <Cocoa/Cocoa.h>

static NSRect marker(NSRect r) {
    return NSMakeRect(NSMinX(r)+1, NSMinY(r)+1, 3, 3);
}
static NSScreen *internal(void) {
    for (NSScreen *s in NSScreen.screens) {
        CGDirectDisplayID d=[s.deviceDescription[@"NSScreenNumber"] unsignedIntValue];
        if (CGDisplayIsBuiltin(d) && CGDisplayIsActive(d) && !CGDisplayIsAsleep(d)) return s;
    }
    return nil;
}
int main(int argc, const char **argv) {
    @autoreleasepool {
        if(argc==2 && !strcmp(argv[1],"--check")){
            return !(NSEqualRects(marker(NSMakeRect(-1440,100,1440,900)),NSMakeRect(-1439,101,3,3)) &&
                NSEqualRects(marker(NSMakeRect(0,0,1920,1080)),NSMakeRect(1,1,3,3)));
        }
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyProhibited];
        NSPanel *p=[[NSPanel alloc] initWithContentRect:NSMakeRect(0,0,3,3)
            styleMask:NSWindowStyleMaskBorderless|NSWindowStyleMaskNonactivatingPanel
            backing:NSBackingStoreBuffered defer:NO];
        p.hidesOnDeactivate=NO;
        p.opaque=NO;
        p.hasShadow=NO;
        p.ignoresMouseEvents=YES;
        p.level=CGWindowLevelForKey(kCGOverlayWindowLevelKey);
        p.collectionBehavior=NSWindowCollectionBehaviorCanJoinAllSpaces |
            NSWindowCollectionBehaviorFullScreenAuxiliary | NSWindowCollectionBehaviorIgnoresCycle |
            NSWindowCollectionBehaviorStationary;
        p.backgroundColor=NSColor.grayColor;
        p.animationBehavior=NSWindowAnimationBehaviorNone;
        p.alphaValue=0.03;
        void (^refresh)(BOOL)=^(BOOL front){
            NSScreen *s=internal();
            if(!s){if(p.visible)[p orderOut:nil];return;}
            // Start compositing before typical playback controls disappear.
            BOOL idle=CGEventSourceSecondsSinceLastEventType(kCGEventSourceStateCombinedSessionState,kCGEventMouseMoved)>0.6;
            BOOL hidden=idle || NSEqualRects(s.visibleFrame,s.frame);
            NSRect r=hidden?s.frame:marker(s.frame);
            if(hidden)p.alphaValue=p.alphaValue<0.006?0.008:0.004;
            else p.alphaValue=p.alphaValue<0.045?0.06:0.03;
            if(!NSEqualRects(r,p.frame)){[p setFrame:r display:YES];front=YES;}
            if(front || !p.visible || !p.onActiveSpace)[p orderFrontRegardless];
        };
        if(argc==2 && !strcmp(argv[1],"--smoke")){
            refresh(YES);
            NSLog(@"Panel initialized, internal screen present = %d",internal()!=nil);
            return !p.ignoresMouseEvents || p.canBecomeKeyWindow;
        }
        void (^changed)(NSNotification *)=^(NSNotification *n){ refresh(YES); };
        NSNotificationCenter *ws=NSWorkspace.sharedWorkspace.notificationCenter;
        for(NSString *name in @[NSWorkspaceActiveSpaceDidChangeNotification,NSWorkspaceDidActivateApplicationNotification,
            NSWorkspaceScreensDidWakeNotification,NSWorkspaceDidWakeNotification])
            [ws addObserverForName:name object:nil queue:NSOperationQueue.mainQueue usingBlock:changed];
        [NSNotificationCenter.defaultCenter addObserverForName:NSApplicationDidChangeScreenParametersNotification
            object:nil queue:NSOperationQueue.mainQueue usingBlock:changed];
        refresh(YES);
        NSTimer *timer=[NSTimer scheduledTimerWithTimeInterval:0.75 repeats:YES block:^(NSTimer *t){
            refresh(NO);

        }];
        timer.tolerance=0.08;
        [NSApp run];
    }
    return 0;
}
