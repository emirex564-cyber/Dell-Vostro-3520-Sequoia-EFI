# Vostro 3520 v2.5 · Intel Sequoia deneme sürümü

> **TR** · Yeni kurulumda önce macOS Sequoia’yı indirip kurun. Açılışı doğrulayın, çalışan bir USB ve EFI yedeği hazırlayın ve ardından macOS Tahoe 26.7.4’e yükseltin. Zaten Tahoe kullanıyorsanız Sequoia adımını atlayın.
>
> **EN** · For a fresh installation, download and install macOS Sequoia first. Verify that it boots, keep a bootable USB and an EFI backup, then upgrade to macOS Tahoe 26.7.4. If you already run Tahoe, skip the Sequoia step.
>
> **Legacy Sequoia package** · For Tahoe use [v2.9](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/v2.9). **Eski Sequoia paketi** · Tahoe için v2.9’u kullanın.

Önce çalıştığını bildiğin bir USB EFI ve dahili EFI yedeği hazırla. Sürücü değişikliği açılışı etkileyebilir. Tam ZIP’i çıkarıp Dell masaüstünde Install.command veya Kur.command dosyalarından birini çalıştır ve yeniden başlat. GitHub kaynak klasörü tek başına kurulum paketi değildir.

Kurucu, desteklediği sürümleri denetler. Dahili EFI/OC/Vostro-2.5 klasörüne config.plist ile iki Realtek sürücüsünü yedekler. WhateverXe’nin -wex-edp-blank ayarını kaldırır, -wex-edp-keep kalır. WhateverXe ikili dosyası değişmez. DellPanel fare hareketsizken saydam katmanı genişletir. Pil tüketimi artabilir. Uyku ve kapak davranışını kontrol et.

Tek bir TV’yi genişletilmiş ekran olarak bağla. Yardımcı algılanan kablolu ekranı ana ekran yapmayı ve tek HDMI/DisplayPort ses çıkışını seçmeyi dener. Ekran kararırsa oturum açık ve uyanıkken Control + Option + Command + H tuşlarına bas. Ekranlar yeniden taranır ve varsa dahili ekran ana ekran yapılmaya çalışılır. Kapalı kapakta uyku engellenmez. Yeni HDMI ses sürücüsü yoktur.

Wi-Fi sürücüsü Bluetooth ile ortak çalışma için kartın kendi ayarını kullanır. Eski otomatik Wi-Fi kapatma ve açma servisi kaldırılır. Bluetooth ilk denetleyici okumasındaki geçici hatayı bir kez daha dener. Bağlantı kesilirse yeniden başlatmadan önce Report.command ile rapor al. Recover-Bluetooth.command aksesuarların bağlantısını keserek Bluetooth servisini bir kez yeniden başlatmayı dener.

Ana kurulum servis izleyicisini, Bluetooth ses yardımcısını ve Attesor’u da kurar. Ayrı Vostro-Services.command otomatik güncellemeleri kapatır. Restore-EFI.command eşleşen eski EFI dosyalarını geri yükler, HDMI yardımcısını kaldırır ve DellPanel 2.4.1’i kurar. Diğer hizmetleri geri almaz. Açılış olmazsa USB’den başlat. Dahili EFI’de EFI/OC/Vostro-2.5 içindeki config.plist ve Kexts altındaki iki sürücüyü EFI/OC içindeki karşılıklarına geri kopyala. Diğer dosyaları koru. Cihaz üzerinde doğrulama bekleniyor.
