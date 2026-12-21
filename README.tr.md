# Dell Vostro 3520 · Intel · v2.8

> **TR** · Yeni kurulumda önce macOS Sequoia’yı indirip kurun. Açılışı doğrulayın, çalışan bir USB ve EFI yedeği hazırlayın ve ardından macOS Tahoe 26.7.4’e yükseltin. Zaten Tahoe kullanıyorsanız Sequoia adımını atlayın.
>
> **EN** · For a fresh installation, download and install macOS Sequoia first. Verify that it boots, keep a bootable USB and an EFI backup, then upgrade to macOS Tahoe 26.7.4. If you already run Tahoe, skip the Sequoia step.

- EFI-Creator klasöründe temiz EFI şablonu bulunur. Eşleşen V12-Dell kaynak EFI ile bu klasörde `python3 efi_creator.py /kaynak/EFI ~/Desktop/Vostro28/EFI` çalıştırın. Üretilen kimlikleri paylaşmayın. Üçüncü taraf EFI ikili dosyaları pakette yoktur.
- Mevcut dahili V12-Dell OpenCore kurulumu için tam ZIP’i çıkarın. Install.command veya Kur.command dosyalarından birini çalıştırın ve yeniden başlatın. Kurucu mevcut kimlikleri korur. Sıfırdan önyükleyici kurmaz.
- Beş ekran ve üç imleç yaması, Wi-Fi ve CS8409HDA için Darwin 25 ayarları, DellPanel, XeSpeakers, servis izleyicisi, Bluetooth ses yardımcısı ve Attesor dahildir. Bluetooth sürücüsü ve sürüm sınırı korunur. HDMI yönlendirmesi kaldırılır. WhateverXe 0.9.0 kullanmayın. Uyumlu macOS grafik bileşenleri ayrıca gerekir.
- Ses çıkışı görünmezse yeniden başlatıp Install-Audio.command çalıştırın. Report.command rapor oluşturur. Restore-EFI.command yalnızca eşleşen config.plist yedeğini geri yükler. Açılış olmazsa USB’den başlatıp dahili EFI/OC/Vostro-2.8/before dosyasını EFI/OC/config.plist olarak geri kopyalayın.
- EFI kopyasında test edildi. Tahoe 26.7.4 üzerinde donanım doğrulaması bekleniyor.

[v2.8 paketini indir](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/v2.8) · [English](README.md)

## Düzeltmeler ve sık sorulan sorular

Bu sonuçlar depodaki Dell Vostro 3520 donanım yapılandırmasına aittir. Bazı düzeltmeler Sequoia’da cihaz sahibi tarafından doğrulandı. Tahoe’da bileşenlere göre yeniden test gerekiyor.

### Tahoe için hangi kurucuyu kullanmalıyım?

[All-in-One Installer 2.9](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/v2.9), v2.8 EFI profilini, EFI Creator’ı, servisleri ve RAM Auto’yu içerir. Sıfırdan kurulumda önce Sequoia’yı kurup açılışı doğrulayın, sonra Tahoe 26.7.4’e yükseltin. Tahoe zaten açılıyorsa Sequoia adımını atlayın. Çalışan bir USB EFI ve ayrı bir yedek hazırlayın. Desteklenen mevcut dahili V12-Dell OpenCore kurulumunda ZIP’in tamamını çıkarın. `Install.command` veya `Kur.command` dosyasını sudo kullanmadan çalıştırın. İkisi aynı kurulumu yapar. [EFI Creator](README.md#efi-creator) ile eşleşen bir kaynak EFI üzerinden yeni EFI hazırlayabilirsiniz.

### Dahili ekran siyah kalıyor veya imleç bozuluyor

Tahoe profilindeki beş Intel `4628` framebuffer yamasını ve üç imleç yamasını eşleşen WhateverXe V12-Dell ile kullanın. Standart WhateverXe 0.9.0 bu yamalarla uyumsuzdur. Dahili panelle Sequoia masaüstüne erişim cihaz sahibi tarafından doğrulandı. Yeni dahili EFI açılmazsa çalışan USB’den başlatıp [EFI geri yükleme adımlarını](v2.8/README.tr.md) izleyin.

### Tam ekranda, uykudan uyanınca veya HDMI’yı çıkarınca ekran kararıyor

Paket içindeki DellPanel, tarayıcıda oynatma kontrolleri kaybolduğunda görülen kararmayı cihaz sahibinin bilgisayarında giderdi. [DellPanel 2.4.1](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/v2.4.1) ayrı olarak da indirilebilir. Tam ekran oyunlarda ve iPhone yansıtmada kararma devam edebilir. Uzun uykudan uyanma ve HDMI çıkarıldıktan sonra dahili panele dönüş ayrıca test edilmeli.

### Dahili ses yok. Bluetooth ve Wi-Fi kopuyor

- **Hoparlör:** Kurulumdan sonra yeniden başlatın. Çıkış görünmüyorsa CS8409HDA için XeSpeakers kurulumunu yapan `Install-Audio.command` dosyasını çalıştırın. Ses veya Bluetooth servisi durmuşsa [servis kurtarma bölümüne](README.md#automatic-audio-and-bluetooth-service-recovery) bakın.
- **Bluetooth:** İlk eşleşme doğrulandı. Bazı uzun oturumlardan sonra yeniden bağlanma hatası görülüyor. Realtek `0BDA:C829` için [HS10 USB haritası ve tanılama adımlarını](README.md#bluetooth-connection-stability) kullanın. Ayrı [RTL8821C yazılımı](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/434343) deneyseldir. Tahoe kurucusu Bluetooth yazılımını ve sürüm sınırını korur.
- **Wi-Fi:** Tahoe profiliyle eşleşen RTL88WiFi kurulumunu kullanın. Bazı oturumlarda kopmalar sürüyor. Güncel kurucudan otomatik Wi-Fi açıp kapatma kaldırıldı.

### HDMI sesi, çalışırken takıp çıkarma ve Android TV yansıtma çalışıyor mu?

Cihaz sahibi, HDMI açılıştan önce bağlıyken görüntü aldığını bildirdi. HDMI sesi, çalışırken bağlantı değişimi ve kablo çıkarılınca dahili ekrana dönüş henüz çözülmedi. Güncel kurucu otomatik HDMI yönlendirmesi içermez. Google Cast ve AirPlay keşfi için paketteki `TV-Cast.command` dosyasını kullanın. İki cihazı aynı yerel ağa bağlayın. macOS Ekran Yansıtma menüsü AirPlay alıcısı gerektirir. Keşifte görünmek, alıcının hizmetini duyurduğunu gösterir.

### 8 GB RAM veya ısınma için ne kullanmalıyım?

- **8 GB RAM:** [RAM Auto 1.1](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/v2.9) içinden `Install-RAM.command` çalıştırın veya All-in-One 2.9’u kullanın. Oturumda otomatik başlar. Bellek baskısı sürerse penceresi algılanmayan belirli Apple yardımcı uygulamalarına normal kapanma isteği gönderir. `Status-RAM.command` durumu gösterir. `Remove-RAM.command` servisi kaldırır. Elle seçim için [RAM 1.0](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/ram-v1.0) kullanılabilir. macOS swap’ı otomatik yönetir. 16 GB fiziksel bellek için RAM yükseltmesi gerekir.
- **Isınma:** [Soğutma Profili 1.0](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/thermal-v1.0), macOS her iki ayarı da sunuyorsa pilde ve prizde Düşük Güç Modu’nu açar. Pakette önceki ayarları geri yükleme komutu vardır. Tepe performansı düşebilir. Hedef Dell’de uyumluluk ve sıcaklık düşüşü henüz ölçülmedi.

### Sorun oluşurken nasıl günlük alırım?

[System Logger 1.0](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/logs-v1.0) paketini indirin ve yazılabilir, `GBOS` adlı bir birim bağlayın. Paket yerel gece yarısından itibaren erişilebilen macOS günlüklerini alır. Canlı hataları ve performans örneklerini kaydeder. Daha az canlı kayıt için `Vostro-Logs-Light.command` kullanın. Sorunu yeniden oluşturun, saatini not edin ve USB’yi çıkarmadan önce Control-C ile durdurun. YouTube ve medya kayıtları macOS’un kaydettikleriyle sınırlıdır. Tarayıcı geliştirici konsolunu ayrıca kaydedin. Sistem günlükleri kişisel veri içerebildiğinden paylaşmadan önce inceleyin.

### Bu Mac Hakkında ve App Store giriş hatası

Cihaz sahibi Bu Mac Hakkında ekranının tekrar çalıştığını bildirdi. Güncel sürümde bunun için doğrulanmış bağımsız bir yama bulunmuyor. App Store, Apple Hesabı’nın kilitli olduğunu söylüyorsa durumu [Apple Hesabı kurtarma sayfasından](https://iforgot.apple.com/) kontrol edin. EFI ve kurulum paketlerinde hesap kilidi için doğrulanmış bir düzeltme yoktur.
