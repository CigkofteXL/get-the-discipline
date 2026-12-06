# Get The Discipline (GTD)

Offline-first, gizlilik odaklı ve modüler **disiplin + PMO bırakma** Flutter uygulaması.

## Özellikler (v1)
- **İlk Kurulum (`onboarding`):** 3 adımlı hızlı kurulum (başlangıç tarihi taşıma, ana tetikleyiciler ve tek cümlelik kişisel yemin).
- **Panel (`dashboard`):** Obsidyen zemin üzerinde kutusuz hero temiz süre sayacı, kilometre taşı ilerleme halkası, özet şeridi, günlük tek dokunuş kontrolü (`Temiz / Zorlandım / Bozdum`) ve kişisel manifesto.
- **Takvim (`calendar`):** Aylık zincir takvimi, gün bazlı durum işaretleme ve son 28 günlük tutarlılık ısı haritası (heatmap).
- **Protokol (`protocol`):** 25 / 50 / 90 dk Derin Odak zamanlayıcısı ve gece yarısı otomatik yenilenen kategorili günlük disiplin görevleri.
- **Kriz Modu (`panic`):** 4-4-4-4 animasyonlu kutu nefes egzersizi, kendi yazdığın bırakma sebeplerini sırayla gösteren hatırlatma kartı ve fiziksel aksiyon listesi.
- **Kalkan & Analiz (`shield`):** Kişisel bırakma sebepleri, tek tıkla kopyalanabilir ücretsiz DNS adresleri, özel domain listesi + Linux `/etc/hosts` dışa aktarımı, tetikleyici analizi, kilometre taşları ve sıfırlama geçmişi.
- **Kalıcı Yerel Kayıt (`storage`):** Tüm veriler `shared_preferences` ile tamamen cihaz içinde saklanır.

## Klasör Yapısı
```text
lib/
├── main.dart
├── core/
│   ├── models/gtd_models.dart
│   ├── state/gtd_controller.dart
│   ├── storage/local_storage.dart
│   └── theme/app_theme.dart
└── features/
    ├── calendar/calendar_screen.dart
    ├── dashboard/
    │   ├── dashboard_screen.dart
    │   └── widgets/streak_ring.dart
    ├── onboarding/onboarding_screen.dart
    ├── panic/panic_screen.dart
    ├── protocol/protocol_screen.dart
    ├── shell/main_shell.dart
    └── shield/shield_screen.dart
```

## Kurulum ve Çalıştırma (Fedora Linux / Android)

```bash
cd get-the-discipline
flutter create --platforms=linux,android --project-name get_the_discipline .
flutter pub get
flutter run -d linux
```

Testleri çalıştırmak için:
```bash
flutter test
```
