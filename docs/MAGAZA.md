# Mağaza yayın notları (Samsung Galaxy Store + Huawei AppGallery)

## Uygulama bilgileri
- **Ad:** YKS Asistanım
- **Paket adı:** com.cyraennn.yks_asistani
- **Kategori:** Eğitim
- **Yaş derecelendirmesi:** 3+ / Herkes (şiddet, kumar vb. içerik yok)
- **Gizlilik politikası:** https://cyraennn.github.io/yks-asistanim/gizlilik.html
  (GitHub → repo Settings → Pages → Branch: `main`, klasör: `/docs` → Save)
- **İletişim e-postası:** sezaikumru2@gmail.com

## Kısa açıklama (80 karakter)
YKS'ye yapay zekâ ile hazırlan: soru çöz, konu çalış, test üret.

## Uzun açıklama
YKS Asistanım, TYT ve AYT'ye hazırlanan öğrenciler için yapay zekâ destekli ücretsiz bir çalışma asistanıdır.

📸 Fotoğrafla soru çöz – Takıldığın sorunun fotoğrafını çek, adım adım çözümünü gör.
📚 Konu anlatımı – TYT/AYT konularını sor, örneklerle sade anlatım al.
📝 Test üret – Seçtiğin ders ve konudan 5 şıklı test çöz, netini ve doğru/yanlışlarını gör.
📄 PDF'ten soru – Kendi kitabının/fasikülünün PDF'ini yükle, sayfalardan soru çözdür ya da yeni sorular üret.
🎙️ Sesli asistan – Konuşarak soru sor, cevabı sesli dinle.

Nasıl çalışır?
Uygulama yapay zekâ için OpenRouter'ı kullanır. İlk açılışta ücretsiz OpenRouter hesabınla giriş yapman yeterli (kredi kartı gerekmez). Ücretsiz hesapta günde yaklaşık 50 soru hakkın olur. Anahtarın sadece telefonunda şifreli saklanır.

Not: Yapay zekâ hata yapabilir; önemli konularda cevapları kitabın ve öğretmeninle kontrol et.

## Anahtar kelimeler
yks, tyt, ayt, soru çözme, yapay zeka, ders çalışma, sınav hazırlık, test, matematik, üniversite sınavı

## Ekran görüntüleri
En az 4 tane, telefon boyutunda (1080x1920 ya da 1080x2340):
1. Giriş ekranı  2. Asistan sohbeti (fotoğraflı soru çözümü)  3. Test ekranı  4. Konular  5. PDF ekranı

## Yayın imzası (bir kere yapılır — dosyayı ve şifreleri KAYBETME)
```
keytool -genkey -v -keystore %USERPROFILE%\yks-yayin.jks -keyalg RSA -keysize 2048 -validity 10000 -alias yks
```
`android/key.properties` dosyası (git'e eklenmez):
```
storePassword=SIFRE
keyPassword=SIFRE
keyAlias=yks
storeFile=C:\\Users\\sezai\\yks-yayin.jks
```

## Derleme
- Galaxy Store APK istiyor (AAB desteklemiyor): `flutter build apk --release`
- Huawei AppGallery: APK ya da AAB kabul eder: `flutter build apk --release`
- Çıktı: `build/app/outputs/flutter-apk/app-release.apk`

## Reklam (2. adım)
- Samsung sürümü: Google AdMob (ücretsiz hesap, AdMob uygulama ID'si gerekir)
- Huawei sürümü: Petal Ads (Huawei geliştirici hesabı + satıcı doğrulaması gerekir)
- Her iki hesap açıldıktan sonra reklam kodu ve iki ayrı derleme ayarı eklenecek.
