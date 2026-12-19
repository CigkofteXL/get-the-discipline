import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models/gtd_models.dart';
import '../../core/state/gtd_controller.dart';
import '../../core/theme/addiction_switcher.dart';
import '../../core/theme/app_theme.dart';
import 'strict_mode_card.dart';

class ShieldScreen extends StatefulWidget {
  const ShieldScreen({super.key, required this.controller});

  final GtdController controller;

  @override
  State<ShieldScreen> createState() => _ShieldScreenState();
}

class _ShieldScreenState extends State<ShieldScreen> {
  final TextEditingController _domainController = TextEditingController();
  final TextEditingController _reasonController = TextEditingController();
  final TextEditingController _panicActionController = TextEditingController();
  bool _vpnBusy = false;

  @override
  void initState() {
    super.initState();
    widget.controller.refreshVpnStatus();
  }

  @override
  void dispose() {
    _domainController.dispose();
    _reasonController.dispose();
    _panicActionController.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 3)),
    );
  }

  void _copy(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.lightImpact();
    _toast('$label panoya kopyalandı.');
  }

  void _addDomain() {
    final raw = _domainController.text.trim();
    if (raw.isEmpty) return;
    widget.controller.addBlockedDomain(raw);
    _domainController.clear();
    if (widget.controller.vpnRunning) {
      _toast('Site eklendi ve yerel engelleyici güncellendi.');
    }
  }

  void _addDomainPack(DomainPack pack) {
    HapticFeedback.selectionClick();
    final added = widget.controller.addDomainPack(pack.domains);
    if (added == 0) {
      _toast('${pack.name} paketindeki tüm siteler zaten listede.');
    } else {
      _toast('${pack.name}: $added yeni site listeye eklendi.');
    }
  }

  void _removeDomain(String domain) {
    final removed = widget.controller.removeBlockedDomain(domain);
    if (!removed && widget.controller.isStrictModeLocked) {
      _toast('Katı Mod kilitliyken engelli site silinemez.');
    }
  }

  void _addReason() {
    final raw = _reasonController.text.trim();
    if (raw.isEmpty) return;
    widget.controller.addReason(raw);
    _reasonController.clear();
  }

  void _addPanicAction() {
    final raw = _panicActionController.text.trim();
    if (raw.isEmpty) return;
    final added = widget.controller.addPanicAction(raw);
    if (added) {
      _panicActionController.clear();
      HapticFeedback.selectionClick();
      _toast('Kriz adımı eklendi.');
    }
  }

  void _removePanicAction(String action) {
    final removed = widget.controller.removePanicAction(action);
    if (!removed) {
      _toast('En az 1 kriz adımı kalmalıdır.');
    }
  }

  Future<void> _handleAddPanicTile() async {
    final c = widget.controller;
    if (!c.isAndroidNativeSupported) {
      _toast('Hızlı Ayarlar kutucuğu yalnızca Android cihazlarda çalışır.');
      return;
    }
    HapticFeedback.lightImpact();
    final added = await c.requestAddPanicTile();
    if (!mounted) return;
    if (added) {
      _toast('"GTD Kriz Modu" üst bildirim paneline eklendi.');
    } else {
      _toast(
        'Üst bildirim panelini indir → Düzenle (kalem) → "GTD Kriz Modu" kutucuğunu yukarı sürükle.',
      );
    }
  }

  Future<void> _handleOpenVpnSettings() async {
    final c = widget.controller;
    if (!c.isAndroidNativeSupported) {
      _toast('VPN ayarları yalnızca Android cihazlarda açılır.');
      return;
    }
    HapticFeedback.selectionClick();
    final opened = await c.openVpnSettings();
    if (!mounted) return;
    if (!opened) {
      _toast(
        'Ayarlar → Ağ ve İnternet → VPN bölümünden Get The Discipline\'i seçebilirsin.',
      );
    }
  }

  void _openPrivacySheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: GtdColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: GtdColors.borderStrong),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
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
                  'GİZLİLİK VE VERİ POLİTİKASI',
                  style: GtdText.label(color: GtdColors.accent),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Get The Discipline tamamen çevrimdışı (offline-first) çalışır. Hesap, sunucu veya takip aracı kullanmaz.',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: GtdColors.textPrimary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                _privacyPoint(
                  'Veriler yalnızca cihazında kalır',
                  'Sayaçların, görevlerin, takvim kayıtların, notların ve PIN bilgin yalnızca telefonunun yerel hafızasında saklanır.',
                ),
                const SizedBox(height: 10),
                _privacyPoint(
                  'Yerel VPN engelleyici',
                  'İnternet trafiğini hiçbir uzak sunucuya yönlendirmez; yalnızca cihaz içinde engelli alan adlarının DNS sorgularını durdurur.',
                ),
                const SizedBox(height: 10),
                _privacyPoint(
                  'Erişilebilirlik ve Cihaz Yöneticisi',
                  'Yalnızca Katı Mod veya Planlı Kilit aktifken seçtiğin uygulamaları engellemek ve kilidi erken kaldırmayı önlemek için çalışır. Şifre, mesaj veya ekran içeriği kaydedilmez.',
                ),
                const SizedBox(height: 10),
                _privacyPoint(
                  'Veri kontrolü sende',
                  'İstediğin an Ayarlar → Yedekleme (JSON) bölümünden tüm verilerini dışa aktarabilir veya uygulamayı kaldırarak tamamen silebilirsin.',
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: GtdColors.textPrimary,
                      foregroundColor: GtdColors.bg,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'TAMAM',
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
  }

  Widget _privacyPoint(String title, String body) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: GtdColors.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: GtdColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: GtdColors.accent,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            body,
            style: const TextStyle(
              fontSize: 12,
              color: GtdColors.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleApplyRiskyHourReminder(RiskyHourInsight insight) async {
    HapticFeedback.selectionClick();
    final ok = await widget.controller.applyRiskyHourReminder(
      insight.recommendedReminderHour,
      insight.recommendedReminderMinute,
    );
    if (!mounted) return;
    if (ok) {
      _toast(
        'Riskli Saat Uyarısı her gün ${insight.reminderTimeLabel} için açıldı.',
      );
    } else {
      _toast('Bildirim izni verilmedi. Uygulama ayarlarından izin ver.');
    }
  }

  Future<void> _handleToggleVpn() async {
    if (_vpnBusy) return;
    final c = widget.controller;
    if (!c.isAndroidNativeSupported) {
      _toast('Yerel site engelleyici yalnızca Android cihazlarda çalışır.');
      return;
    }
    setState(() => _vpnBusy = true);
    HapticFeedback.mediumImpact();
    final wasRunning = c.vpnRunning;
    final nowRunning = await c.toggleVpn();
    if (!mounted) return;
    setState(() => _vpnBusy = false);

    if (!wasRunning && nowRunning) {
      _toast(
        'Yerel site engelleyici aktif (${c.blockedDomains.length} alan adı).',
      );
    } else if (!wasRunning && !nowRunning) {
      _toast('VPN izni verilmediği için engelleyici başlatılamadı.');
    } else if (wasRunning && nowRunning) {
      _toast('Katı Mod kilitliyken yerel site engelleyici kapatılamaz.');
    } else if (wasRunning && !nowRunning) {
      _toast('Yerel site engelleyici kapatıldı.');
    }
  }

  Future<void> _handleToggleReminder(ReminderConfig reminder, bool value) async {
    final c = widget.controller;
    HapticFeedback.selectionClick();
    final ok = await c.toggleReminder(reminder.id, value);
    if (!mounted) return;
    if (!ok && value) {
      _toast(
        'Bildirim izni verilmedi. Telefon ayarlarından bildirim iznini aç.',
      );
      return;
    }
    if (value) {
      _toast(
        '${reminder.label} her gün ${reminder.formattedTime} için ayarlandı.',
      );
    } else {
      _toast('${reminder.label} kapatıldı.');
    }
  }

  Future<void> _pickReminderTime(ReminderConfig reminder) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: reminder.hour, minute: reminder.minute),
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
    if (picked == null || !mounted) return;
    await widget.controller.updateReminderTime(
      reminder.id,
      picked.hour,
      picked.minute,
    );
    HapticFeedback.selectionClick();
    final h = picked.hour.toString().padLeft(2, '0');
    final m = picked.minute.toString().padLeft(2, '0');
    _toast(
      reminder.enabled
          ? '${reminder.label} saati $h:$m olarak güncellendi.'
          : '${reminder.label} saati $h:$m yapıldı (açmak için anahtarı kaydır).',
    );
  }

  Future<void> _sendTestNotification() async {
    final c = widget.controller;
    if (!c.isAndroidNativeSupported) {
      _toast('Test bildirimi yalnızca Android cihazlarda çalışır.');
      return;
    }
    HapticFeedback.lightImpact();
    final sent = await c.sendTestNotification();
    if (!mounted) return;
    _toast(
      sent
          ? 'Test bildirimi gönderildi.'
          : 'Bildirim izni verilmedi. Uygulama ayarlarından izin ver.',
    );
  }

  void _openPinSheet() {
    final c = widget.controller;
    final hasPin = c.hasAppPin;
    String currentPin = '';
    String newPin = '';
    String confirmPin = '';
    String errorText = '';

    showModalBottomSheet<void>(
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
            void save() {
              if (hasPin && !c.verifyAppPin(currentPin)) {
                setSheet(() => errorText = 'Mevcut PIN hatalı.');
                return;
              }
              if (!RegExp(r'^\d{4}$').hasMatch(newPin)) {
                setSheet(() => errorText = 'Yeni PIN 4 rakamdan oluşmalıdır.');
                return;
              }
              if (newPin != confirmPin) {
                setSheet(() => errorText = 'Yeni PIN tekrarı eşleşmiyor.');
                return;
              }
              c.setAppPin(newPin);
              Navigator.of(ctx).pop();
              _toast(
                hasPin
                    ? 'Uygulama PIN’i güncellendi.'
                    : 'Uygulama PIN’i aktif edildi.',
              );
            }

            void removePin() {
              if (!c.verifyAppPin(currentPin)) {
                setSheet(() => errorText = 'Kaldırmak için mevcut PIN’i gir.');
                return;
              }
              c.clearAppPin();
              Navigator.of(ctx).pop();
              _toast('Uygulama PIN kilidi kaldırıldı.');
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 22,
                right: 22,
                top: 20,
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
                      hasPin
                          ? 'UYGULAMA PIN’İNİ DÜZENLE'
                          : '4 HANELİ PIN OLUŞTUR',
                      style: GtdText.label(color: GtdColors.accent),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Uygulama açılışında ve arka plandan döndüğünde 4 haneli PIN sorulur.',
                      style: TextStyle(
                        fontSize: 12,
                        color: GtdColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (hasPin) ...[
                      TextFormField(
                        obscureText: true,
                        maxLength: 4,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (v) => currentPin = v,
                        style: const TextStyle(color: GtdColors.textPrimary),
                        decoration: gtdInputDecoration('Mevcut 4 haneli PIN'),
                      ),
                      const SizedBox(height: 6),
                    ],
                    TextFormField(
                      obscureText: true,
                      maxLength: 4,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged: (v) => newPin = v,
                      style: const TextStyle(color: GtdColors.textPrimary),
                      decoration: gtdInputDecoration('Yeni 4 haneli PIN'),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      obscureText: true,
                      maxLength: 4,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged: (v) => confirmPin = v,
                      style: const TextStyle(color: GtdColors.textPrimary),
                      decoration: gtdInputDecoration('Yeni PIN (Tekrar)'),
                    ),
                    if (errorText.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        errorText,
                        style: const TextStyle(
                          fontSize: 12,
                          color: GtdColors.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: GtdColors.textPrimary,
                          foregroundColor: GtdColors.bg,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          hasPin ? 'PIN’İ GÜNCELLE' : 'PIN’İ KAYDET',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    if (hasPin) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          onPressed: removePin,
                          style: TextButton.styleFrom(
                            foregroundColor: GtdColors.danger,
                          ),
                          child: const Text('PIN Kilidini Kaldır'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openImportBackupSheet() {
    final importController = TextEditingController();
    bool busy = false;

    showModalBottomSheet<void>(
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
            return Padding(
              padding: EdgeInsets.only(
                left: 22,
                right: 22,
                top: 20,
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'YEDEKTEN GERİ YÜKLE (JSON)',
                          style: GtdText.label(color: GtdColors.accent),
                        ),
                        TextButton(
                          onPressed: () async {
                            final data = await Clipboard.getData(
                              Clipboard.kTextPlain,
                            );
                            final clip = data?.text?.trim() ?? '';
                            if (clip.isEmpty) {
                              _toast('Panoda metin bulunamadı.');
                              return;
                            }
                            importController.text = clip;
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: GtdColors.accent,
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Panodan Yapıştır',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Daha önce kopyaladığın GTD JSON yedeğini buraya yapıştır. Mevcut kayıtların yerine geçer.',
                      style: TextStyle(
                        fontSize: 12,
                        color: GtdColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: importController,
                      maxLines: 6,
                      style: GtdText.mono(
                        size: 11.5,
                        color: GtdColors.textPrimary,
                        letterSpacing: 0.2,
                      ),
                      decoration: gtdInputDecoration('{ "addictions": ... }'),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: busy
                            ? null
                            : () async {
                                final raw = importController.text.trim();
                                if (raw.isEmpty) return;
                                setSheet(() => busy = true);
                                final ok = await widget.controller
                                    .importBackupJson(raw);
                                if (!ctx.mounted) return;
                                setSheet(() => busy = false);
                                if (ok) {
                                  Navigator.of(ctx).pop();
                                  _toast('Yedek başarıyla geri yüklendi.');
                                } else {
                                  _toast(
                                    'Geçersiz yedek formatı. Tam JSON metnini yapıştırdığından emin ol.',
                                  );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: GtdColors.accent,
                          foregroundColor: GtdColors.bg,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          busy ? 'YÜKLENİYOR...' : 'GERİ YÜKLE',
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
    ).whenComplete(importController.dispose);
  }

  Future<void> _pickStreakStart() async {
    final now = DateTime.now();
    final minDate = now.subtract(const Duration(days: 3650));
    final current = widget.controller.streakStart;
    final initialDate = current.isAfter(now)
        ? now
        : (current.isBefore(minDate) ? minDate : current);

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: minDate,
      lastDate: now,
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
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialDate),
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
    if (pickedTime == null || !mounted) return;

    final combined = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
    widget.controller.updateStreakStart(combined);
    HapticFeedback.selectionClick();
    _toast('Başlangıç tarihi güncellendi.');
  }

  void _openTriggersSheet() {
    final selected = Set<String>.from(widget.controller.primaryTriggers);
    if (selected.isEmpty) {
      selected.add(kTriggers.first);
    }

    showModalBottomSheet<void>(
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
            return Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ANA TETİKLEYİCİLER',
                    style: GtdText.label(color: GtdColors.accent),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Seni en çok zorlayan durumları seç. Serin sıfırlanmaz.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: GtdColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: kTriggers.map((trigger) {
                      final isSelected = selected.contains(trigger);
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setSheet(() {
                            if (isSelected && selected.length > 1) {
                              selected.remove(trigger);
                            } else {
                              selected.add(trigger);
                            }
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? GtdColors.accentSoft
                                : GtdColors.surface,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: isSelected
                                  ? GtdColors.accent
                                  : GtdColors.borderSubtle,
                            ),
                          ),
                          child: Text(
                            trigger,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? GtdColors.textPrimary
                                  : GtdColors.textSecondary,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        widget.controller
                            .updatePrimaryTriggers(selected.toList());
                        Navigator.of(ctx).pop();
                        _toast('Tetikleyiciler güncellendi.');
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
                        'KAYDET',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openMainNoteSheet() {
    String draft = widget.controller.manifesto;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: GtdColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: GtdColors.borderStrong),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 22,
            right: 22,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 26,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'NEDEN BAŞLADIM?',
                style: GtdText.label(color: GtdColors.accent),
              ),
              const SizedBox(height: 6),
              const Text(
                'Ana sayfada ve kriz anında karşına çıkacak ana notun.',
                style: TextStyle(fontSize: 12, color: GtdColors.textSecondary),
              ),
              const SizedBox(height: 14),
              TextFormField(
                initialValue: widget.controller.manifesto,
                maxLines: 4,
                onChanged: (v) => draft = v,
                style: const TextStyle(
                  color: GtdColors.textPrimary,
                  height: 1.5,
                ),
                decoration: gtdInputDecoration('Neden başladın?'),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    widget.controller.updateManifesto(draft);
                    Navigator.of(ctx).pop();
                    _toast('Ana not güncellendi.');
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
                    'KAYDET',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSwitch({
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    return Switch(
      value: value,
      onChanged: onChanged,
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return GtdColors.bg;
        return GtdColors.textSecondary;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return GtdColors.accent;
        return GtdColors.surfaceHighlight;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return GtdColors.accent;
        return GtdColors.borderStrong;
      }),
    );
  }

  String _formatDate(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}.${two(dt.month)}.${dt.year} · ${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final active = c.activeAddiction;
    final relapses = c.relapses;
    final domains = c.blockedDomains;
    final reasons = c.reasons;
    final panicActions = c.panicActions;
    final reminders = c.reminders;
    final multi = c.addictions.length > 1;
    final strictLocked = c.isStrictModeLocked;
    final riskyHour = c.riskyHourInsight;

    final Map<String, int> triggerCounts = {};
    for (final r in relapses) {
      triggerCounts[r.trigger] = (triggerCounts[r.trigger] ?? 0) + 1;
    }
    final sortedTriggers = triggerCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 108),
      children: [
        AddictionSwitcherBar(controller: c),

        // Strict Mode (DeviceAdmin + Accessibility + Battery + Cooldown + Schedules)
        StrictModeCard(
          controller: c,
          onMessage: _toast,
        ),
        const SizedBox(height: 16),

        // Local Android VPN Site Blocker
        GtdCard(
          highlight: c.vpnRunning,
          borderColor:
              c.vpnRunning ? GtdColors.accent.withValues(alpha: 0.55) : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GtdSectionHeader(
                title: 'YEREL SİTE ENGELLEYİCİ',
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: c.vpnRunning
                        ? GtdColors.accentSoft
                        : GtdColors.surfaceHighlight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    c.vpnRunning
                        ? (strictLocked ? 'KİLİTLİ' : 'AKTİF')
                        : 'KAPALI',
                    style: GtdText.label(
                      size: 9.5,
                      color:
                          c.vpnRunning ? GtdColors.accent : GtdColors.textMuted,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: GtdColors.bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: c.vpnRunning
                        ? GtdColors.accent.withValues(alpha: 0.45)
                        : GtdColors.borderSubtle,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      c.vpnRunning
                          ? Icons.vpn_lock_rounded
                          : Icons.public_off_rounded,
                      size: 20,
                      color:
                          c.vpnRunning ? GtdColors.accent : GtdColors.textMuted,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.vpnRunning
                                ? 'Özel liste korunuyor'
                                : 'Yerel VPN engelleyiciyi aç',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: GtdColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            c.vpnRunning
                                ? '${domains.length} site · ${c.vpnBlockedCount} istek engellendi'
                                : '${domains.length} site engellenmeye hazır',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: c.vpnRunning
                                  ? GtdColors.accent
                                  : GtdColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (c.vpnRunning)
                      IconButton(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          c.refreshVpnStatus();
                        },
                        icon: const Icon(
                          Icons.refresh_rounded,
                          size: 18,
                          color: GtdColors.textSecondary,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    _buildSwitch(
                      value: c.vpnRunning,
                      onChanged: _vpnBusy ? null : (_) => _handleToggleVpn(),
                    ),
                  ],
                ),
              ),
              if (c.isAndroidNativeSupported) ...[
                const SizedBox(height: 8),
                _settingRow(
                  icon: Icons.settings_ethernet_rounded,
                  title: 'Her Zaman Açık VPN Ayarları',
                  value: 'Telefon yeniden başlayınca engelleyici otomatik açılsın',
                  onTap: _handleOpenVpnSettings,
                ),
              ],
              const SizedBox(height: 10),
              Text(
                c.isAndroidNativeSupported
                    ? 'Dışarıya veri göndermez; yalnızca cihaz içi DNS sorgularını filtreler. Çalışması için Android Ayarlar → Özel DNS seçeneğini Kapalı veya Otomatik yap. Opera dahili VPN veya tarayıcı içi güvenli DNS (DoH) bu katmanı atlayabilir.'
                    : 'Yerel VPN engelleyici yalnızca Android cihazda çalışır. Aşağıdaki listeyi yine de düzenleyip hosts olarak kopyalayabilirsin.',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: GtdColors.textMuted,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Custom Domain Blocklist + Preset Packs
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GtdSectionHeader(title: 'ÖZEL ENGELLEME LİSTESİ'),
              const SizedBox(height: 6),
              Text(
                strictLocked
                    ? 'Katı Mod kilitli: yeni site veya paket ekleyebilirsin ama mevcut siteleri silemezsin.'
                    : 'Eklediğin siteler (ve alt domainleri) yukarıdaki yerel engelleyici açıkken anında engellenir.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: strictLocked ? GtdColors.accent : GtdColors.textMuted,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'HAZIR PAKET EKLE',
                style: GtdText.label(size: 9.5, letterSpacing: 1.3),
              ),
              const SizedBox(height: 7),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: kDomainPacks.map((pack) {
                  final allAdded =
                      pack.domains.every((d) => domains.contains(d));
                  return GestureDetector(
                    onTap: () => _addDomainPack(pack),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: allAdded ? GtdColors.accentSoft : GtdColors.bg,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: allAdded
                              ? GtdColors.accent.withValues(alpha: 0.55)
                              : GtdColors.borderSubtle,
                        ),
                      ),
                      child: Text(
                        allAdded ? '✓ ${pack.name}' : '+ ${pack.name}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: allAdded
                              ? GtdColors.accent
                              : GtdColors.textSecondary,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _domainController,
                      onSubmitted: (_) => _addDomain(),
                      style: const TextStyle(
                        fontSize: 13,
                        color: GtdColors.textPrimary,
                      ),
                      decoration:
                          gtdInputDecoration('Domain ekle (örn. youtube.com)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _addDomain,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: GtdColors.textPrimary,
                      foregroundColor: GtdColors.bg,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: const Icon(Icons.add_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (domains.isEmpty)
                const Text(
                  'Liste boş. Engellemek istediğin site adresini yukarıdan ekle.',
                  style: TextStyle(fontSize: 12.5, color: GtdColors.textMuted),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: domains.map((d) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: GtdColors.bg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: GtdColors.borderSubtle),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            d,
                            style: GtdText.mono(
                              size: 11.5,
                              color: GtdColors.textPrimary,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => _removeDomain(d),
                            child: Icon(
                              strictLocked
                                  ? Icons.lock_outline_rounded
                                  : Icons.close_rounded,
                              size: 14,
                              color: GtdColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: domains.isEmpty
                      ? null
                      : () {
                          final hostsText = domains
                              .map((d) => '0.0.0.0 $d\n0.0.0.0 www.$d')
                              .join('\n');
                          _copy(hostsText, 'hosts bloğu');
                        },
                  icon: const Icon(Icons.terminal_rounded, size: 15),
                  label: const Text(
                    'Hosts Bloğunu Kopyala',
                    style: TextStyle(fontSize: 12.5),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: GtdColors.textPrimary,
                    side: const BorderSide(color: GtdColors.borderSubtle),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Privacy & App Lock (PIN + Discreet Mode)
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GtdSectionHeader(title: 'GİZLİLİK VE KİLİT'),
              const SizedBox(height: 12),
              _settingRow(
                icon: c.hasAppPin
                    ? Icons.pin_rounded
                    : Icons.lock_open_rounded,
                title: 'Uygulama PIN Kilidi',
                value: c.hasAppPin
                    ? 'Aktif (4 haneli PIN) · Değiştir veya kaldır'
                    : 'Kapalı · Açılışta 4 haneli PIN sor',
                onTap: _openPinSheet,
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: GtdColors.bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: GtdColors.borderSubtle),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.visibility_off_outlined,
                      size: 18,
                      color: GtdColors.accent,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Gizli Görünüm',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: GtdColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Başlığı "GTD" yapar ve ana notu dokunana kadar gizler.',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: GtdColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildSwitch(
                      value: c.discreetMode,
                      onChanged: (v) {
                        HapticFeedback.selectionClick();
                        c.setDiscreetMode(v);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Backup & Restore (JSON)
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GtdSectionHeader(title: 'YEDEKLEME (JSON)'),
              const SizedBox(height: 6),
              const Text(
                'Yeni APK kurarken veya telefon değiştirirken tüm sayaçlarını, takvimini ve görevlerini kaybetmemek için yedeğini kopyalayıp sakla.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: GtdColors.textMuted,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        final json = c.exportBackupJson();
                        _copy(json, 'JSON yedeği');
                      },
                      icon: const Icon(Icons.copy_rounded, size: 15),
                      label: const Text(
                        'Yedeği Kopyala',
                        style: TextStyle(fontSize: 12),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: GtdColors.textPrimary,
                        side: const BorderSide(color: GtdColors.borderSubtle),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _openImportBackupSheet,
                      icon: const Icon(Icons.restore_rounded, size: 16),
                      label: const Text(
                        'Yedekten Yükle',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: GtdColors.textPrimary,
                        foregroundColor: GtdColors.bg,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Daily Local Reminders
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GtdSectionHeader(title: 'HATIRLATICILAR'),
              const SizedBox(height: 6),
              const Text(
                'Saate dokunarak zamanı değiştir, anahtarla açıp kapat. Telefon yeniden başlasa da kayıtlı kalır.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: GtdColors.textMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              ...reminders.map((r) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: GtdColors.bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: r.enabled
                          ? GtdColors.accent.withValues(alpha: 0.4)
                          : GtdColors.borderSubtle,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              r.label,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: GtdColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              r.body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: GtdColors.textMuted,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () => _pickReminderTime(r),
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: r.enabled
                                ? GtdColors.accentSoft
                                : GtdColors.surfaceHighlight,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                              color: r.enabled
                                  ? GtdColors.accent.withValues(alpha: 0.45)
                                  : GtdColors.borderSubtle,
                            ),
                          ),
                          child: Text(
                            r.formattedTime,
                            style: GtdText.mono(
                              size: 12,
                              weight: FontWeight.w700,
                              color: r.enabled
                                  ? GtdColors.accent
                                  : GtdColors.textSecondary,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      _buildSwitch(
                        value: r.enabled,
                        onChanged: (val) => _handleToggleReminder(r, val),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _sendTestNotification,
                  icon:
                      const Icon(Icons.notifications_active_outlined, size: 15),
                  label: const Text(
                    'Test Bildirimi Gönder',
                    style: TextStyle(fontSize: 12.5),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: GtdColors.textPrimary,
                    side: const BorderSide(color: GtdColors.borderSubtle),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Counter & Preferences
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GtdSectionHeader(
                title: multi
                    ? 'SAYAÇ VE TERCİHLER · ${active.name.toUpperCase()}'
                    : 'SAYAÇ VE TERCİHLER',
              ),
              const SizedBox(height: 12),
              _settingRow(
                icon: Icons.schedule_rounded,
                title: 'Başlangıç Tarihi ve Saati',
                value: _formatDate(c.streakStart),
                onTap: _pickStreakStart,
              ),
              const SizedBox(height: 8),
              _settingRow(
                icon: Icons.bolt_rounded,
                title: 'Ana Tetikleyiciler',
                value: c.primaryTriggers.join(', '),
                onTap: _openTriggersSheet,
              ),
              const SizedBox(height: 8),
              _settingRow(
                icon: Icons.edit_note_rounded,
                title: 'Neden Başladım? (Ana Not)',
                value: c.discreetMode ? '••••••••' : c.manifesto,
                onTap: _openMainNoteSheet,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Panic Mode Customization + Quick Settings Tile
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GtdSectionHeader(
                title: 'KRİZ MODU VE HIZLI KISAYOL',
                trailing: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    c.resetPanicActions();
                    _toast('Kriz adımları varsayılana döndürüldü.');
                  },
                  child: const Text(
                    'Sıfırla',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: GtdColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _settingRow(
                icon: Icons.flash_on_rounded,
                title: 'Hızlı Ayarlar Kriz Kutucuğu',
                value: 'Üst bildirim panelinden tek dokunuşla Kriz Modu’nu aç',
                onTap: _handleAddPanicTile,
              ),
              const SizedBox(height: 14),
              Text(
                'KRİZ ANINDA UYGULANACAK ADIMLAR',
                style: GtdText.label(size: 9.5, letterSpacing: 1.3),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _panicActionController,
                      onSubmitted: (_) => _addPanicAction(),
                      style: const TextStyle(
                        fontSize: 13,
                        color: GtdColors.textPrimary,
                      ),
                      decoration: gtdInputDecoration(
                        'Örn: Abdest al veya dışarı yürüyüşe çık',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _addPanicAction,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: GtdColors.textPrimary,
                      foregroundColor: GtdColors.bg,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: const Icon(Icons.add_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ...panicActions.map((step) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 7),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: GtdColors.bg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: GtdColors.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 16,
                        color: GtdColors.danger,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          step,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: GtdColors.textPrimary,
                            height: 1.4,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _removePanicAction(step),
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: GtdColors.textMuted,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Personal Reasons
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GtdSectionHeader(title: 'BIRAKMA SEBEPLERİM'),
              const SizedBox(height: 6),
              const Text(
                'Kriz Modu açıldığında bu sebepler sırayla karşına çıkar.',
                style: TextStyle(fontSize: 12, color: GtdColors.textMuted),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _reasonController,
                      onSubmitted: (_) => _addReason(),
                      style: const TextStyle(
                        fontSize: 13,
                        color: GtdColors.textPrimary,
                      ),
                      decoration: gtdInputDecoration('Yeni bir sebep ekle...'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _addReason,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: GtdColors.textPrimary,
                      foregroundColor: GtdColors.bg,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: const Icon(Icons.add_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (reasons.isEmpty)
                const Text(
                  'Henüz sebep eklenmedi.',
                  style: TextStyle(fontSize: 13, color: GtdColors.textMuted),
                )
              else
                ...reasons.map((r) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: GtdColors.bg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: GtdColors.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 4,
                          decoration: const BoxDecoration(
                            color: GtdColors.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            r,
                            style: const TextStyle(
                              fontSize: 13,
                              color: GtdColors.textPrimary,
                              height: 1.4,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => c.removeReason(r),
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: GtdColors.textMuted,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // DNS Blocking Card
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GtdSectionHeader(
                title: 'DNS ENGELLEME (HAZIR)',
                trailing: Text(
                  'Ücretsiz',
                  style: GtdText.label(
                    size: 10,
                    color: GtdColors.accent,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Yerel VPN engelleyici yerine tüm yetişkin sitelerini sistem genelinde filtrelemek istersen:\n'
                'Android: Ayarlar → Ağ ve İnternet → Özel DNS alanına adresi yapıştır.',
                style: TextStyle(
                  fontSize: 12,
                  color: GtdColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 14),
              ...kDnsProviders.map((dns) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: GtdColors.bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: GtdColors.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              dns.name,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: GtdColors.textPrimary,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () => _copy(dns.privateDnsHost, dns.name),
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
                                  color: GtdColors.accent.withValues(alpha: 0.4),
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.copy_rounded,
                                    size: 12,
                                    color: GtdColors.accent,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Kopyala',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: GtdColors.accent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${dns.privateDnsHost}  ·  ${dns.ipv4}',
                        style: GtdText.mono(
                          size: 11.5,
                          color: GtdColors.textPrimary,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dns.description,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: GtdColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Trigger & Risky Hour Analysis
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GtdSectionHeader(
                title: multi
                    ? 'TETİKLEYİCİ ANALİZİ · ${active.name.toUpperCase()}'
                    : 'TETİKLEYİCİ ANALİZİ',
              ),
              const SizedBox(height: 10),
              if (c.primaryTriggers.isNotEmpty) ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: c.primaryTriggers.map((t) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: GtdColors.accentSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        t,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: GtdColors.accent,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
              ],
              if (riskyHour != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: GtdColors.dangerSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: GtdColors.danger.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'EN RİSKLİ SAAT DİLİMİ',
                        style: GtdText.label(
                          size: 9.5,
                          color: GtdColors.danger,
                          letterSpacing: 1.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'En çok ${riskyHour.windowLabel} arasında zorlanıyorsun (${riskyHour.count}/${riskyHour.totalRelapses} kayıt · %${riskyHour.percentage}).',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: GtdColors.textPrimary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              _handleApplyRiskyHourReminder(riskyHour),
                          icon: const Icon(
                            Icons.notifications_active_outlined,
                            size: 15,
                          ),
                          label: Text(
                            'Bu saate uyarı kur (${riskyHour.reminderTimeLabel})',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: GtdColors.textPrimary,
                            side: BorderSide(
                              color: GtdColors.danger.withValues(alpha: 0.6),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (sortedTriggers.isEmpty)
                const Text(
                  'Henüz sıfırlama kaydı yok. Temiz ilerliyorsun.',
                  style: TextStyle(
                    fontSize: 13,
                    color: GtdColors.textSecondary,
                  ),
                )
              else
                ...sortedTriggers.map((entry) {
                  final ratio = entry.value / relapses.length;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              entry.key,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: GtdColors.textPrimary,
                              ),
                            ),
                            Text(
                              '${entry.value} kez · %${(ratio * 100).round()}',
                              style: GtdText.mono(
                                size: 11.5,
                                color: GtdColors.textSecondary,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 4,
                            backgroundColor: GtdColors.bg,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              GtdColors.danger,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Milestones
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GtdSectionHeader(
                title: multi
                    ? 'HEDEFLER · ${active.name.toUpperCase()}'
                    : 'HEDEFLER',
              ),
              const SizedBox(height: 14),
              ...kMilestones.map((m) {
                final unlocked = c.elapsed.inDays >= m.days;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color:
                              unlocked ? GtdColors.accentSoft : GtdColors.bg,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: unlocked
                                ? GtdColors.accent.withValues(alpha: 0.6)
                                : GtdColors.borderSubtle,
                          ),
                        ),
                        child: Text(
                          '${m.days}G',
                          style: GtdText.mono(
                            size: 11,
                            weight: FontWeight.w700,
                            color: unlocked
                                ? GtdColors.accent
                                : GtdColors.textMuted,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.title,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: unlocked
                                    ? GtdColors.textPrimary
                                    : GtdColors.textSecondary,
                              ),
                            ),
                            Text(
                              m.subtitle,
                              style: const TextStyle(
                                fontSize: 11,
                                color: GtdColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        unlocked
                            ? Icons.check_circle_rounded
                            : Icons.lock_outline_rounded,
                        size: 17,
                        color:
                            unlocked ? GtdColors.accent : GtdColors.textMuted,
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Relapse History
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GtdSectionHeader(
                title: multi
                    ? 'SIFIRLAMA GEÇMİŞİ · ${active.name.toUpperCase()}'
                    : 'SIFIRLAMA GEÇMİŞİ',
              ),
              const SizedBox(height: 12),
              if (relapses.isEmpty)
                const Text(
                  'Temiz sayfa. Hiç sıfırlama kaydı bulunmuyor.',
                  style: TextStyle(
                    fontSize: 13,
                    color: GtdColors.textSecondary,
                  ),
                )
              else
                ...relapses.map((r) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: GtdColors.bg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: GtdColors.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              r.trigger,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: GtdColors.danger,
                              ),
                            ),
                            Text(
                              'Şiddet ${r.intensity}/5 · ${r.lostStreakDays}g seri',
                              style: const TextStyle(
                                fontSize: 11,
                                color: GtdColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          r.note,
                          style: const TextStyle(
                            fontSize: 13,
                            color: GtdColors.textPrimary,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _formatDate(r.date),
                          style: GtdText.mono(
                            size: 10,
                            color: GtdColors.textMuted,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // About & Privacy
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GtdSectionHeader(
                title: 'HAKKINDA VE GİZLİLİK',
                trailing: Text(
                  c.appVersionLabel,
                  style: GtdText.mono(
                    size: 11.5,
                    color: GtdColors.accent,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Get The Discipline · %100 cihaz içi ve reklamsız disiplin aracı.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: GtdColors.textMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              _settingRow(
                icon: Icons.verified_user_outlined,
                title: 'Gizlilik ve Veri Politikası',
                value: 'Veriler cihazından dışarı çıkmaz · Detayları gör',
                onTap: _openPrivacySheet,
              ),
              const SizedBox(height: 8),
              _settingRow(
                icon: Icons.info_outline_rounded,
                title: 'Sürüm Bilgisini Kopyala',
                value: 'Get The Discipline ${c.appVersionLabel} · Haduva',
                onTap: () => _copy(
                  'Get The Discipline ${c.appVersionLabel}',
                  'Sürüm bilgisi',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _settingRow({
    required IconData icon,
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: GtdColors.bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: GtdColors.borderSubtle),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: GtdColors.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: GtdColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: GtdColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: GtdColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
