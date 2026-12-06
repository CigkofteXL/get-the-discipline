# Get The Discipline (GTD)

Offline-first, gizlilik odaklı ve modüler **disiplin + PMO bırakma** Flutter uygulaması.

## Özellikler (v1 Çekirdek)
- **Panel (`dashboard`):** Canlı temiz süre sayacı, kilometre taşı ilerleme halkası, günlük yemin, bozulma analiz kaydı ve kişisel manifesto.
- **Protokol (`protocol`):** Kategorili günlük disiplin görevleri (gece yarısı otomatik yenilenir) ve 25 / 50 / 90 dk Derin Odak zamanlayıcısı.
- **Kriz Modu (`panic`):** 4-4-4-4 animasyonlu kutu nefes egzersizi, kişisel manifesto hatırlatması ve anlık fiziksel aksiyon listesi.
- **Analiz & Kalkan (`shield`):** Tetikleyici analizi, sıfırlama geçmişi, kilometre taşları, tek tıkla kopyalanabilir ücretsiz DNS adresleri ve Linux `/etc/hosts` dışa aktarımı.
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
    ├── dashboard/
    │   ├── dashboard_screen.dart
    │   └── widgets/streak_ring.dart
    ├── panic/panic_screen.dart
    ├── protocol/protocol_screen.dart
    ├── shell/main_shell.dart
    └── shield/shield_screen.dart
```

## Kurulum ve Çalıştırma (Fedora Linux / Android)

Repoda platform klasörleri (`linux/`, `android/` vb.) şişkinlik yapmaması için tutulmaz. Klonladıktan sonra tek komutla oluşturabilirsin:

```bash
cd get-the-discipline
flutter create . --project-name get_the_discipline
flutter pub get
flutter run -d linux
```

Testleri çalıştırmak için:
```bash
flutter test
```
