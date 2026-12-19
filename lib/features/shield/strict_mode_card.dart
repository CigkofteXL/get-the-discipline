import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models/gtd_models.dart';
import '../../core/state/gtd_controller.dart';
import '../../core/theme/app_theme.dart';

const List<({String label, int minutes})> _kCooldownOptions = [
  (label: '2 dk (Test)', minutes: 2),
  (label: '1 sa', minutes: 60),
  (label: '6 sa', minutes: 360),
  (label: '12 sa', minutes: 720),
  (label: '24 sa', minutes: 1440),
];

const List<({String name, String pkg})> _kEscapeAppPresets = [
  (name: 'Opera', pkg: 'com.opera.browser'),
  (name: 'Opera GX', pkg: 'com.opera.gx'),
  (name: 'Opera Mini', pkg: 'com.opera.mini.native'),
  (name: 'Tor Browser', pkg: 'org.torproject.android'),
  (name: 'Brave', pkg: 'com.brave.browser'),
  (name: 'DuckDuckGo', pkg: 'com.duckduckgo.mobile.android'),
  (name: 'Proton VPN', pkg: 'ch.protonvpn.android'),
  (name: '1.1.1.1 WARP', pkg: 'com.cloudflare.onedotonedotonedotone'),
  (name: 'Thunder VPN', pkg: 'com.fast.free.unblock.thunder.vpn'),
  (name: 'SuperVPN', pkg: 'com.jrzheng.supervpnfree'),
];

const List<({int day, String label})> _kWeekdayOptions = [
  (day: 1, label: 'Pzt'),
  (day: 2, label: 'Sal'),
  (day: 3, label: 'Çar'),
  (day: 4, label: 'Per'),
  (day: 5, label: 'Cum'),
  (day: 6, label: 'Cmt'),
  (day: 7, label: 'Paz'),
];

String _formatCooldownLabel(int minutes) {
  if (minutes < 60) return '$minutes dk';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return m > 0 ? '$h sa $m dk' : '$h saat';
}

String _formatCountdownHms(int totalSeconds) {
  final safe = totalSeconds < 0 ? 0 : totalSeconds;
  final h = safe ~/ 3600;
  final m = (safe % 3600) ~/ 60;
  final s = safe % 60;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(h)}:${two(m)}:${two(s)}';
}

String _formatTimeOfDay(TimeOfDay t) {
  final h = t.hour.toString().padLeft(2, '0');
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

class StrictModeCard extends StatefulWidget {
  const StrictModeCard({
    super.key,
    required this.controller,
    required this.onMessage,
  });

  final GtdController controller;
  final void Function(String message) onMessage;

  @override
  State<StrictModeCard> createState() => _StrictModeCardState();
}

class _StrictModeCardState extends State<StrictModeCard>
    with WidgetsBindingObserver {
  final Map<String, String> _knownAppNames = {
    for (final p in _kEscapeAppPresets) p.pkg: p.name,
  };
  bool _busy = false;
  bool _loadingApps = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.refreshStrictModeStatus();
    widget.controller.refreshBatteryOptimizationStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.controller.refreshStrictModeStatus();
      widget.controller.refreshVpnStatus();
      widget.controller.refreshBatteryOptimizationStatus();
    }
  }

  String _displayNameFor(String pkg) => _knownAppNames[pkg] ?? pkg;

  Future<void> _handleDeviceAdminTap() async {
    if (_busy) return;
    final c = widget.controller;
    final s = c.strictMode;

    if (s.deviceAdminActive) {
      if (c.isStrictModeLocked) {
        widget.onMessage(
          'Katı Mod veya planlı kilit aktifken kaldırma koruması kapatılamaz.',
        );
        return;
      }
      final confirm = await _showConfirmDialog(
        title: 'KALDIRMA KORUMASINI KAPAT',
        body:
            'Cihaz Yöneticisi yetkisi kaldırılacak. Sonrasında uygulamayı normal şekilde silebilirsin.',
        confirmLabel: 'Kapat',
      );
      if (confirm != true || !mounted) return;
      setState(() => _busy = true);
      final removed = await c.removeDeviceAdmin();
      if (!mounted) return;
      setState(() => _busy = false);
      widget.onMessage(
        removed
            ? 'Cihaz Yöneticisi kaldırıldı.'
            : 'Cihaz Yöneticisi kaldırılamadı; telefon ayarlarından kapatabilirsin.',
      );
      return;
    }

    final action = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: GtdColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: GtdColors.borderStrong),
          ),
          title: Text(
            'KALDIRMA KORUMASI (CİHAZ YÖNETİCİSİ)',
            style: GtdText.label(color: GtdColors.accent),
          ),
          content: const SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Katı Mod açıkken uygulamanın tek dokunuşla silinmesini engeller. Cihazı sıfırlama veya verilerine erişme yetkisi yoktur.',
                  style: TextStyle(
                    fontSize: 13,
                    color: GtdColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  'Nasıl açılır? (Android 13–15+ / HyperOS):',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: GtdColors.accent,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '1) Önce "İzni Aç" butonuna bas. Sistem onay ekranı açılırsa kabul et (Xiaomi cihazlarda 10 sn geri sayım çıkabilir).\n'
                  '2) "İzin verilmedi" derse "Uygulama Bilgileri"ne gir, sağ üst üç noktadan (⋮) veya sayfanın en altından "Kısıtlı ayarlara izin ver" seçeneğini aç.\n'
                  '3) Geri dönüp tekrar "İzni Aç"a bas veya "Cihaz Yönetimi" kısayolundan Get The Discipline’i elle aktif et.',
                  style: TextStyle(
                    fontSize: 12,
                    color: GtdColors.textMuted,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('app_details'),
              style: TextButton.styleFrom(
                foregroundColor: GtdColors.textSecondary,
              ),
              child: const Text('Uygulama Bilgileri'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('admin_settings'),
              style: TextButton.styleFrom(
                foregroundColor: GtdColors.accent,
              ),
              child: const Text('Cihaz Yönetimi'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop('request'),
              style: ElevatedButton.styleFrom(
                backgroundColor: GtdColors.textPrimary,
                foregroundColor: GtdColors.bg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              child: const Text(
                'İzni Aç',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );

    if (action == null || !mounted) return;
    if (action == 'app_details') {
      await c.openAppDetailsSettings();
      return;
    }
    if (action == 'admin_settings') {
      await c.openDeviceAdminSettings();
      return;
    }

    setState(() => _busy = true);
    final granted = await c.requestDeviceAdmin();
    if (!mounted) return;
    setState(() => _busy = false);
    widget.onMessage(
      granted
          ? 'Kaldırma koruması (Cihaz Yöneticisi) aktif.'
          : 'İzin verilmedi. Önce Uygulama Bilgileri → Kısıtlı ayarlara izin ver adımını dene.',
    );
  }

  Future<void> _handleBatteryTap() async {
    final c = widget.controller;
    if (c.batteryOptimizationIgnored) {
      widget.onMessage(
        'Pil kısıtlaması zaten kapalı. Arka plan servisleri korunuyor.',
      );
      return;
    }
    final proceed = await _showConfirmDialog(
      title: 'PİL KISITLAMASINI KALDIR',
      body:
          'Xiaomi / HyperOS ve bazı Android cihazlar ekran kapandıktan sonra Erişilebilirlik ve yerel VPN servisini pil tasarrufuyla kapatabilir.\n\n'
          'Açılan pencerede pil kısıtlamasını "Kısıtlama yok" / "İzin ver" olarak seçmen önerilir.',
      confirmLabel: 'Ayarları Aç',
      accentConfirm: true,
    );
    if (proceed != true || !mounted) return;
    final opened = await c.requestIgnoreBatteryOptimizations();
    if (!mounted) return;
    if (!opened) {
      widget.onMessage(
        'Pil ayarları açılamadı. Uygulama Bilgileri → Pil tasarrufu bölümünden "Kısıtlama yok" seçebilirsin.',
      );
    }
  }

  Future<void> _handleAccessibilityTap() async {
    final c = widget.controller;
    final s = c.strictMode;

    if (s.accessibilityActive && c.isStrictModeLocked) {
      widget.onMessage(
        'Katı Mod veya planlı kilit aktifken erişilebilirlik servisi kapatılamaz.',
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: GtdColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: GtdColors.borderStrong),
          ),
          title: Text(
            'ERİŞİLEBİLİRLİK İZNİ',
            style: GtdText.label(color: GtdColors.accent),
          ),
          content: const SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Yalnızca Katı Mod veya Planlı Kilit aktifken iki şey yapar:\n'
                  '• Seçtiğin kaçış uygulamalarının (tarayıcı, VPN, sosyal medya vb.) açılmasını engeller.\n'
                  '• Koruma bitmeden Get The Discipline’in kaldırılmasını, durmaya zorlanmasını, verilerinin silinmesini veya saatin değiştirilmesini engeller.\n\n'
                  'Hiçbir şifre, mesaj veya kişisel veri toplanmaz.',
                  style: TextStyle(
                    fontSize: 13,
                    color: GtdColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  'Android 13+ (APK kurulumu) ipucu:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: GtdColors.accent,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Eğer "Kısıtlı ayar" uyarısı çıkarsa önce aşağıdaki butonla Uygulama Bilgileri ekranını aç, sağ üstteki üç noktaya (⋮) veya en alttaki "Kısıtlı ayarlara izin ver" satırına dokun; ardından Erişilebilirlik listesinde "Get The Discipline Katı Mod"u aç.',
                  style: TextStyle(
                    fontSize: 12,
                    color: GtdColors.textMuted,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                c.openAppDetailsSettings();
              },
              style: TextButton.styleFrom(
                foregroundColor: GtdColors.accent,
              ),
              child: const Text('Uygulama Bilgileri'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                c.openAccessibilitySettings();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: GtdColors.textPrimary,
                foregroundColor: GtdColors.bg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Erişilebilirlik Ayarları',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleSelectCooldown(int minutes) async {
    final c = widget.controller;
    if (c.strictMode.cooldownMinutes == minutes) return;
    HapticFeedback.selectionClick();
    final ok = await c.setStrictCooldown(minutes);
    if (!mounted) return;
    if (!ok) {
      widget.onMessage(
        'Katı Mod kilitliyken soğuma süresi kısaltılamaz, yalnızca artırılabilir.',
      );
      return;
    }
    widget.onMessage('Soğuma süresi ${_formatCooldownLabel(minutes)} yapıldı.');
  }

  Future<void> _handleToggleBlockSettings(bool value) async {
    final c = widget.controller;
    HapticFeedback.selectionClick();
    final ok = await c.setStrictBlockSettings(value);
    if (!mounted) return;
    if (!ok) {
      widget.onMessage('Koruma aktifken ayar kilidi kapatılamaz.');
    }
  }

  Future<void> _handlePresetTap(String name, String pkg) async {
    final c = widget.controller;
    final blocked = c.strictMode.blockedPackages.contains(pkg);
    HapticFeedback.selectionClick();
    if (blocked) {
      final removed = await c.removeBlockedPackage(pkg);
      if (!mounted) return;
      if (!removed) {
        widget.onMessage('Koruma aktifken engelli uygulama çıkarılamaz.');
      } else {
        widget.onMessage('$name listeden çıkarıldı.');
      }
      return;
    }
    final added = await c.addBlockedPackage(pkg);
    if (!mounted) return;
    if (added) {
      _knownAppNames[pkg] = name;
      widget.onMessage('$name engelli listeye eklendi.');
    }
  }

  Future<void> _handleRemovePackage(String pkg) async {
    final removed = await widget.controller.removeBlockedPackage(pkg);
    if (!mounted) return;
    if (!removed) {
      widget.onMessage('Koruma aktifken engelli uygulama çıkarılamaz.');
      return;
    }
    widget.onMessage('${_displayNameFor(pkg)} listeden çıkarıldı.');
  }

  Future<void> _handleAddSchedulePreset(StrictSchedulePreset preset) async {
    HapticFeedback.selectionClick();
    final ok = await widget.controller.addStrictSchedule(
      name: preset.name,
      startHour: preset.startHour,
      startMinute: preset.startMinute,
      endHour: preset.endHour,
      endMinute: preset.endMinute,
      days: preset.days,
    );
    if (!mounted) return;
    if (ok) {
      widget.onMessage('"${preset.name}" planlı kilidi eklendi.');
    }
  }

  Future<void> _openAddScheduleSheet() async {
    String name = 'Ders / Odak Bloğu';
    TimeOfDay start = const TimeOfDay(hour: 19, minute: 0);
    TimeOfDay end = const TimeOfDay(hour: 21, minute: 30);
    final selectedDays = <int>{1, 2, 3, 4, 5};
    final nameController = TextEditingController(text: name);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: GtdColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: GtdColors.borderStrong),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            Future<void> pickTime(bool isStart) async {
              final picked = await showTimePicker(
                context: ctx,
                initialTime: isStart ? start : end,
                builder: (context, child) {
                  return MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      alwaysUse24HourFormat: true,
                    ),
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: const ColorScheme.dark(
                          primary: GtdColors.accent,
                          onPrimary: GtdColors.bg,
                          surface: GtdColors.surfaceElevated,
                          onSurface: GtdColors.textPrimary,
                        ),
                      ),
                      child: child!,
                    ),
                  );
                },
              );
              if (picked == null) return;
              setSheet(() {
                if (isStart) {
                  start = picked;
                } else {
                  end = picked;
                }
              });
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 22,
                right: 22,
                top: 18,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: GtdColors.borderStrong,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'PLANLI KATI MOD PROGRAMI',
                      style: GtdText.label(color: GtdColors.accent),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Belirlediğin saat aralığında engelli uygulamalar ve ayar koruması otomatik devreye girer. Gece yarısını aşan (ör. 23:00–06:00) aralıklar desteklenir.',
                      style: TextStyle(
                        fontSize: 12,
                        color: GtdColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: kStrictSchedulePresets.map((p) {
                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setSheet(() {
                              name = p.name;
                              nameController.text = p.name;
                              start = TimeOfDay(
                                hour: p.startHour,
                                minute: p.startMinute,
                              );
                              end = TimeOfDay(
                                hour: p.endHour,
                                minute: p.endMinute,
                              );
                              selectedDays
                                ..clear()
                                ..addAll(p.days);
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: GtdColors.surface,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: GtdColors.borderSubtle),
                            ),
                            child: Text(
                              p.name,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: GtdColors.textSecondary,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: nameController,
                      maxLength: 28,
                      onChanged: (v) => name = v,
                      style: const TextStyle(color: GtdColors.textPrimary),
                      decoration: gtdInputDecoration('Program adı'),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => pickTime(true),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: GtdColors.bg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: GtdColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'BAŞLANGIÇ',
                                    style: GtdText.label(
                                      size: 9.5,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _formatTimeOfDay(start),
                                    style: GtdText.mono(
                                      size: 18,
                                      weight: FontWeight.w700,
                                      color: GtdColors.accent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InkWell(
                            onTap: () => pickTime(false),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: GtdColors.bg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: GtdColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'BİTİŞ',
                                    style: GtdText.label(
                                      size: 9.5,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _formatTimeOfDay(end),
                                    style: GtdText.mono(
                                      size: 18,
                                      weight: FontWeight.w700,
                                      color: GtdColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'GÜNLER',
                          style: GtdText.label(size: 10, letterSpacing: 1.3),
                        ),
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => setSheet(() {
                                selectedDays
                                  ..clear()
                                  ..addAll(const [1, 2, 3, 4, 5, 6, 7]);
                              }),
                              child: const Text(
                                'Her gün',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: GtdColors.accent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            GestureDetector(
                              onTap: () => setSheet(() {
                                selectedDays
                                  ..clear()
                                  ..addAll(const [1, 2, 3, 4, 5]);
                              }),
                              child: const Text(
                                'Hafta içi',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: GtdColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: _kWeekdayOptions.map((opt) {
                        final active = selectedDays.contains(opt.day);
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setSheet(() {
                                  if (active && selectedDays.length > 1) {
                                    selectedDays.remove(opt.day);
                                  } else {
                                    selectedDays.add(opt.day);
                                  }
                                });
                              },
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 9),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: active
                                      ? GtdColors.accent
                                      : GtdColors.bg,
                                  borderRadius: BorderRadius.circular(9),
                                  border: Border.all(
                                    color: active
                                        ? GtdColors.accent
                                        : GtdColors.borderSubtle,
                                  ),
                                ),
                                child: Text(
                                  opt.label,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: active
                                        ? GtdColors.bg
                                        : GtdColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          final cleanName = nameController.text.trim();
                          if (cleanName.isEmpty) {
                            widget.onMessage('Program adı boş olamaz.');
                            return;
                          }
                          if (start.hour == end.hour &&
                              start.minute == end.minute) {
                            widget.onMessage(
                              'Başlangıç ve bitiş saati aynı olamaz.',
                            );
                            return;
                          }
                          final ok = await widget.controller.addStrictSchedule(
                            name: cleanName,
                            startHour: start.hour,
                            startMinute: start.minute,
                            endHour: end.hour,
                            endMinute: end.minute,
                            days: selectedDays.toList()..sort(),
                          );
                          if (!ctx.mounted) return;
                          Navigator.of(ctx).pop();
                          if (ok) {
                            widget.onMessage('"$cleanName" programı eklendi.');
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: GtdColors.textPrimary,
                          foregroundColor: GtdColors.bg,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          'PROGRAMI KAYDET',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    nameController.dispose();
  }

  Future<void> _openInstalledAppsPicker() async {
    if (_loadingApps) return;
    final c = widget.controller;
    if (!c.isAndroidNativeSupported) {
      widget.onMessage('Yüklü uygulamalar yalnızca Android cihazda listelenir.');
      return;
    }
    setState(() => _loadingApps = true);
    final apps = await c.getInstalledApps();
    if (!mounted) return;
    setState(() => _loadingApps = false);

    if (apps.isEmpty) {
      widget.onMessage('Uygulama listesi alınamadı.');
      return;
    }

    for (final app in apps) {
      _knownAppNames[app.packageName] = app.name;
    }

    String query = '';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: GtdColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: GtdColors.borderStrong),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return DraggableScrollableSheet(
              initialChildSize: 0.78,
              minChildSize: 0.5,
              maxChildSize: 0.94,
              expand: false,
              builder: (ctx, scrollController) {
                final blockedSet = c.strictMode.blockedPackages.toSet();
                final locked = c.isStrictModeLocked;
                final q = query.trim().toLowerCase();
                final filtered = q.isEmpty
                    ? apps
                    : apps
                        .where(
                          (a) =>
                              a.name.toLowerCase().contains(q) ||
                              a.packageName.toLowerCase().contains(q),
                        )
                        .toList();

                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: GtdColors.borderStrong,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'UYGULAMA SEÇ (${blockedSet.length} SEÇİLİ)',
                              style: GtdText.label(color: GtdColors.accent),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 20,
                              color: GtdColors.textSecondary,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        onChanged: (v) => setSheet(() => query = v),
                        style: const TextStyle(
                          fontSize: 13,
                          color: GtdColors.textPrimary,
                        ),
                        decoration: gtdInputDecoration('Uygulama ara...'),
                      ),
                      if (locked) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'Koruma aktif: yeni uygulama ekleyebilirsin ama mevcutları çıkaramazsın.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: GtdColors.accent,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Expanded(
                        child: ListView.builder(
                          controller: scrollController,
                          itemCount: filtered.length,
                          itemBuilder: (ctx, i) {
                            final app = filtered[i];
                            final isBlocked =
                                blockedSet.contains(app.packageName);
                            return InkWell(
                              onTap: () async {
                                HapticFeedback.selectionClick();
                                if (isBlocked) {
                                  final ok = await c
                                      .removeBlockedPackage(app.packageName);
                                  if (!ok) {
                                    widget.onMessage(
                                      'Koruma aktifken engelli uygulama çıkarılamaz.',
                                    );
                                  }
                                } else {
                                  await c.addBlockedPackage(app.packageName);
                                }
                                if (ctx.mounted) setSheet(() {});
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  color: isBlocked
                                      ? GtdColors.accentSoft
                                      : GtdColors.bg,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isBlocked
                                        ? GtdColors.accent
                                            .withValues(alpha: 0.55)
                                        : GtdColors.borderSubtle,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      isBlocked
                                          ? (locked
                                              ? Icons.lock_rounded
                                              : Icons.check_circle_rounded)
                                          : Icons.radio_button_unchecked_rounded,
                                      size: 18,
                                      color: isBlocked
                                          ? GtdColors.accent
                                          : GtdColors.textMuted,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            app.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                              color: GtdColors.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            app.packageName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              color: GtdColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _handleEnableStrictMode() async {
    if (_busy) return;
    final c = widget.controller;
    final s = c.strictMode;
    if (!s.hasAnyPermission) {
      widget.onMessage(
        'Önce en az bir izni (Cihaz Yöneticisi veya Erişilebilirlik) açmalısın.',
      );
      return;
    }
    final durationLabel = _formatCooldownLabel(s.cooldownMinutes);
    final confirm = await _showConfirmDialog(
      title: 'KATI MODU KİLİTLE',
      body:
          'Soğuma süresi: $durationLabel.\n\n'
          'Katı Mod açıldığında:\n'
          '• Kapatmak için $durationLabel beklemen gerekecek.\n'
          '• Yerel VPN engelleyici ve engelli site/uygulamalar kaldırılamayacak.\n'
          '• Süreyi yalnızca artırabilir, yeni engel ekleyebilirsin.\n\n'
          'İlk denemede "2 dk (Test)" ile test etmen önerilir.',
      confirmLabel: 'Kilitle',
      accentConfirm: true,
    );
    if (confirm != true || !mounted) return;

    setState(() => _busy = true);
    HapticFeedback.heavyImpact();
    final ok = await c.enableStrictMode();
    if (!mounted) return;
    setState(() => _busy = false);
    widget.onMessage(
      ok
          ? 'Katı Mod kilitlendi ($durationLabel soğuma süresi).'
          : 'Katı Mod başlatılamadı; izinleri kontrol et.',
    );
  }

  Future<void> _handleRequestUnlock() async {
    if (_busy) return;
    final c = widget.controller;
    final durationLabel = _formatCooldownLabel(c.strictMode.cooldownMinutes);
    final confirm = await _showConfirmDialog(
      title: 'KİLİT AÇMA İSTEĞİ',
      body:
          'Bu kararı dürtü anında mı veriyorsun?\n\n'
          'Onaylarsan $durationLabel sürelik geri sayım başlayacak. Süre bitmeden koruma kalkmaz ve istediğin an iptal edebilirsin.',
      confirmLabel: 'Geri Sayımı Başlat',
      dangerConfirm: true,
    );
    if (confirm != true || !mounted) return;

    setState(() => _busy = true);
    final ok = await c.requestStrictUnlock();
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      widget.onMessage('Geri sayım başladı ($durationLabel).');
    }
  }

  Future<void> _handleCancelUnlock() async {
    if (_busy) return;
    setState(() => _busy = true);
    HapticFeedback.mediumImpact();
    final ok = await widget.controller.cancelStrictUnlock();
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      widget.onMessage('Kilit açma iptal edildi. Koruma devam ediyor.');
    }
  }

  Future<bool?> _showConfirmDialog({
    required String title,
    required String body,
    required String confirmLabel,
    bool accentConfirm = false,
    bool dangerConfirm = false,
  }) {
    final bg = dangerConfirm
        ? GtdColors.danger
        : (accentConfirm ? GtdColors.accent : GtdColors.textPrimary);
    final fg = dangerConfirm ? Colors.white : GtdColors.bg;

    return showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: GtdColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: GtdColors.borderStrong),
          ),
          title: Text(
            title,
            style: GtdText.label(
              color: dangerConfirm ? GtdColors.danger : GtdColors.accent,
            ),
          ),
          content: Text(
            body,
            style: const TextStyle(
              fontSize: 13,
              color: GtdColors.textSecondary,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              style: TextButton.styleFrom(
                foregroundColor: GtdColors.textSecondary,
              ),
              child: const Text('Vazgeç'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: bg,
                foregroundColor: fg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              child: Text(
                confirmLabel,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _permissionRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool active,
    required String statusText,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          color: GtdColors.bg,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: active
                ? GtdColors.accent.withValues(alpha: 0.45)
                : GtdColors.borderSubtle,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: active ? GtdColors.accent : GtdColors.textMuted,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: GtdColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: GtdColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: active
                    ? GtdColors.accentSoft
                    : GtdColors.surfaceHighlight,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(
                statusText,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: active ? GtdColors.accent : GtdColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSchedulesSection() {
    final c = widget.controller;
    final schedules = c.strictSchedules;
    final activeSchedule = c.activeStrictSchedule;
    final now = DateTime.now();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'PLANLI KATI MOD (${schedules.length})',
              style: GtdText.label(size: 10, letterSpacing: 1.3),
            ),
            InkWell(
              onTap: _openAddScheduleSheet,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: GtdColors.accentSoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: GtdColors.accent.withValues(alpha: 0.45),
                  ),
                ),
                child: const Text(
                  '+ Program Ekle',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: GtdColors.accent,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Ders veya uyku saatlerinde seçili uygulamaları ve VPN kilidini otomatik devreye alır. Aktif saat aralığında program kapatılamaz.',
          style: TextStyle(
            fontSize: 11,
            color: GtdColors.textMuted,
            height: 1.4,
          ),
        ),
        if (activeSchedule != null || c.strictMode.scheduledActive) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: GtdColors.accentSoft,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: GtdColors.accent.withValues(alpha: 0.55),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.schedule_rounded,
                  size: 16,
                  color: GtdColors.accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    activeSchedule != null
                        ? 'Aktif: ${activeSchedule.name} (${activeSchedule.endLabel}\'e kadar kilitli)'
                        : 'Aktif: ${c.strictMode.activeScheduleName} (${c.strictMode.activeScheduleEndLabel}\'e kadar kilitli)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: GtdColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),
        if (schedules.isEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: kStrictSchedulePresets.map((preset) {
              final startH = preset.startHour.toString().padLeft(2, '0');
              final startM = preset.startMinute.toString().padLeft(2, '0');
              final endH = preset.endHour.toString().padLeft(2, '0');
              final endM = preset.endMinute.toString().padLeft(2, '0');
              return GestureDetector(
                onTap: () => _handleAddSchedulePreset(preset),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: GtdColors.bg,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: GtdColors.borderSubtle),
                  ),
                  child: Text(
                    '+ ${preset.name} ($startH:$startM–$endH:$endM)',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: GtdColors.textSecondary,
                    ),
                  ),
                ),
              );
            }).toList(),
          )
        else
          Column(
            children: schedules.map((item) {
              final isRunningNow = item.isActiveAt(now);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: GtdColors.bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isRunningNow
                        ? GtdColors.accent.withValues(alpha: 0.7)
                        : GtdColors.borderSubtle,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  item.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: GtdColors.textPrimary,
                                  ),
                                ),
                              ),
                              if (isRunningNow) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: GtdColors.accentSoft,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    'AKTİF',
                                    style: GtdText.label(
                                      size: 8.5,
                                      color: GtdColors.accent,
                                      letterSpacing: 1.0,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${item.timeRangeLabel} · ${item.daysLabel}',
                            style: GtdText.mono(
                              size: 11,
                              color: isRunningNow
                                  ? GtdColors.accent
                                  : GtdColors.textMuted,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: item.enabled,
                      onChanged: (val) async {
                        HapticFeedback.selectionClick();
                        final ok =
                            await c.toggleStrictSchedule(item.id, val);
                        if (!mounted) return;
                        if (!ok) {
                          widget.onMessage(
                            'Aktif saat aralığındaki planlı kilit bitmeden kapatılamaz.',
                          );
                        }
                      },
                      thumbColor: WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.selected)) {
                          return GtdColors.bg;
                        }
                        return GtdColors.textSecondary;
                      }),
                      trackColor: WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.selected)) {
                          return GtdColors.accent;
                        }
                        return GtdColors.surfaceHighlight;
                      }),
                      trackOutlineColor:
                          WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.selected)) {
                          return GtdColors.accent;
                        }
                        return GtdColors.borderStrong;
                      }),
                    ),
                    IconButton(
                      onPressed: () async {
                        final ok = await c.deleteStrictSchedule(item.id);
                        if (!mounted) return;
                        if (!ok) {
                          widget.onMessage(
                            'Aktif saat aralığındaki planlı kilit silinemez.',
                          );
                        } else {
                          widget.onMessage('"${item.name}" silindi.');
                        }
                      },
                      icon: Icon(
                        isRunningNow
                            ? Icons.lock_outline_rounded
                            : Icons.close_rounded,
                        size: 16,
                        color: GtdColors.textMuted,
                      ),
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 30,
                        minHeight: 30,
                      ),
                      padding: EdgeInsets.zero,
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final s = c.strictMode;
    final batteryOk = c.batteryOptimizationIgnored;
    final anyLock = c.isStrictModeLocked;

    final badgeText = s.isUnlockCountdownActive
        ? 'AÇILIYOR'
        : (s.enabled
            ? 'KİLİTLİ'
            : (c.isScheduledStrictActive ? 'PLANLI KİLİT' : 'KAPALI'));
    final badgeColor = s.isUnlockCountdownActive
        ? GtdColors.danger
        : (anyLock ? GtdColors.accent : GtdColors.textMuted);
    final badgeBg = s.isUnlockCountdownActive
        ? GtdColors.dangerSoft
        : (anyLock ? GtdColors.accentSoft : GtdColors.surfaceHighlight);

    return GtdCard(
      highlight: anyLock,
      borderColor: anyLock ? badgeColor.withValues(alpha: 0.55) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GtdSectionHeader(
            title: 'KATI MOD',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                badgeText,
                style: GtdText.label(
                  size: 9.5,
                  color: badgeColor,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            s.blockedEvents > 0
                ? 'Dürtü anında kaçış uygulamalarını ve erken kaldırmayı soğuma süresiyle veya planlı saatlerle kilitler · ${s.blockedEvents} engelleme.'
                : 'Dürtü anında kaçış uygulamalarını ve erken kaldırmayı soğuma süresiyle veya planlı saatlerle kilitler.',
            style: const TextStyle(
              fontSize: 11.5,
              color: GtdColors.textMuted,
              height: 1.4,
            ),
          ),
          if (!c.isAndroidNativeSupported) ...[
            const SizedBox(height: 12),
            const Text(
              'Katı Mod (Cihaz Yöneticisi ve Erişilebilirlik koruması) yalnızca Android cihazlarda çalışır.',
              style: TextStyle(fontSize: 12.5, color: GtdColors.textSecondary),
            ),
          ] else ...[
            const SizedBox(height: 14),
            _permissionRow(
              icon: Icons.admin_panel_settings_outlined,
              title: 'Kaldırma Koruması',
              subtitle: 'Cihaz Yöneticisi · tek dokunuşla silmeyi engeller',
              active: s.deviceAdminActive,
              statusText: s.deviceAdminActive
                  ? (anyLock ? 'Kilitli' : 'Aktif')
                  : 'Aç',
              onTap: _handleDeviceAdminTap,
            ),
            const SizedBox(height: 8),
            _permissionRow(
              icon: Icons.accessibility_new_rounded,
              title: 'Uygulama ve Ayar Koruması',
              subtitle: 'Erişilebilirlik · seçili uygulamaları ve ayarları korur',
              active: s.accessibilityActive,
              statusText: s.accessibilityActive
                  ? (anyLock ? 'Kilitli' : 'Aktif')
                  : 'Aç',
              onTap: _handleAccessibilityTap,
            ),
            const SizedBox(height: 8),
            _permissionRow(
              icon: Icons.battery_saver_rounded,
              title: 'Arka Plan / Pil Kısıtlaması',
              subtitle: batteryOk
                  ? 'Servisler pil tasarrufuyla kapanmaz'
                  : 'HyperOS/Android arka planı kapatmasın diye muafiyet ver',
              active: batteryOk,
              statusText: batteryOk ? 'Muaf' : 'Kısıtlı',
              onTap: _handleBatteryTap,
            ),
            const SizedBox(height: 12),

            // Settings tamper protection switch
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
              decoration: BoxDecoration(
                color: GtdColors.bg,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: GtdColors.borderSubtle),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ayarlar ve Saat Koruması',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: GtdColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Kaldırma, durmaya zorlama ve aktif kilitlerde saat değişimini engeller.',
                          style: TextStyle(
                            fontSize: 11,
                            color: GtdColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: s.blockSettings,
                    onChanged: _handleToggleBlockSettings,
                    thumbColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return GtdColors.bg;
                      }
                      return GtdColors.textSecondary;
                    }),
                    trackColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return GtdColors.accent;
                      }
                      return GtdColors.surfaceHighlight;
                    }),
                    trackOutlineColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return GtdColors.accent;
                      }
                      return GtdColors.borderStrong;
                    }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Scheduled Strict Mode section
            _buildSchedulesSection(),
            const SizedBox(height: 16),

            // Cooldown selection
            Text(
              'MANUEL KİLİT SOĞUMA SÜRESİ',
              style: GtdText.label(size: 10, letterSpacing: 1.4),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: _kCooldownOptions.map((opt) {
                final selected = s.cooldownMinutes == opt.minutes;
                final blockedDecrease =
                    s.enabled && opt.minutes < s.cooldownMinutes;
                return GestureDetector(
                  onTap: () => _handleSelectCooldown(opt.minutes),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? GtdColors.accent
                          : (blockedDecrease
                              ? GtdColors.surface
                              : GtdColors.bg),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: selected
                            ? GtdColors.accent
                            : GtdColors.borderSubtle,
                      ),
                    ),
                    child: Text(
                      opt.label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? GtdColors.bg
                            : (blockedDecrease
                                ? GtdColors.textMuted.withValues(alpha: 0.5)
                                : GtdColors.textSecondary),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Escape apps section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'ENGELLİ UYGULAMALAR (${s.blockedPackages.length})',
                  style: GtdText.label(size: 10, letterSpacing: 1.3),
                ),
                InkWell(
                  onTap: _loadingApps ? null : _openInstalledAppsPicker,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: GtdColors.accentSoft,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: GtdColors.accent.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      _loadingApps ? 'Yükleniyor...' : '+ Uygulama Seç',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: GtdColors.accent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Hızlı ekle (tarayıcı / VPN):',
              style: TextStyle(fontSize: 11, color: GtdColors.textMuted),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _kEscapeAppPresets.map((preset) {
                final added = s.blockedPackages.contains(preset.pkg);
                return GestureDetector(
                  onTap: () => _handlePresetTap(preset.name, preset.pkg),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: added ? GtdColors.accentSoft : GtdColors.bg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: added
                            ? GtdColors.accent.withValues(alpha: 0.6)
                            : GtdColors.borderSubtle,
                      ),
                    ),
                    child: Text(
                      added ? '✓ ${preset.name}' : '+ ${preset.name}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color:
                            added ? GtdColors.accent : GtdColors.textSecondary,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            if (s.blockedPackages.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: s.blockedPackages
                    .where((pkg) => !_kEscapeAppPresets.any((p) => p.pkg == pkg))
                    .map((pkg) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: GtdColors.bg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: GtdColors.accent.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _displayNameFor(pkg),
                          style: const TextStyle(
                            fontSize: 11,
                            color: GtdColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 5),
                        GestureDetector(
                          onTap: () => _handleRemovePackage(pkg),
                          child: Icon(
                            anyLock
                                ? Icons.lock_outline_rounded
                                : Icons.close_rounded,
                            size: 13,
                            color: GtdColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 18),

            // Lock / Unlock controls
            if (!s.enabled)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _busy ? null : _handleEnableStrictMode,
                  icon: const Icon(Icons.lock_rounded, size: 17),
                  label: Text(
                    'KATI MODU KİLİTLE (${_formatCooldownLabel(s.cooldownMinutes)})',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: s.hasAnyPermission
                        ? GtdColors.accent
                        : GtdColors.surfaceHighlight,
                    foregroundColor: s.hasAnyPermission
                        ? GtdColors.bg
                        : GtdColors.textMuted,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                    elevation: 0,
                  ),
                ),
              )
            else if (!s.isUnlockCountdownActive)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: GtdColors.accentSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: GtdColors.accent.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Text(
                      'Koruma kilitli. Yerel VPN kapatılamaz, engelli site veya uygulamalar silinemez.',
                      style: TextStyle(
                        fontSize: 12,
                        color: GtdColors.textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: _busy ? null : _handleRequestUnlock,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: GtdColors.textSecondary,
                      side: const BorderSide(color: GtdColors.borderStrong),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Kilit Açma İsteği Başlat (${_formatCooldownLabel(s.cooldownMinutes)})',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: GtdColors.dangerSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: GtdColors.danger.withValues(alpha: 0.55),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      'SOĞUMA SÜRESİ DEVAM EDİYOR',
                      style: GtdText.label(
                        size: 10,
                        color: GtdColors.danger,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatCountdownHms(s.remainingUnlockSeconds),
                      style: GtdText.display(
                        size: 30,
                        letterSpacing: 0.8,
                        color: GtdColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Dürtü geçtiyse iptal edip korumada kalabilirsin.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: GtdColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _busy ? null : _handleCancelUnlock,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: GtdColors.textPrimary,
                          foregroundColor: GtdColors.bg,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          'KİLİT AÇMAYI İPTAL ET',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
