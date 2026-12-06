# Get The Discipline (GTD)

Offline-first, gizlilik odaklı, reklamsız ve modüler **disiplin + alışkanlık/bağımlılık bırakma** Flutter uygulaması.

## Felsefe ve Yaklaşım

> **"İradeye güvenme; kaçış yollarını kilitle, yerine disiplin koy."**

Get The Discipline, önce geliştiricisinin kendi günlük ihtiyacını çözmek, ardından aynı mücadeleyi veren herkesin karşılıksız faydalanabileceği sade ve güvenilir bir araç bırakmak için başlatıldı.

- **İrade Değil, Sistem:** Dürtü anında insanın zihni en kısa kaçış yolunu arar. Bu yüzden GTD, sadece motivasyon sözleri göstermek yerine tetikleyicilere giden yolları zorlaştırmayı (DNS/VPN engelleme, soğuma süreli kilitler) ve yerine net günlük kurallar koymayı esas alır.
- **Paywall ve Reklam Yok:** İnsanların en zorlandığı ve destek aradığı bir konuda temel istatistiklerin, engelleme araçlarının veya kriz desteğinin abonelik duvarları arkasına kilitlenmesini doğru bulmuyoruz. GTD ücretsiz, reklamsız ve açık kaynak kalacaktır.
- **Ego Değil, İstikamet:** Amaç yüksek gün sayılarıyla övünmek değil; dürüst bir öz-muhasebe yapmak, tetikleyicileri tanımak ve istikrarlı bir disiplin inşa etmektir.
- **Tam Gizlilik (Offline-First):** Bu kadar mahrem bir konuda verilerin hiçbir sunucuya gitmemesi gerekir. Tüm kayıtlar yalnızca kullanıcının kendi cihazında tutulur.

## Geliştirme İlkeleri (Katkıcılar ve Yapay Zeka Araçları İçin)

Bu projede kod yazarken veya yeni özellik planlarken aşağıdaki sınırlar korunur:

1. **Sade Çekirdek (Scope Creep'e Hayır):** Onlarca yarım özellik eklemek yerine az sayıda temel özelliği (sayaç, kriz müdahalesi, takvim, odak, engelleme) hatasız ve hızlı çalıştırmak önceliktir.
2. **Önce Mobil (Android):** Ana hedef telefon kullanımıdır; sistem seviyesindeki engelleme ve kilit mekanizmaları Android odaklı tasarlanır.
3. **Sürtünme Prensibi:** Kötü alışkanlığa giden yolları (kaçış tarayıcıları, anlık silme/kapatma) zorlaştır; iyi alışkanlığa (kriz modu, odak sayacı, günlük kontrol) tek dokunuşla ulaş.
4. **Ciddi ve Sessiz Arayüz:** Göz yormayan, dikkat dağıtmayan, koyu ve sade bir görsel dil kullanılır.
5. **Modüler Yapı:** Her özellik kendi klasöründe, tek dosyaya yığılmadan ve okunabilir şekilde geliştirilir.

---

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
