## [v2.5 deneysel ekran ve Realtek güncellemesi](v2.5/README.tr.md)

HDMI görüntüsü açılışta doğrulandı. Ses, kabloyu takıp çıkarma, tam ekran ve uzun süreli kablosuz bağlantı sorunları test bekliyor.

## Eski sürümler

## DellPanel 2.4.1 · Tam ekran oyun yaması

[Yamayı indir](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/v2.4.1) · [Türkçe yönergeler](v2.4.1/README.tr.md)

v2.4 kurulumundan sonra ZIP’i çıkarıp `Install.command` dosyasını aç. Minecraft’ta sonuç henüz doğrulanmadı. Önceki sürüme dönmek için `Restore-2.4.command` dosyasını aç.

# Vostro All-in-one Installer v2.4 • Intel Sequoia • Deneysel HDMI desteği

1. Çalışan USB OpenCore kopyanızı hazır tutun. Arşivin tamamını çıkartın. Dell'in Sequoia masaüstünde Install.command veya Kur.command dosyalarından yalnızca birini açın. Terminal sorarsa yönetici parolanızı girin. Kurulum mevcut dahili EFI/OC/config.plist içinde Intel grafik ve ses denetleyicisine aynı hda-gfx değerini ekler. Önceki dosya EFI/OC/Vostro-HDMI-2.3/before içindedir. Restore-HDMI.command bu değişikliği ve HDMI kullanıcı yardımcısını kaldırır. Arada yapılandırma değişmişse geri alma dosyanın üzerine yazmaz.
2. TV'yi açın, doğru HDMI girişini seçin ve kablo takılıyken Dell'i yeniden başlatın. HDMI-Detect.command Intel framebuffer sürücüsüne yeniden algılama isteği yollar. HDMI-Status.command masaüstüne rapor bırakır. Görüntü karanlıksa ve bir harici ekran algılanmışsa HDMI-1080p.command ile genişletilmiş ekranda 1920×1080 59,94/60 Hz deneyin. Mod listede olmalı. Yansıtma için Sistem Ayarları > Ekranlar bölümünde TV'yi seçin.
3. Oturumda çalışan yardımcı, CoreAudio'da tek bir aktif HDMI ses aygıtı belirdiğinde onu varsayılan çıkış yapar. Sonradan elle yapılan seçime saygı duyar. Harici ekran sayısı sanal ekranları da içerebilir. Sistemin bildirmediği bir kablo veya ses aygıtı için fiziksel durum belirsizdir. CS8409HDA dahili ses sürücüsüdür. Bu sürüm yeni bir Intel HDMI codec sürücüsü içermez. DVI modunda ses taşınmaz.
4. TV-Cast.command ağda Google Cast ve AirPlay duyurularını arar. TV ile bilgisayarı aynı yerel ağa bağlayın. Android TV'de Google Cast alıcısını açın. Sequoia'da Chrome için Yerel Ağ iznini, tüm ekranı paylaşacaksanız Ekran ve Sistem Sesi Kaydı iznini onaylayın. Chrome'u yeniden başlatıp Yayınla menüsünü kullanın. macOS Denetim Merkezi AirPlay alıcısı gerektirir. Arama sonucu tek başına Chrome'un izin durumunu göstermez.

5. Tam ekran kararması için DellPanel, servis izleyicisi, Wi-Fi kurtarma, Bluetooth ses yardımcısı ve Attesor otomatik kurulur. TV taraması isteğe bağlıdır ve yaklaşık 9 saniye sürer. Ana kurulum güncelleme tercihlerini değiştirmez. Ayrı Vostro-Services.command otomatik güncellemeleri kapatır ve isteğe bağlı ARM önbelleğini sunar.
6. Restore-HDMI.command yalnız HDMI değişikliklerini geri alır. Tam ekran yardımcısını kaldırmak için paket dizininde `bash Fullscreen.command remove` çalıştırın. HDMI ve yansıtma bu Dell üzerinde henüz doğrulanmadı.
