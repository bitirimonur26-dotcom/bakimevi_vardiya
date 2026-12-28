# Bakımevi Vardiya — iOS & Android Kurulum Rehberi

Bu paket, defter taslağınıza göre hazırlanmış **gerçek yerel iOS (SwiftUI .ipa)** ve **Android (Flutter .apk)** uygulamalarını tek depoda sunar. Mac bilgisayarınız olmadan GitHub Actions üzerinden her iki kurulum dosyasını otomatik üretebilirsiniz.

## Paket İçeriği
- `1_iOS_SwiftUI/`: iPhone (iOS 16+) Native SwiftUI uygulaması (`UNUserNotificationCenter` alarmları, 4 tema, otomatik güncelleme, 11 aylık gömülü veri).
- `2_Android_Flutter/`: Android 8.0+ (`minSdk 26`) Flutter uygulaması (`flutter_local_notifications` alarmları, 4 tema, otomatik güncelleme, 11 aylık gömülü veri).
- `SharedLibrary/`: Ortak tema belirteçleri (`design_tokens.json`), 11 aylık tablo verisi (`bakimevi_seed.json`) ve gizli Google E-Tablolar için hazır `GoogleAppsScript_Code.gs`.
- `.github/workflows/build_ios_android.yml`: Tek `git push` ile hem `BakimeviVardiya-iOS.ipa` hem `app-release.apk` üreten derleme hattı.

## Adım 1 — Windows PowerShell ile GitHub'a Yükleme (Derlemeyi Başlat)
1. ZIP dosyasını bir klasöre çıkarın ve o klasörde PowerShell açın.
2. GitHub'da yeni bir boş repo (örneğin `bakimevi-vardiya`) oluşturun ve şu komutları çalıştırın:

```powershell
git init
git add .
git commit -m "Bakimevi Vardiya iOS ve Android uygulamasi"
git branch -M main
git remote add origin https://github.com/KULLANICI_ADINIZ/bakimevi-vardiya.git
git push -u origin main
```

3. GitHub deponuzda **Actions** sekmesine girin (~5 dakika içinde iki dosya hazır olur):
   - **BakimeviVardiya-Android-APK** (`app-release.apk`) → Doğrudan Android telefonunuza aktarıp kurun.
   - **BakimeviVardiya-iOS-IPA** (`BakimeviVardiya-iOS.ipa`) → Windows'tan **Sideloadly** veya **AltStore** ile iPhone'unuza yükleyin.

## Adım 2 — Google E-Tablonuzun Canlı Güncellenmesi
- **Yöntem A (En Kolay):** Google E-Tablonuzda *Paylaş → Bağlantıya sahip olan herkes görüntüleyebilir* seçeneğini açın. Uygulama içindeki **Linkten Şimdi Güncelle** ve otomatik güncelleme (`30 dk` / `1 saat` / `Her gün 18:00`) doğrudan çalışır.
- **Yöntem B (Gizli Tablo & Tüm Sekmeler):** `SharedLibrary/GoogleAppsScript_Code.gs` kodunu E-Tablonuzda *Uzantılar → Apps Script* içine yapıştırıp *Dağıt → Web uygulaması (Erişim: Herkes)* olarak yayınlayın ve oluşan URL'yi uygulamadaki **Profil / Ayarlar → Apps Script URL** alanına girin.
