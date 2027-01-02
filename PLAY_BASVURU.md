# Google Play başvuru rehberi

## 1. İmza anahtarı (bilgisayarda, bir kez)

```
keytool -genkeypair -v -keystore upload.jks -storetype PKCS12 -alias upload -keyalg RSA -keysize 2048 -validity 10000
```

Parolayı kendin belirle. `upload.jks` dosyasını ve parolayı yedekle, repoya koyma.
PowerShell'de base64'e çevirip panoya kopyala:

```
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$PWD\upload.jks")) | Set-Clipboard
```

GitHub > Settings > Secrets and variables > Actions altına iki secret ekle:

- `KEYSTORE_BASE64`: panodaki metin
- `KEYSTORE_PASSWORD`: belirlediğin parola

## 2. AAB üretimi

Actions > Build Google Play AAB > Run workflow. Çıkan zip'in içindeki `app-release.aab` yüklenecek dosyadır.
Her yeni yüklemede `pubspec.yaml` içindeki `+6` sayısını artır.

## 3. Play Console

1. Uygulama oluştur: ad aşağıda, dil Türkçe, Uygulama, Ücretsiz.
2. Uygulama içeriği formlarını doldur (bölüm 5).
3. Mağaza girişini doldur (bölüm 4).
4. Test > Kapalı test: AAB'yi yükle, test kullanıcısı olarak bir Google Grubu ekle, ülkeleri seç, incelemeye gönder.
5. Onaydan sonra katılım linkini paylaş. En az 12 kişi 14 gün aralıksız kayıtlı kalınca üretim erişimine başvur.

## 4. Mağaza girişi

**Ad:** Eureka: Yarış Haberleri

**Kısa açıklama:** Motor sporları haberleri, puan durumu, yarış takvimi ve analiz.

**Tam açıklama:**

Eureka, yarış hafta sonlarını tek yerden takip etmen için hazırlanmış bağımsız bir uygulama.

• Seçtiğin kaynaklardan güncel haber başlıkları
• Pilot ve takım puan durumu
• Yarış takvimi, hava durumu ve pistlere uzaklık
• Tur süreleri, lastik ve pit stop verileriyle yarış analizi
• Sıralama, sprint ve yarış öncesi hatırlatma
• Kendi Gemini anahtarınla isteğe bağlı yapay zekâ yorumu
• Hesap açma, reklam ve izleyici yok

Eureka resmî bir uygulama değildir. Formula 1, FIA veya takımlarla bağlantısı yoktur.

**Kategori:** Spor

**Görseller:** 512x512 ikon, 1024x500 öne çıkan görsel, en az 2 telefon ekran görüntüsü.
Ekran görüntülerini Play sürümünden al. Repodaki `screenshots` klasörünü kullanma: takım logosu, pilot fotoğrafı veya haber fotoğrafı görünmemeli.

## 5. Uygulama içeriği yanıtları

- **Gizlilik politikası:** https://github.com/sumire4/eureka/blob/master/PRIVACY.md
- **Reklam:** Hayır
- **Uygulama erişimi:** Giriş gerekmez. Gemini bölümünün kullanıcının kendi anahtarını istediğini not olarak yaz.
- **Hedef kitle:** 13 yaş altını seçme
- **Haber uygulaması:** Evet, başka kaynakları derleyen uygulama. Kaynakları ve iletişim bilgisini yaz.
- **Veri güvenliği:** Yaklaşık konum isteğe bağlı olarak Open-Meteo'ya gider, amaç uygulama işlevi. Gemini açılırsa haber metni ve yarış verisi Google'a gider. Veriler şifreli bağlantıyla iletilir mi sorusuna, eklenebilen haber akışları http olabiliyorsa dikkatli yanıt ver.
- **Finans, sağlık, devlet:** Yok
