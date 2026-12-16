#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <CoreAudio/CoreAudio.h>

#import <IOKit/IOKitLib.h>
#import <IOKit/graphics/IOGraphicsTypes.h>
#import <unistd.h>
#import <Carbon/Carbon.h>
#import <IOKit/graphics/IOGraphicsLib.h>
static BOOL wired(CGDirectDisplayID d) {
    if(!d || CGDisplayIsBuiltin(d) || CGDisplayIsAsleep(d) || !CGDisplayIsActive(d))return NO;
    io_iterator_t it=0;
    if(IOServiceGetMatchingServices(kIOMainPortDefault,IOServiceMatching("IODisplayConnect"),&it)!=KERN_SUCCESS)return NO;
    io_service_t service;
    BOOL found=NO;
    while((service=IOIteratorNext(it))){
        NSDictionary *info=CFBridgingRelease(IODisplayCreateInfoDictionary(service,0));
        IOObjectRelease(service);
        if([info[@kIODisplayEDIDKey] length]>=128 &&
           [info[@kDisplayVendorID] unsignedIntValue]==CGDisplayVendorNumber(d) &&
           [info[@kDisplayProductID] unsignedIntValue]==CGDisplayModelNumber(d)){found=YES;break;}
    }
    IOObjectRelease(it);
    return found;
}
static BOOL makeMain(CGDirectDisplayID d) {
    if (!d || !CGDisplayIsActive(d) || CGDisplayIsInMirrorSet(d) || CGMainDisplayID()==d)return NO;
    CGDirectDisplayID list[8];uint32_t count=0;
    if(CGGetActiveDisplayList(8,list,&count)!=kCGErrorSuccess || count!=2)return NO;
    CGDirectDisplayID other=list[0]==d?list[1]:list[0];
    if(CGDisplayIsBuiltin(other)==CGDisplayIsBuiltin(d))return NO;
    CGDisplayConfigRef c=NULL;
    if(CGBeginDisplayConfiguration(&c)!=kCGErrorSuccess)return NO;
    if(CGConfigureDisplayOrigin(c,d,0,0)!=kCGErrorSuccess ||
       CGConfigureDisplayOrigin(c,other,(int32_t)CGRectGetWidth(CGDisplayBounds(d)),0)!=kCGErrorSuccess){
        CGCancelDisplayConfiguration(c);return NO;
    }
    return CGCompleteDisplayConfiguration(c,kCGConfigureForSession)==kCGErrorSuccess;
}
static void probeAsync(void);
static OSStatus rescue(EventHandlerCallRef ref,EventRef e,void *user){
    probeAsync();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,2*NSEC_PER_SEC),dispatch_get_main_queue(),^{
        CGDirectDisplayID list[16]; uint32_t count=0;
        if(CGGetOnlineDisplayList(16,list,&count)==kCGErrorSuccess)
            for(unsigned i=0;i<count;i++)if(CGDisplayIsBuiltin(list[i]))makeMain(list[i]);
    });
    return noErr;
}

static void reprobe(void) {
    io_iterator_t iter=IO_OBJECT_NULL;
    if (IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOFramebuffer"), &iter)!=KERN_SUCCESS) {
        puts("Cannot enumerate framebuffers.");
        return;
    }
    unsigned seen=0,accepted=0;
    io_service_t fb;
    while ((fb=IOIteratorNext(iter))) {
        if (IOObjectConformsTo(fb,"AppleIntelFramebuffer")) {
            seen++;
            kern_return_t result=IOServiceRequestProbe(fb,kIOFBUserRequestProbe);
            if(result==KERN_SUCCESS) accepted++;
            else printf("Probe rejected: 0x%x\n",result);
        }
        IOObjectRelease(fb);
    }
    IOObjectRelease(iter);
    printf("Intel framebuffer: %u, accepted probes: %u\n",seen,accepted);
    }
static void probeAsync(void){
    static BOOL busy=NO;
    static NSTimeInterval last=0;
    NSTimeInterval now=NSProcessInfo.processInfo.systemUptime;
    if(busy || now-last<4)return;
    last=now;
    busy=YES;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY,0),^{
        reprobe();
        dispatch_async(dispatch_get_main_queue(),^{busy=NO;});
    });
}

static UInt32 number(AudioObjectID device, AudioObjectPropertySelector key) {
    AudioObjectPropertyAddress addr={key,kAudioObjectPropertyScopeGlobal,kAudioObjectPropertyElementMain};
    UInt32 result=0,size=sizeof(result);
    return AudioObjectGetPropertyData(device,&addr,0,NULL,&size,&result)==noErr ? result : 0;
}
static BOOL selectAudio(AudioDeviceID device) {
    AudioObjectPropertyAddress addr={kAudioHardwarePropertyDefaultOutputDevice,kAudioObjectPropertyScopeGlobal,0};
    return device && AudioObjectSetPropertyData(kAudioObjectSystemObject,&addr,0,NULL,sizeof(device),&device)==noErr;
}
static AudioDeviceID hdmiAudio(void) {
    AudioObjectPropertyAddress addr={kAudioHardwarePropertyDevices,kAudioObjectPropertyScopeGlobal,0};
    UInt32 bytes=0;
    if(AudioObjectGetPropertyDataSize(kAudioObjectSystemObject,&addr,0,NULL,&bytes)!=noErr || !bytes) return 0;
    NSMutableData *data=[NSMutableData dataWithLength:bytes];
    if(AudioObjectGetPropertyData(kAudioObjectSystemObject,&addr,0,NULL,&bytes,data.mutableBytes)!=noErr) return 0;
    AudioDeviceID *devices=data.mutableBytes,found=0;
    for(unsigned i=0;i<bytes/sizeof(AudioDeviceID);i++){
        AudioDeviceID device=devices[i];
        UInt32 bus=number(device,kAudioDevicePropertyTransportType);
        if((bus!=kAudioDeviceTransportTypeHDMI && bus!=kAudioDeviceTransportTypeDisplayPort) ||
           !number(device,kAudioDevicePropertyDeviceIsAlive)) continue;
        AudioObjectPropertyAddress streams={kAudioDevicePropertyStreams,kAudioDevicePropertyScopeOutput,0};
        UInt32 size=0;
        if(AudioObjectGetPropertyDataSize(device,&streams,0,NULL,&size)==noErr && size){
            if(found) return 0;
            found=device;
        }
    }
    return found;
}
static BOOL compatible(size_t w,size_t h,double hz) {
    return w==1920 && h==1080 && hz>=59.85 && hz<=60.15;
}
static BOOL setFullHD(CGDirectDisplayID screen) {
    CFArrayRef modes=CGDisplayCopyAllDisplayModes(screen,NULL);
    if(!modes) return NO;
    BOOL ok=NO;
    for(CFIndex i=0;i<CFArrayGetCount(modes);i++){
        CGDisplayModeRef mode=(CGDisplayModeRef)CFArrayGetValueAtIndex(modes,i);
        if(compatible(CGDisplayModeGetPixelWidth(mode),CGDisplayModeGetPixelHeight(mode),CGDisplayModeGetRefreshRate(mode)) &&
           CGDisplayModeIsUsableForDesktopGUI(mode) && CGDisplayModeGetWidth(mode)==1920){
            ok=CGDisplaySetDisplayMode(screen,mode,NULL)==kCGErrorSuccess;
            break;
        }
    }
    CFRelease(modes);
    return ok;
}
static void changed(CGDirectDisplayID d,CGDisplayChangeSummaryFlags flags,void *unused){
    if(flags & (kCGDisplayRemoveFlag|kCGDisplayDisabledFlag)){
        dispatch_async(dispatch_get_main_queue(),^{probeAsync();});
    }
}
static void update(BOOL monitor,BOOL force) {
    static AudioDeviceID prior=0,routed=0;
    static NSString *last=nil;
    CGDirectDisplayID displays[32],external=0;
    uint32_t count=0,n=0;
    if(CGGetOnlineDisplayList(32,displays,&count)!=kCGErrorSuccess) return;
    for(unsigned i=0;i<count;i++){
        if(!CGDisplayIsBuiltin(displays[i]) && !CGDisplayIsAsleep(displays[i])){
            external=displays[i];n++;
        }
    }
    static CGDirectDisplayID previousExternal=0;
    static unsigned misses=0;
    BOOL cable=n==1 && (previousExternal==external || wired(external) || hdmiAudio());
    if(monitor){
        if(cable && previousExternal!=external){
            previousExternal=external;
            makeMain(external);
        }
        if(!n && previousExternal){
            previousExternal=0;
            probeAsync();
        }
        if(n) misses=0;
        else if(++misses==2){
            for(unsigned j=0;j<count;j++)
                if(CGDisplayIsBuiltin(displays[j]) && CGDisplayIsActive(displays[j]) && !CGDisplayIsAsleep(displays[j]))probeAsync();
        }
    }
    AudioDeviceID audio=n==1?hdmiAudio():0;
    AudioDeviceID current=number(kAudioObjectSystemObject,kAudioHardwarePropertyDefaultOutputDevice);
    if(monitor && routed && !audio){
        if(current==routed && number(prior,kAudioDevicePropertyDeviceIsAlive)) selectAudio(prior);
        routed=0;
    }
    if(monitor && audio && audio!=routed && current==audio){routed=audio;prior=0;}
    if(monitor && audio && audio!=routed && current && current!=audio && selectAudio(audio)){
        prior=current;routed=audio;
    }
    if(force){
        if(n==1 && CGDisplayIsActive(external) && !CGDisplayIsInMirrorSet(external))
            puts(setFullHD(external)?"1080p 60 Hz selected.":"Could not apply 1080p 60 Hz.");
        else puts("One active extended display required.");
    }
    NSString *status=[NSString stringWithFormat:@"Awake external displays: %u • Single HDMI/DP output: %@ • HDMI/DP default: %@",n,audio?@"yes":@"no",audio && number(kAudioObjectSystemObject,kAudioHardwarePropertyDefaultOutputDevice)==audio?@"yes":@"no"];
    if(![status isEqual:last]){
        last=status;
        puts(status.UTF8String); fflush(stdout);
        if(monitor)[status writeToFile:[NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/VostroHDMI/status.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    }
}
int main(int argc,char **argv){
    @autoreleasepool {
        if(argc==2 && !strcmp(argv[1],"check"))return !(compatible(1920,1080,59.94)&&compatible(1920,1080,60)&&!compatible(3840,2160,60)&&!compatible(1920,1080,120));
        if(argc==2 && !strcmp(argv[1],"detect")) {reprobe();sleep(2);}
        BOOL monitor=argc==2 && !strcmp(argv[1],"watch");
        update(monitor,argc==2 && !strcmp(argv[1],"1080"));
        if(monitor){
            CGDisplayRegisterReconfigurationCallback(changed,NULL);
            EventTypeSpec type={kEventClassKeyboard,kEventHotKeyPressed};
            EventHotKeyRef key=NULL;
            EventHotKeyID hid={'Dell',25};
            InstallApplicationEventHandler(rescue,1,&type,NULL,NULL);
            if(RegisterEventHotKey(kVK_ANSI_H,controlKey|optionKey|cmdKey,hid,GetApplicationEventTarget(),0,&key)!=noErr)
                fprintf(stderr,"Display recovery hotkey unavailable\n");
            [NSTimer scheduledTimerWithTimeInterval:3 repeats:YES block:^(NSTimer *timer){update(YES,NO);}];
            [[NSRunLoop mainRunLoop] run];
        }
    }
}
