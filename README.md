Dell Vostro 3520 — Sequoia / OpenCore
i5-1235U · Intel UHD 8086:4628 · NCP005F · Realtek 0BDA:C829 · Cirrus 1013:8409

Donanım sahibinin bildirimi: USB OpenCore ile Sequoia masaüstünde dahili ekran ve Bluetooth bağlantısı çalışıyor. Dahili hoparlör çıkışı göründü. Ses çalma, mikrofon, uyku/uyanma, diğer bağlantılar ve dahili SSD'den açılış bağımsız olarak doğrulanmadı.

Bu paylaşım, kişisel SMBIOS bilgileri çıkarılmış EFI/OC/config.plist ve gereken dosyaların SHA-256 listesidir. Üçüncü taraf ikili dosyaları ayrı edinilir. Yerel bir bileşen ağacından oluşturmak için:
python3 efi-hazirla.py /yol/kaynak/EFI /yol/yeni/EFI
Araç birden fazla kaynak ağacından dosyaları birleştirmek için çağrılmaz. Önce listedeki dosyaları tek kaynak klasöründe düzenleyin. Hedef yeni bir klasör olmalıdır.
Açmadan önce hedef config.plist içinde PlatformInfo > Generic altında MacBookPro16,2 için kendinize ait SystemSerialNumber, MLB, SystemUUID ve altı baytlık ROM girin. Paylaşılan şablonu kişisel değerler girdikten sonra yayımlamayın.

WhateverXe V12-Dell: pedrovrs301-gif/dell-inspiron-3520-i5-1235u-sequoia, v12-dell-sequoia-2026.11.18. Bu config, 4628 framebuffer düzeltmesini OpenCore Kernel/Patch ile uygular.
Bluetooth: Yangcheng811/RealtekBluetoothFirmware-RTL8821C. Yanındaki bt-degisiklikleri.patch ve bt-revizyon.txt ile kaynak revizyonuna yamayı uygulayıp bash build.sh çalıştırın. Oluşan kext klasörünü RTL8821C-Dell.kext olarak yerleştirin. Farklı derleyiciler farklı özet üretebilir.
Ses: henriquejsza/VostroXe, 0be35551395f9cd331ccda90020adf7459c4a4dd. Dahili hoparlör için CS8409HDA.kext yanında macOS içindeki XeSpeakers HAL gerekir. WhateverXe Graphics de sistem tarafında ayrı kurulur.
IO80211FamilyLegacy ve IOSkywalkFamily dahil sistem bileşenlerini kendi yetkili kaynaklarınızdan edinin. Manifest GBOS üzerinde çalışan sürümlerin parmak izidir.
