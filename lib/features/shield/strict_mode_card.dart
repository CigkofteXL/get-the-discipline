import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/models/gtd_models.dart';
import '../../core/state/gtd_controller.dart';
import '../../core/theme/app_theme.dart';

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

List<({String label, int minutes})> _cooldownOptions() => [
      (label: AppL10n.t('2 dk (Test)', '2m (Test)'), minutes: 2),
      (label: AppL10n.t('1 sa', '1h'), minutes: 60),
      (label: AppL10n.t('6 sa', '6h'), minutes: 360),
      (label: AppL10n.t('12 sa', '12h'), minutes: 720),
      (label: AppL10n.t('24 sa', '24h'), minutes: 1440),
    ];

String _formatCooldownLabel(int minutes) {
  final en = AppL10n.isEnglish;
  if (minutes < 60) return en ? '${minutes}m' : '$minutes dk';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (en) return m > 0 ? '${h}h ${m}m' : '$h ${h == 1 ? 'hour' : 'hours'}';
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
      if (s.enabled) {
        widget.onMessage(
          AppL10n.t(
            'Katı Mod kilitliyken kaldırma koruması kapatılamaz. Kilit bitince tekrar dene.',
            'Uninstall protection cannot be turned off while Strict Mode is locked.',
          ),
        );
        return;
      }
      final confirm = await _showConfirmDialog(
        title: AppL10n.t(
          'KALDIRMA KORUMASINI KAPAT',
          'DISABLE UNINSTALL PROTECTION',
        ),
        body: AppL10n.t(
          'Cihaz Yöneticisi yetkisi kaldırılacak. Sonrasında uygulamayı normal şekilde silebilirsin.',
          'Device Admin permission will be removed. You will then be able to uninstall the app normally.',
        ),
        confirmLabel: AppL10n.t('Kapat', 'Disable'),
      );
      if (confirm != true || !mounted) return;
      setState(() => _busy = true);
      final removed = await c.removeDeviceAdmin();
      if (!mounted) return;
      setState(() => _busy = false);
      widget.onMessage(
        removed
            ? AppL10n.t('Cihaz Yöneticisi kaldırıldı.', 'Device Admin removed.')
            : AppL10n.t(
                'Cihaz Yöneticisi kaldırılamadı; telefon ayarlarından kapatabilirsin.',
                'Could not remove Device Admin; you can disable it in phone settings.',
              ),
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
            AppL10n.t(
              'KALDIRMA KORUMASI (CİHAZ YÖNETİCİSİ)',
              'UNINSTALL PROTECTION (DEVICE ADMIN)',
            ),
            style: GtdText.label(color: GtdColors.accent),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppL10n.t(
                    'Katı Mod açıkken uygulamanın tek dokunuşla silinmesini engeller. Cihazı sıfırlama veya verilerine erişme yetkisi yoktur.',
                    'Prevents one-tap uninstall while Strict Mode is active. It has no permission to wipe your device or access your data.',
                  ),
                  style: const TextStyle(
                    fontSize: 13,
                    color: GtdColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  AppL10n.t(
                    'Nasıl açılır? (Android 13–15+ / HyperOS):',
                    'How to enable (Android 13–15+ / HyperOS):',
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: GtdColors.accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppL10n.t(
                    '1) Önce "İzni Aç" butonuna bas. Sistem onay ekranı açılırsa kabul et (Xiaomi cihazlarda 10 sn geri sayım çıkabilir).\n'
                        '2) "İzin verilmedi" derse "Uygulama Bilgileri"ne gir, sağ üst üç noktadan (⋮) veya sayfanın en altından "Kısıtlı ayarlara izin ver" seçeneğini aç.\n'
                        '3) Geri dönüp tekrar "İzni Aç"a bas veya "Cihaz Yönetimi" kısayolundan Get The Discipline’i elle aktif et.',
                    '1) Tap "Grant Permission" first and confirm on the system dialog (Xiaomi may show a 10s countdown).\n'
                        '2) If denied, open "App Info", tap the top-right menu (⋮) or scroll to the bottom and enable "Allow restricted settings".\n'
                        '3) Return and tap "Grant Permission" again, or enable Get The Discipline manually via "Device Admin".',
                  ),
                  style: const TextStyle(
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
              child: Text(AppL10n.t('Uygulama Bilgileri', 'App Info')),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('admin_settings'),
              style: TextButton.styleFrom(
                foregroundColor: GtdColors.accent,
              ),
              child: Text(AppL10n.t('Cihaz Yönetimi', 'Device Admin')),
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
              child: Text(
                AppL10n.t('İzni Aç', 'Grant Permission'),
                style: const TextStyle(fontWeight: FontWeight.w700),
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
          ? AppL10n.t(
              'Kaldırma koruması (Cihaz Yöneticisi) aktif.',
              'Uninstall protection (Device Admin) enabled.',
            )
          : AppL10n.t(
              'İzin verilmedi. Önce Uygulama Bilgileri → Kısıtlı ayarlara izin ver adımını dene.',
              'Permission denied. Try App Info → Allow restricted settings first.',
            ),
    );
  }

  Future<void> _handleBatteryTap() async {
    final c = widget.controller;
    if (c.batteryOptimizationIgnored) {
      widget.onMessage(
        AppL10n.t(
          'Pil kısıtlaması zaten kapalı. Arka plan servisleri korunuyor.',
          'Battery restriction is already disabled. Background services are protected.',
        ),
      );
      return;
    }
    final proceed = await _showConfirmDialog(
      title: AppL10n.t(
        'PİL KISITLAMASINI KALDIR',
        'REMOVE BATTERY RESTRICTION',
      ),
      body: AppL10n.t(
        'Xiaomi / HyperOS ve bazı Android cihazlar ekran kapandıktan sonra Erişilebilirlik ve yerel VPN servisini pil tasarrufuyla kapatabilir.\n\n'
            'Açılan pencerede pil kısıtlamasını "Kısıtlama yok" / "İzin ver" olarak seçmen önerilir.',
        'Some Android devices (including Xiaomi / HyperOS) kill Accessibility and local VPN services in the background to save battery.\n\n'
            'Choose "No restrictions" / "Allow" in the dialog that opens.',
      ),
      confirmLabel: AppL10n.t('Ayarları Aç', 'Open Settings'),
      accentConfirm: true,
    );
    if (proceed != true || !mounted) return;
    final opened = await c.requestIgnoreBatteryOptimizations();
    if (!mounted) return;
    if (!opened) {
      widget.onMessage(
        AppL10n.t(
          'Pil ayarları açılamadı. Uygulama Bilgileri → Pil tasarrufu bölümünden "Kısıtlama yok" seçebilirsin.',
          'Could not open battery settings. Set "No restrictions" in App Info → Battery.',
        ),
      );
    }
  }

  Future<void> _handleAccessibilityTap() async {
    final c = widget.controller;
    final s = c.strictMode;

    if (s.accessibilityActive && s.enabled) {
      widget.onMessage(
        AppL10n.t(
          'Katı Mod kilitliyken erişilebilirlik servisi kapatılamaz.',
          'Accessibility service cannot be disabled while Strict Mode is locked.',
        ),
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
            AppL10n.t('ERİŞİLEBİLİRLİK İZNİ', 'ACCESSIBILITY PERMISSION'),
            style: GtdText.label(color: GtdColors.accent),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppL10n.t(
                    'Yalnızca Katı Mod veya Planlı Kilit aktifken iki şey yapar:\n'
                        '• Seçtiğin uygulamaların (tarayıcı, sosyal medya, VPN vb.) açılmasını engeller.\n'
                        '• Kilit bitmeden Get The Discipline’in kaldırılmasını, durmaya zorlanmasını, verilerinin silinmesini veya saatin değiştirilmesini engeller.\n\n'
                        'Hiçbir şifre, mesaj veya kişisel veri toplanmaz.',
                    'Active only during Strict Mode or Scheduled Lock:\n'
                        '• Blocks opening your selected apps (browsers, social media, VPNs, etc.).\n'
                        '• Prevents uninstalling, force-stopping, clearing data, or changing the system clock before the lock ends.\n\n'
                        'No passwords, messages, or personal data are ever collected.',
                  ),
                  style: const TextStyle(
                    fontSize: 13,
                    color: GtdColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  AppL10n.t(
                    'Android 13+ (APK kurulumu) ipucu:',
                    'Android 13+ (APK install) tip:',
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: GtdColors.accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppL10n.t(
                    'Eğer "Kısıtlı ayar" uyarısı çıkarsa önce aşağıdaki butonla Uygulama Bilgileri ekranını aç, sağ üstteki üç noktaya (⋮) veya en alttaki "Kısıtlı ayarlara izin ver" satırına dokun; ardından Erişilebilirlik listesinde "Get The Discipline Katı Mod"u aç.',
                    'If Android shows "Restricted setting", tap "App Info" below, open the top-right menu (⋮) or scroll down to enable "Allow restricted settings", then enable "Get The Discipline Strict Mode" in Accessibility.',
                  ),
                  style: const TextStyle(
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
              child: Text(AppL10n.t('Uygulama Bilgileri', 'App Info')),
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
              child: Text(
                AppL10n.t('Erişilebilirlik Ayarları', 'Accessibility Settings'),
                style: const TextStyle(fontWeight: FontWeight.w700),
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
        AppL10n.t(
          'Katı Mod kilitliyken soğuma süresi kısaltılamaz, yalnızca artırılabilir.',
          'Cooldown cannot be shortened while Strict Mode is locked; it can only be increased.',
        ),
      );
      return;
    }
    widget.onMessage(
      AppL10n.t(
        'Soğuma süresi ${_formatCooldownLabel(minutes)} yapıldı.',
        'Cooldown set to ${_formatCooldownLabel(minutes)}.',
      ),
    );
  }

  Future<void> _handleToggleBlockSettings(bool value) async {
    final c = widget.controller;
    HapticFeedback.selectionClick();
    final ok = await c.setStrictBlockSettings(value);
    if (!mounted) return;
    if (!ok) {
      widget.onMessage(
        AppL10n.t(
          'Katı Mod kilitliyken ayar koruması kapatılamaz.',
          'Settings protection cannot be disabled while Strict Mode is locked.',
        ),
      );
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
        widget.onMessage(
          AppL10n.t(
            'Katı Mod kilitliyken engelli uygulama çıkarılamaz.',
            'Blocked apps cannot be removed while Strict Mode is locked.',
          ),
        );
      } else {
        widget.onMessage(
          AppL10n.t(
            '$name listeden çıkarıldı.',
            '$name removed from blocklist.',
          ),
        );
      }
      return;
    }
    final added = await c.addBlockedPackage(pkg);
    if (!mounted) return;
    if (added) {
      _knownAppNames[pkg] = name;
      widget.onMessage(
        AppL10n.t(
          '$name engelli listeye eklendi.',
          '$name added to blocklist.',
        ),
      );
    }
  }

  Future<void> _handleRemovePackage(String pkg) async {
    final removed = await widget.controller.removeBlockedPackage(pkg);
    if (!mounted) return;
    if (!removed) {
      widget.onMessage(
        AppL10n.t(
          'Katı Mod kilitliyken engelli uygulama çıkarılamaz.',
          'Blocked apps cannot be removed while Strict Mode is locked.',
        ),
      );
      return;
    }
    widget.onMessage(
      AppL10n.t(
        '${_displayNameFor(pkg)} listeden çıkarıldı.',
        '${_displayNameFor(pkg)} removed from blocklist.',
      ),
    );
  }

  Future<void> _handleAddSchedulePreset(StrictSchedulePreset preset) async {
    HapticFeedback.selectionClick();
    final added = await widget.controller.addPresetStrictSchedule(preset);
    if (!mounted) return;
    widget.onMessage(
      added
          ? AppL10n.t(
              '"${preset.localizedLabel}" (${preset.timeRangeLabel}) eklendi.',
              '"${preset.localizedLabel}" (${preset.timeRangeLabel}) added.',
            )
          : AppL10n.t(
              '"${preset.localizedLabel}" programı zaten ekli.',
              '"${preset.localizedLabel}" schedule already exists.',
            ),
    );
  }

  Future<void> _handleToggleSchedule(StrictSchedule schedule, bool val) async {
    HapticFeedback.selectionClick();
    final ok = await widget.controller.toggleStrictSchedule(schedule.id, val);
    if (!mounted) return;
    if (!ok) {
      widget.onMessage(
        AppL10n.t(
          'Aktif saat aralığındayken veya Katı Mod kilitliyken program kapatılamaz.',
          'Cannot turn off a schedule while it is active or Strict Mode is locked.',
        ),
      );
    }
  }

  Future<void> _handleDeleteSchedule(StrictSchedule schedule) async {
    HapticFeedback.selectionClick();
    final ok = await widget.controller.deleteStrictSchedule(schedule.id);
    if (!mounted) return;
    if (!ok) {
      widget.onMessage(
        AppL10n.t(
          'Aktif saat aralığındayken veya Katı Mod kilitliyken program silinemez.',
          'Cannot delete a schedule while it is active or Strict Mode is locked.',
        ),
      );
      return;
    }
    widget.onMessage(
      AppL10n.t(
        '"${schedule.localizedLabel}" programı silindi.',
        '"${schedule.localizedLabel}" schedule deleted.',
      ),
    );
  }

  Future<void> _openAddScheduleSheet() async {
    String label = '';
    TimeOfDay start = const TimeOfDay(hour: 19, minute: 0);
    TimeOfDay end = const TimeOfDay(hour: 21, minute: 30);
    final selectedDays = <int>{1, 2, 3, 4, 5, 6, 7};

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
                  return Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: const ColorScheme.dark(
                        primary: GtdColors.accent,
                        onPrimary: GtdColors.bg,
                        surface: GtdColors.surfaceElevated,
                        onSurface: GtdColors.textPrimary,
                      ),
                    ),
                    child: child!,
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

            final isOvernight =
                (start.hour * 60 + start.minute) > (end.hour * 60 + end.minute);

            return Padding(
              padding: EdgeInsets.only(
                left: 22,
                right: 22,
                top: 18,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 26,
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
                      AppL10n.t(
                        'YENİ PLANLI KATI MOD',
                        'NEW SCHEDULED STRICT LOCK',
                      ),
                      style: GtdText.label(color: GtdColors.accent),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppL10n.t(
                        'Belirlediğin saat aralığında engelli uygulamalar ve ayarlar otomatik kilitlenir.',
                        'Selected apps and settings lock automatically during this time window.',
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        color: GtdColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      maxLength: 28,
                      onChanged: (v) => label = v,
                      style: const TextStyle(color: GtdColors.textPrimary),
                      decoration: gtdInputDecoration(
                        AppL10n.t(
                          'Örn: Ders Bloğu, Gece Uykusu, İş Saatleri',
                          'e.g. Study Block, Night Sleep, Work Hours',
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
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
                                    AppL10n.t('BAŞLANGIÇ', 'START'),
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
                                    AppL10n.t('BİTİŞ', 'END'),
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
                    if (isOvernight) ...[
                      const SizedBox(height: 8),
                      Text(
                        AppL10n.t(
                          'Gece geçişi algılandı: kilit ertesi gün bitiş saatine kadar sürer.',
                          'Overnight window detected: lock continues until end time the next morning.',
                        ),
                        style: const TextStyle(
                          fontSize: 11,
                          color: GtdColors.accent,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Text(
                      AppL10n.t('GÜNLER', 'DAYS'),
                      style: GtdText.label(size: 10, letterSpacing: 1.3),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: List.generate(7, (idx) {
                        final iso = idx + 1;
                        final selected = selectedDays.contains(iso);
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setSheet(() {
                                  if (selected) {
                                    if (selectedDays.length > 1) {
                                      selectedDays.remove(iso);
                                    }
                                  } else {
                                    selectedDays.add(iso);
                                  }
                                });
                              },
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 9),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? GtdColors.accent
                                      : GtdColors.bg,
                                  borderRadius: BorderRadius.circular(9),
                                  border: Border.all(
                                    color: selected
                                        ? GtdColors.accent
                                        : GtdColors.borderSubtle,
                                  ),
                                ),
                                child: Text(
                                  AppL10n.weekdayShort3(iso),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? GtdColors.bg
                                        : GtdColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          final clean = label.trim().isEmpty
                              ? AppL10n.t('Planlı Kilit', 'Scheduled Lock')
                              : label.trim();
                          final ok = await widget.controller.addStrictSchedule(
                            label: clean,
                            startHour: start.hour,
                            startMinute: start.minute,
                            endHour: end.hour,
                            endMinute: end.minute,
                            days: selectedDays.toList()..sort(),
                          );
                          if (!ctx.mounted) return;
                          Navigator.of(ctx).pop();
                          if (ok) {
                            widget.onMessage(
                              AppL10n.t(
                                '"$clean" (${_formatTimeOfDay(start)} – ${_formatTimeOfDay(end)}) eklendi.',
                                '"$clean" (${_formatTimeOfDay(start)} – ${_formatTimeOfDay(end)}) added.',
                              ),
                            );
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
                        child: Text(
                          AppL10n.t('PROGRAMI KAYDET', 'SAVE SCHEDULE'),
                          style: const TextStyle(fontWeight: FontWeight.w800),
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
  }

  Future<void> _openInstalledAppsPicker() async {
    if (_loadingApps) return;
    final c = widget.controller;
    if (!c.isAndroidNativeSupported) {
      widget.onMessage(
        AppL10n.t(
          'Yüklü uygulamalar yalnızca Android cihazda listelenir.',
          'Installed apps can only be listed on Android devices.',
        ),
      );
      return;
    }
    setState(() => _loadingApps = true);
    final apps = await c.getInstalledApps();
    if (!mounted) return;
    setState(() => _loadingApps = false);

    if (apps.isEmpty) {
      widget.onMessage(
        AppL10n.t(
          'Uygulama listesi alınamadı.',
          'Could not load app list.',
        ),
      );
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
                final locked = c.strictMode.enabled;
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
                              AppL10n.t(
                                'UYGULAMA SEÇ (${blockedSet.length} SEÇİLİ)',
                                'SELECT APPS (${blockedSet.length} SELECTED)',
                              ),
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
                        decoration: gtdInputDecoration(
                          AppL10n.t('Uygulama ara...', 'Search apps...'),
                        ),
                      ),
                      if (locked) ...[
                        const SizedBox(height: 8),
                        Text(
                          AppL10n.t(
                            'Katı Mod kilitli: yeni uygulama ekleyebilirsin ama mevcutları çıkaramazsın.',
                            'Strict Mode locked: you can add apps, but cannot remove existing ones.',
                          ),
                          style: const TextStyle(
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
                                      AppL10n.t(
                                        'Kilitliyken engelli uygulama çıkarılamaz.',
                                        'Cannot remove blocked apps while locked.',
                                      ),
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
        AppL10n.t(
          'Önce en az bir izni (Cihaz Yöneticisi veya Erişilebilirlik) açmalısın.',
          'Enable at least one permission (Device Admin or Accessibility) first.',
        ),
      );
      return;
    }
    final durationLabel = _formatCooldownLabel(s.cooldownMinutes);
    final confirm = await _showConfirmDialog(
      title: AppL10n.t('KATI MODU KİLİTLE', 'LOCK STRICT MODE'),
      body: AppL10n.t(
        'Soğuma süresi: $durationLabel.\n\n'
            'Katı Mod açıldığında:\n'
            '• Kapatmak için $durationLabel beklemen gerekecek.\n'
            '• Yerel VPN engelleyici ve engelli site/uygulamalar kaldırılamayacak.\n'
            '• Süreyi yalnızca artırabilir, yeni engel ekleyebilirsin.\n\n'
            'İlk denemede "2 dk (Test)" ile test etmen önerilir.',
        'Cooldown: $durationLabel.\n\n'
            'While Strict Mode is locked:\n'
            '• You must wait $durationLabel to unlock.\n'
            '• Local VPN blocker and blocked sites/apps cannot be removed.\n'
            '• You can only extend cooldown or add new blocks.\n\n'
            'For your first try, test with "2m (Test)".',
      ),
      confirmLabel: AppL10n.t('Kilitle', 'Lock'),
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
          ? AppL10n.t(
              'Katı Mod kilitlendi ($durationLabel soğuma süresi).',
              'Strict Mode locked ($durationLabel cooldown).',
            )
          : AppL10n.t(
              'Katı Mod başlatılamadı; izinleri kontrol et.',
              'Could not start Strict Mode; check permissions.',
            ),
    );
  }

  Future<void> _handleRequestUnlock() async {
    if (_busy) return;
    final c = widget.controller;
    final durationLabel = _formatCooldownLabel(c.strictMode.cooldownMinutes);
    final confirm = await _showConfirmDialog(
      title: AppL10n.t('KİLİT AÇMA İSTEĞİ', 'REQUEST UNLOCK'),
      body: AppL10n.t(
        'Bu kararı dürtü anında mı veriyorsun?\n\n'
            'Onaylarsan $durationLabel sürelik geri sayım başlayacak. Süre bitmeden koruma kalkmaz ve istediğin an iptal edebilirsin.',
        'Are you making this decision during an urge?\n\n'
            'If confirmed, a $durationLabel countdown will begin. Protection stays active until it finishes, and you can cancel anytime.',
      ),
      confirmLabel: AppL10n.t('Geri Sayımı Başlat', 'Start Countdown'),
      dangerConfirm: true,
    );
    if (confirm != true || !mounted) return;

    setState(() => _busy = true);
    final ok = await c.requestStrictUnlock();
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      widget.onMessage(
        AppL10n.t(
          'Geri sayım başladı ($durationLabel).',
          'Countdown started ($durationLabel).',
        ),
      );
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
      widget.onMessage(
        AppL10n.t(
          'Kilit açma iptal edildi. Koruma devam ediyor.',
          'Unlock cancelled. Protection remains active.',
        ),
      );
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
              child: Text(AppL10n.t('Vazgeç', 'Cancel')),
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

  Widget _buildScheduledStrictSection(GtdController c) {
    final schedules = c.strictSchedules;
    final activeSchedule = c.activeStrictSchedule;
    final manualLocked = c.strictMode.manualEnabled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${AppL10n.t('PLANLI KATI MOD', 'SCHEDULED STRICT LOCK')} (${schedules.length})',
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
                child: Text(
                  AppL10n.t('+ Program Ekle', '+ Add Schedule'),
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
        const SizedBox(height: 6),
        Text(
          AppL10n.t(
            'Ders veya uyku saatlerinde seçili uygulamaları otomatik kilitler. Süre bitince kendiliğinden açılır.',
            'Automatically locks selected apps during study or sleep hours and unlocks when the window ends.',
          ),
          style: const TextStyle(
            fontSize: 11,
            color: GtdColors.textMuted,
            height: 1.4,
          ),
        ),
        if (activeSchedule != null || c.strictMode.scheduleActive) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: GtdColors.accentSoft,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: GtdColors.accent.withValues(alpha: 0.5),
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
                    AppL10n.t(
                      'Şu an aktif: ${activeSchedule?.localizedLabel ?? c.strictMode.activeScheduleLabel} '
                          '(${activeSchedule?.endFormatted ?? c.strictMode.activeScheduleUntil}\'a kadar)',
                      'Active now: ${activeSchedule?.localizedLabel ?? AppL10n.translateSchedulePresetLabel(c.strictMode.activeScheduleLabel)} '
                          '(until ${activeSchedule?.endFormatted ?? c.strictMode.activeScheduleUntil})',
                    ),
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
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: kStrictSchedulePresets.map((preset) {
            return GestureDetector(
              onTap: () => _handleAddSchedulePreset(preset),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: GtdColors.bg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: GtdColors.borderSubtle),
                ),
                child: Text(
                  '+ ${preset.localizedLabel} (${preset.timeRangeLabel})',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: GtdColors.textSecondary,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        if (schedules.isNotEmpty) ...[
          const SizedBox(height: 10),
          ...schedules.map((sch) {
            final isRunningNow = activeSchedule?.id == sch.id;
            final lockedItem = isRunningNow || manualLocked;
            return Container(
              margin: const EdgeInsets.only(bottom: 7),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: GtdColors.bg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isRunningNow
                      ? GtdColors.accent.withValues(alpha: 0.65)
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
                                sch.localizedLabel,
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
                                  AppL10n.t('AKTİF', 'ACTIVE'),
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
                        const SizedBox(height: 2),
                        Text(
                          '${sch.timeRangeLabel} · ${sch.daysSummaryLabel}',
                          style: GtdText.mono(
                            size: 11,
                            color: GtdColors.textMuted,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: sch.enabled,
                    onChanged: (v) => _handleToggleSchedule(sch, v),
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
                  IconButton(
                    onPressed: () => _handleDeleteSchedule(sch),
                    icon: Icon(
                      lockedItem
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
          }),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final s = c.strictMode;
    final batteryOk = c.batteryOptimizationIgnored;
    final scheduledNow = c.isScheduledStrictActive;
    final effectivelyLocked = s.enabled || scheduledNow;

    final badgeText = s.isUnlockCountdownActive
        ? AppL10n.t('AÇILIYOR', 'UNLOCKING')
        : (s.manualEnabled
            ? AppL10n.t('KİLİTLİ', 'LOCKED')
            : (scheduledNow
                ? AppL10n.t('PLANLI KİLİT', 'SCHEDULED')
                : AppL10n.t('KAPALI', 'OFF')));
    final badgeColor = s.isUnlockCountdownActive
        ? GtdColors.danger
        : (effectivelyLocked ? GtdColors.accent : GtdColors.textMuted);
    final badgeBg = s.isUnlockCountdownActive
        ? GtdColors.dangerSoft
        : (effectivelyLocked
            ? GtdColors.accentSoft
            : GtdColors.surfaceHighlight);

    return GtdCard(
      highlight: effectivelyLocked,
      borderColor:
          effectivelyLocked ? badgeColor.withValues(alpha: 0.55) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GtdSectionHeader(
            title: AppL10n.t('KATI MOD', 'STRICT MODE'),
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
                ? AppL10n.t(
                    'Dürtü anında kaçış uygulamalarını ve erken kaldırmayı soğuma süresi veya zamanlı kilit ile engeller · ${s.blockedEvents} engelleme.',
                    'Blocks escape apps and early uninstall with a cooldown or scheduled lock · ${s.blockedEvents} blocked.',
                  )
                : AppL10n.t(
                    'Dürtü anında kaçış uygulamalarını ve erken kaldırmayı soğuma süresi veya zamanlı kilit ile engeller.',
                    'Blocks escape apps and early uninstall with a cooldown or scheduled lock.',
                  ),
            style: const TextStyle(
              fontSize: 11.5,
              color: GtdColors.textMuted,
              height: 1.4,
            ),
          ),
          if (!c.isAndroidNativeSupported) ...[
            const SizedBox(height: 12),
            Text(
              AppL10n.t(
                'Katı Mod (Cihaz Yöneticisi ve Erişilebilirlik koruması) yalnızca Android cihazlarda çalışır.',
                'Strict Mode (Device Admin and Accessibility protection) is only available on Android devices.',
              ),
              style: const TextStyle(
                fontSize: 12.5,
                color: GtdColors.textSecondary,
              ),
            ),
          ] else ...[
            const SizedBox(height: 14),
            _permissionRow(
              icon: Icons.admin_panel_settings_outlined,
              title: AppL10n.t('Kaldırma Koruması', 'Uninstall Protection'),
              subtitle: AppL10n.t(
                'Cihaz Yöneticisi · tek dokunuşla silmeyi engeller',
                'Device Admin · blocks one-tap uninstall',
              ),
              active: s.deviceAdminActive,
              statusText: s.deviceAdminActive
                  ? (effectivelyLocked
                      ? AppL10n.t('Kilitli', 'Locked')
                      : AppL10n.t('Aktif', 'Active'))
                  : AppL10n.t('Aç', 'Enable'),
              onTap: _handleDeviceAdminTap,
            ),
            const SizedBox(height: 8),
            _permissionRow(
              icon: Icons.accessibility_new_rounded,
              title: AppL10n.t(
                'Uygulama ve Ayar Koruması',
                'App & Settings Protection',
              ),
              subtitle: AppL10n.t(
                'Erişilebilirlik · seçili uygulamaları ve ayarları korur',
                'Accessibility · blocks selected apps and tampering',
              ),
              active: s.accessibilityActive,
              statusText: s.accessibilityActive
                  ? (effectivelyLocked
                      ? AppL10n.t('Kilitli', 'Locked')
                      : AppL10n.t('Aktif', 'Active'))
                  : AppL10n.t('Aç', 'Enable'),
              onTap: _handleAccessibilityTap,
            ),
            const SizedBox(height: 8),
            _permissionRow(
              icon: Icons.battery_saver_rounded,
              title: AppL10n.t(
                'Arka Plan / Pil Kısıtlaması',
                'Background / Battery Restriction',
              ),
              subtitle: batteryOk
                  ? AppL10n.t(
                      'Servisler pil tasarrufuyla kapanmaz',
                      'Services stay alive in background',
                    )
                  : AppL10n.t(
                      'HyperOS/Android arka planı kapatmasın diye muafiyet ver',
                      'Exempt from battery optimization so Android keeps locks alive',
                    ),
              active: batteryOk,
              statusText: batteryOk
                  ? AppL10n.t('Muaf', 'Exempt')
                  : AppL10n.t('Kısıtlı', 'Limited'),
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppL10n.t(
                            'Ayarlar ve Saat Koruması',
                            'Settings & Clock Protection',
                          ),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: GtdColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppL10n.t(
                            'Kaldırma, durmaya zorlama ve kilit aktifken saat değişimini engeller.',
                            'Blocks uninstall, force-stop, and clock changes while locked.',
                          ),
                          style: const TextStyle(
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
            _buildScheduledStrictSection(c),
            const SizedBox(height: 16),

            // Cooldown selection
            Text(
              AppL10n.t(
                'SOĞUMA SÜRESİ (MANUEL KİLİT)',
                'COOLDOWN (MANUAL LOCK)',
              ),
              style: GtdText.label(size: 10, letterSpacing: 1.4),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: _cooldownOptions().map((opt) {
                final selected = s.cooldownMinutes == opt.minutes;
                final blockedDecrease =
                    effectivelyLocked && opt.minutes < s.cooldownMinutes;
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
                  '${AppL10n.t('ENGELLİ UYGULAMALAR', 'BLOCKED APPS')} (${s.blockedPackages.length})',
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
                      _loadingApps
                          ? AppL10n.t('Yükleniyor...', 'Loading...')
                          : AppL10n.t('+ Uygulama Seç', '+ Pick Apps'),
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
            Text(
              AppL10n.t(
                'Hızlı ekle (tarayıcı / VPN):',
                'Quick add (browsers / VPNs):',
              ),
              style: const TextStyle(fontSize: 11, color: GtdColors.textMuted),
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
                            effectivelyLocked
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
            if (!s.manualEnabled)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _busy ? null : _handleEnableStrictMode,
                  icon: const Icon(Icons.lock_rounded, size: 17),
                  label: Text(
                    AppL10n.t(
                      'KATI MODU KİLİTLE (${_formatCooldownLabel(s.cooldownMinutes)})',
                      'LOCK STRICT MODE (${_formatCooldownLabel(s.cooldownMinutes)})',
                    ),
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
                    child: Text(
                      AppL10n.t(
                        'Koruma kilitli. Yerel VPN kapatılamaz, engelli site veya uygulamalar silinemez.',
                        'Protection locked. Local VPN cannot be stopped and blocked sites or apps cannot be removed.',
                      ),
                      style: const TextStyle(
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
                      AppL10n.t(
                        'Kilit Açma İsteği Başlat (${_formatCooldownLabel(s.cooldownMinutes)})',
                        'Start Unlock Request (${_formatCooldownLabel(s.cooldownMinutes)})',
                      ),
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
                      AppL10n.t(
                        'SOĞUMA SÜRESİ DEVAM EDİYOR',
                        'COOLDOWN IN PROGRESS',
                      ),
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
                    Text(
                      AppL10n.t(
                        'Dürtü geçtiyse iptal edip korumada kalabilirsin.',
                        'If the urge passed, cancel and stay protected.',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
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
                        child: Text(
                          AppL10n.t('KİLİT AÇMAYI İPTAL ET', 'CANCEL UNLOCK'),
                          style: const TextStyle(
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
