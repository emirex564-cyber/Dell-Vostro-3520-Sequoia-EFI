#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <CoreAudio/CoreAudio.h>

#import <IOKit/IOKitLib.h>
#import <IOKit/graphics/IOGraphicsTypes.h>
#import <unistd.h>

static void reprobe(void) {
    io_iterator_t iter=IO_OBJECT_NULL;
    if (IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOFramebuffer"), &iter)!=KERN_SUCCESS) {
        puts("Framebuffer listesi alınamadı.");
        return;
    }
    unsigned seen=0,accepted=0;
    io_service_t fb;
    while ((fb=IOIteratorNext(iter))) {
        if (IOObjectConformsTo(fb,"AppleIntelFramebuffer")) {
            seen++;
            kern_return_t result=IOServiceRequestProbe(fb,kIOFBUserRequestProbe);
            if(result==KERN_SUCCESS) accepted++;
            else printf("Algılama isteği reddedildi: 0x%x\n",result);
        }
        IOObjectRelease(fb);
    }
    IOObjectRelease(iter);
    printf("Intel framebuffer: %u, kabul edilen algılama isteği: %u\n",seen,accepted);
    if(accepted) sleep(3);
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
        if(number(device,kAudioDevicePropertyTransportType)!=kAudioDeviceTransportTypeHDMI ||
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
    AudioDeviceID audio=hdmiAudio();
    AudioDeviceID current=number(kAudioObjectSystemObject,kAudioHardwarePropertyDefaultOutputDevice);
    if(monitor && routed && !audio){
        if(current==routed && number(prior,kAudioDevicePropertyDeviceIsAlive)) selectAudio(prior);
        routed=0;
    }
    if(monitor && audio && audio!=routed && current && current!=audio && selectAudio(audio)){
        prior=current;routed=audio;
    }
    if(force){
        if(n==1 && CGDisplayIsActive(external) && !CGDisplayIsInMirrorSet(external))
            puts(setFullHD(external)?"1080p 60 Hz seçildi.":"Uygun 1080p 60 Hz modu uygulanamadı.");
        else puts("Tek bir etkin, genişletilmiş harici ekran gerekli.");
    }
    NSString *status=[NSString stringWithFormat:@"Uyanık harici ekran: %u • Tekil HDMI ses çıkışı: %@ • Varsayılan HDMI: %@",n,audio?@"var":@"yok",audio && number(kAudioObjectSystemObject,kAudioHardwarePropertyDefaultOutputDevice)==audio?@"evet":@"hayır"];
    if(![status isEqual:last]){
        last=status;
        puts(status.UTF8String); fflush(stdout);
        if(monitor)[status writeToFile:[NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/VostroHDMI/status.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    }
}
int main(int argc,char **argv){
    @autoreleasepool {
        if(argc==2 && !strcmp(argv[1],"check"))return !(compatible(1920,1080,59.94)&&compatible(1920,1080,60)&&!compatible(3840,2160,60)&&!compatible(1920,1080,120));
        if(argc==2 && !strcmp(argv[1],"detect")) reprobe();
        BOOL monitor=argc==2 && !strcmp(argv[1],"watch");
        update(monitor,argc==2 && !strcmp(argv[1],"1080"));
        if(monitor){
            [NSTimer scheduledTimerWithTimeInterval:3 repeats:YES block:^(NSTimer *timer){update(YES,NO);}];
            [[NSRunLoop mainRunLoop] run];
        }
    }
}
