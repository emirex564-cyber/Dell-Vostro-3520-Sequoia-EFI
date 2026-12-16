import CoreAudio
import Foundation

func address(_ selector: AudioObjectPropertySelector, _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal, _ element: UInt32 = 0) -> AudioObjectPropertyAddress {
    AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: element)
}
func read<T>(_ id: AudioObjectID, _ a: AudioObjectPropertyAddress, _ initial: T) -> T? {
    var a = a
    var value = initial
    var size = UInt32(MemoryLayout<T>.size)
    return withUnsafeMutablePointer(to: &value) {
        AudioObjectGetPropertyData(id, &a, 0, nil, &size, UnsafeMutableRawPointer($0))
    } == noErr ? value : nil
}
func output() -> AudioObjectID? {
    read(AudioObjectID(kAudioObjectSystemObject), address(kAudioHardwarePropertyDefaultOutputDevice), AudioObjectID(0))
}
var previous: AudioObjectID = 0
var running = false
var last = Date.distantPast
while true {
    if let id = output(), id != 0,
       let transport = read(id, address(kAudioDevicePropertyTransportType), UInt32(0)),
       transport == kAudioDeviceTransportTypeBluetooth || transport == kAudioDeviceTransportTypeBluetoothLE,
       let active = read(id, address(kAudioDevicePropertyDeviceIsRunningSomewhere), UInt32(0)) {
        if active != 0 && (id != previous || !running) && Date().timeIntervalSince(last) >= 3 {
            // Reapply the current volume on stream start, never unmute or raise it.
            for channel: UInt32 in [0, 1, 2] {
                var a = address(kAudioDevicePropertyVolumeScalar, kAudioDevicePropertyScopeOutput, channel)
                var writable: DarwinBoolean = false
                guard AudioObjectHasProperty(id, &a),
                      AudioObjectIsPropertySettable(id, &a, &writable) == noErr, writable.boolValue,
                      var volume = read(id, a, Float32(0)), volume > 0, output() == id else { continue }
                if AudioObjectSetPropertyData(id, &a, 0, nil, UInt32(MemoryLayout<Float32>.size), &volume) == noErr {
                    if channel == 0 { break }
                }
            }
            last = Date()
        }
        previous = id
        running = active != 0
    } else {
        previous = 0
        running = false
    }
    Thread.sleep(forTimeInterval: 0.5)
}
