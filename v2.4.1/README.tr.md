# DellPanel 2.4.1 · Intel macOS Sequoia

> **TR** · Yeni kurulumda önce macOS Sequoia’yı indirip kurun. Açılışı doğrulayın, çalışan bir USB ve EFI yedeği hazırlayın ve ardından macOS Tahoe 26.7.4’e yükseltin. Zaten Tahoe kullanıyorsanız Sequoia adımını atlayın.
>
> **EN** · For a fresh installation, download and install macOS Sequoia first. Verify that it boots, keep a bootable USB and an EFI backup, then upgrade to macOS Tahoe 26.7.4. If you already run Tahoe, skip the Sequoia step.
>
> **Legacy Sequoia package** · For Tahoe use [v2.9](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/v2.9). **Eski Sequoia paketi** · Tahoe için v2.9’u kullanın.

Oyunu kapat, ZIP’i çıkart ve normal kullanıcı hesabından Install.command dosyasını aç. Oyunu yeniden başlat. Bu yamayı v2.4 ana paketinden sonra kur. Ana paketi tekrar çalıştırmak eski sürümü geri getirir.

Yalnızca DellPanel oturum yardımcısı yenilenir. EFI, sürücüler ve grafik hızlandırma değişmez. Dahili ekranda masaüstü dahil sol alt köşede tıklamaları engellemeyen, çok soluk 3 × 3 noktalık bir pencere çalışır. Pil tüketimi artabilir. Ekranı doğrudan devralan oyunlarda etkisiz kalabilir.

Tam ekranda fareyi oynatmadan 30 saniye bekle, başka bir masaüstüne geçip geri dön. Sorun sürerse masaüstü çözünürlüğünde kenarlıksız pencere modunu dene. Eski tarayıcı düzeltmesine dönmek için Restore-2.4.command dosyasını aç. Tamamen kaldırmak için bu klasörde `bash Install.command remove` çalıştır.
