# Vostro 3520 v2.6 · Dahili ekran

> **TR** · Yeni kurulumda önce macOS Sequoia’yı indirip kurun. Açılışı doğrulayın, çalışan bir USB ve EFI yedeği hazırlayın ve ardından macOS Tahoe 26.7.4’e yükseltin. Zaten Tahoe kullanıyorsanız Sequoia adımını atlayın.
>
> **EN** · For a fresh installation, download and install macOS Sequoia first. Verify that it boots, keep a bootable USB and an EFI backup, then upgrade to macOS Tahoe 26.7.4. If you already run Tahoe, skip the Sequoia step.

Çalışan bir USB EFI hazır tut. Dell’de yalnızca HDMI desteğini kaldırmak için **Remove-HDMI.command** dosyasını normal kullanıcı olarak aç. Yönetici parolasını isteyen Terminal’e gir ve işlem tamamlanınca yeniden başlat.

Araç bu kullanıcıdaki eski otomatik ekran ve ses yönlendirmesini kaldırır. Dahili OpenCore yapılandırmasında eşleşen onboard-1 verilerini temizler. v2.3 yedeğinde önceden var olan anahtarları korur. Değişiklik yaparsa eski dosyayı EFI/OC/Vostro-2.6-backup.XXXXXX altında saklar. Sonraki EFI değişikliklerinden önce geri dönmek için bu yedekteki config.plist dosyasını EFI/OC içine geri kopyala.

Install.command ve Kur.command aynı temizliğe ek olarak DellPanel’i yeniden kurar. Kablosuz yansıtma ayrı kalır. Kext’ler, dahili ses ve kablosuz sürücüler değiştirilmez. Fiziksel port macOS üzerinden hâlâ çalışabilir. Eski kurucuları tekrar çalıştırma.

Intel Tahoe 26 ve Sequoia 15 kabul edilir. Kullanıcının bildirdiği Tahoe 26.7.4 sürümünde Dell üzerinde test yapılmadı.
