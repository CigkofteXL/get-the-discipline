# Get The Discipline (GTD)

Çevrimdışı çalışan, reklamsız, aboneliksiz ve gizlilik odaklı Android disiplin ve bağımlılık bırakma uygulaması (Flutter + Kotlin).

## Neden Yapıldı ve Felsefesi

> **"İradeye güvenme; kaçış yollarını kilitle, yerine düzen koy."**

Bu uygulama önce kendi günlük ihtiyacımı çözmek, sonra aynı konuda zorlanan başkalarının da ücretsiz ve temiz bir araç kullanabilmesi için geliştirildi.

- **Sistem, iradeden dayanıklıdır:** Dürtü anında en zayıf şey iradedir. Bu yüzden uygulama yalnızca sayaç ve söz göstermek yerine erişimi zorlaştırmayı hedefler (yerel DNS filtrelemeli VPN, soğuma süreli Katı Mod, kaçış uygulamalarını engelleme).
- **Tamamen ücretsiz ve reklamsız:** İnsanların kurtulmaya çalıştığı alışkanlıklar üzerinden abonelik satmak veya temel özellikleri kilitlemek bu projenin anlayışına ters.
- **Şov değil, dürüst takip:** Yüksek gün sayılarıyla övünmek ya da bir kötü alışkanlığı başka bir yanlışla değiştirmek gibi yaklaşımlardan uzaktır. Amaç kişinin kendiyle dürüstçe yüzleşmesi, tetikleyicilerini görmesi ve istikrarlı bir düzen kurmasıdır.
- **Veri cihazda kalır:** Kayıtlar, notlar ve engelleme listeleri hiçbir sunucuya gönderilmez; tamamı telefonun yerel hafızasında saklanır.
- **Kullanıcı onayı ve şeffaf çıkış:** Katı Mod ve engelleme izinleri tamamen kullanıcının kendi isteğiyle açılır. Kapatmak veya kaldırmak için sonsuz kilit değil, dürtü dalgasının geçmesini sağlayan soğuma süresi (cooldown) uygulanır.

*Not: Dini içerik ve ibadet takibi için ayrı bir proje planlandığından GTD genel ve sade bir disiplin aracı olarak tutulur.*

## Geliştirme İlkeleri (Katkıcılar ve Yapay Zeka Araçları İçin)

1. **Sade çekirdek:** Kullanılmayacak karmaşık özellikler (canlı sohbet, topluluk akışı, gereksiz oyunlaştırma) eklenmez; temel özelliklerin sağlam çalışması önceliklidir.
2. **Sade Türkçe dil:** Ekrandaki metinler düz ve anlaşılır olur. Gereksiz süslü veya yapay kelimeler yerine herkesin bildiği adlar kullanılır (`Ana Sayfa`, `Takvim`, `Görevler`, `Rehber`, `Ayarlar`).
3. **Android öncelikli:** Asıl kullanım alanı telefondur. Engelleyici, bildirim ve kilit mekanizmaları dış paket bağımlılığı büyütülmeden doğrudan Android native API'leri (Kotlin) ile yazılır.
4. **Sürtünme kuralı:** Kötü alışkanlığa giden yollar zahmetli; kriz modu, görev tikleme ve odak sayacı ise tek dokunuşluk olur.
5. **Temiz arayüz:** Koyu zemin (`#030305`) ve tek vurgu rengi (`#FFC300`) ile sade, dikkat dağıtmayan bir tasarım korunur.
6. **Modüler yapı:** Her ekran kendi klasöründe tutulur, büyük bileşenler ayrı dosyalara bölünür.

---

## Mevcut Özellikler

- **Ana Sayfa (`dashboard`):** Çoklu bağımlılık sayaçları (her biri için ayrı başlangıç tarihi/saati, en iyi seri, günlük kayıt ve sıfırlama geçmişi), isteğe bağlı günlük TL ve dakika girişiyle canlı tasarruf hesabı, 15 dakikalık spam korumalı "Dürtüyü Yendim" kaydı, günlük kontrol (`Temiz / Zorlandım / Bozdum`), günlük görev özeti ve "Neden Başladım?" notu. Aynı gün içinde yanlışlıkla yapılan sıfırlama geri alındığında önceki seri kurtarılır.
- **Takvim (`calendar`):** Üstte hızlı sayaç değiştirme çubuğu, aylık durum takvimi, tutarlılık yüzdesi ve son 28 gün ısı haritası.
- **Görevler (`protocol`):** 25 / 50 / 90 dk hazır seçenekli ve 1–360 dk özel süreli odak zamanlayıcısı; gece yarısı otomatik sıfırlanan, dinamik kategori ekleme/silme destekli günlük görev listesi.
- **Rehber (`guide`):** Tamamen çevrimdışı okunabilen, kısa ve pratik başlıklar (dürtü dalgası, kaçış yollarını kilitleme, gece telefon kuralı, HALT kontrolü vb.).
- **Kriz Modu (`panic`):** 4-4-4-4 nefes egzersizi, kayıtlı bırakma sebepleri ve hemen uygulanacak fiziksel adımlar.
- **Ayarlar (`shield`):**
  - **Katı Mod:** Cihaz Yöneticisi (`DeviceAdmin`) ve Erişilebilirlik Servisi (`AccessibilityService`) kullanarak soğuma süreli silme/değişiklik koruması ve seçilen kaçış uygulamalarını (tarayıcı, VPN, sosyal medya vb.) engelleme.
  - **Yerel Site Engelleyici:** Dışarıya veri göndermeyen, yalnızca cihaz içi DNS sorgularını filtreleyen Android `VpnService`. Özel engelleme listesine eklenen alan adlarını (ve alt domainlerini) anında engeller.
  - **Hatırlatıcılar:** Android `AlarmManager` tabanlı sabah, akşam ve riskli saat bildirimleri (telefon yeniden başladığında otomatik yeniden kurulur) ve test bildirimi.
  - **Sayaç ve Tercihler:** Seriyi sıfırlamadan başlangıç tarihi/saati, ana tetikleyiciler ve ana not güncelleme; bırakma sebepleri, hazır ücretsiz DNS adresleri, hosts çıktısı, tetikleyici analizi, hedefler ve sıfırlama geçmişi.

## Klasör Yapısı

```text
android/app/src/main/kotlin/com/example/get_the_discipline/
├── MainActivity.kt               # Flutter <-> Android MethodChannel köprüsü (gtd/native)
├── GtdVpnService.kt              # Yerel DNS tabanlı özel site engelleyici
├── ReminderScheduler.kt          # Günlük yerel hatırlatıcı planlayıcı
├── ReminderReceiver.kt           # Bildirim gösterimi ve boot sonrası yeniden kurulum
├── StrictModeManager.kt          # Katı Mod ayarları, soğuma süresi ve engelli uygulama listesi
├── GtdDeviceAdminReceiver.kt     # Kaldırma koruması (DeviceAdmin)
└── GtdAccessibilityService.kt    # Kaçış uygulamaları ve ayar koruma servisi

lib/
├── main.dart
├── core/
│   ├── models/gtd_models.dart
│   ├── services/native_bridge.dart
│   ├── state/gtd_controller.dart
│   ├── storage/local_storage.dart
│   └── theme/
│       ├── addiction_switcher.dart
│       └── app_theme.dart
└── features/
    ├── calendar/calendar_screen.dart
    ├── dashboard/
    │   ├── dashboard_screen.dart
    │   └── widgets/streak_ring.dart
    ├── guide/guide_screen.dart
    ├── onboarding/onboarding_screen.dart
    ├── panic/panic_screen.dart
    ├── protocol/protocol_screen.dart
    ├── shell/main_shell.dart
    └── shield/
        ├── shield_screen.dart
        └── strict_mode_card.dart
```

## Derleme ve Kurulum

`main` branch'ine yapılan her kod değişikliğinde GitHub Actions (`.github/workflows/build-apk.yml`) otomatik olarak `android-arm64` release APK üretip **Releases** bölümüne `gtd-latest.apk` adıyla yükler.

Yerelde çalıştırmak için:

```bash
flutter pub get
flutter run
```

Testleri çalıştırmak için:

```bash
flutter test
```

*Not: GitHub Secrets altında keystore bilgileri tanımlıysa APK sabit release anahtarıyla, tanımlı değilse geçici debug anahtarıyla imzalanır.*

## Teknik Kısıtlar

- **Yerel VPN site engelleyici:** Telefonun sistem ayarlarındaki *Özel DNS* seçeneği `Kapalı` veya `Otomatik` olmalıdır. Tarayıcı içi güvenli DNS (DoH) veya dahili VPN kullanan uygulamalar (ör. Opera) yerel DNS filtresini atlayabilir; bu uygulamaları Katı Mod üzerinden engellemek önerilir.
- **Play Store dışı APK kurulumu (Android 13+):** Erişilebilirlik iznini açarken Android *Kısıtlı ayar* uyarısı verirse, *Ayarlar → Uygulamalar → Get The Discipline → Sağ üst üç nokta (⋮) → Kısıtlı ayarlara izin ver* adımından sonra tekrar aktif edilebilir.
