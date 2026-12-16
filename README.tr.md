# Dell Vostro 3520 · Intel · v2.8

**Önce macOS Sequoia’yı indirip kurun. Açılışı doğruladıktan sonra macOS Tahoe 26.7.4’e yükseltin.** Bu proje için önerilen sıradır. Zaten Tahoe kullanıyorsanız Sequoia’yı yeniden kurmayın. Önce çalışır bir USB EFI ve ayrı yedek hazırlayın.

- EFI-Creator klasöründe temiz EFI şablonu bulunur. Eşleşen V12-Dell kaynak EFI ile bu klasörde `python3 efi_creator.py /kaynak/EFI ~/Desktop/Vostro28/EFI` çalıştırın. Üretilen kimlikleri paylaşmayın. Üçüncü taraf EFI ikili dosyaları pakette yoktur.
- Mevcut dahili V12-Dell OpenCore kurulumu için tam ZIP’i çıkarın. Install.command veya Kur.command dosyalarından birini çalıştırın ve yeniden başlatın. Kurucu mevcut kimlikleri korur. Sıfırdan önyükleyici kurmaz.
- Beş ekran ve üç imleç yaması, Wi-Fi ve CS8409HDA için Darwin 25 ayarları, DellPanel, XeSpeakers, servis izleyicisi, Bluetooth ses yardımcısı ve Attesor dahildir. Bluetooth sürücüsü ve sürüm sınırı korunur. HDMI yönlendirmesi kaldırılır. WhateverXe 0.9.0 kullanmayın. Uyumlu macOS grafik bileşenleri ayrıca gerekir.
- Ses çıkışı görünmezse yeniden başlatıp Install-Audio.command çalıştırın. Report.command rapor oluşturur. Restore-EFI.command yalnızca eşleşen config.plist yedeğini geri yükler. Açılış olmazsa USB’den başlatıp dahili EFI/OC/Vostro-2.8/before dosyasını EFI/OC/config.plist olarak geri kopyalayın.
- EFI kopyasında test edildi. Tahoe 26.7.4 üzerinde donanım doğrulaması bekleniyor.

[v2.8 paketini indir](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/v2.8) · [English](README.md)
