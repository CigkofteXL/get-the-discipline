import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/models/gtd_models.dart';
import '../../core/services/native_bridge.dart';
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
  bool _backupBusy = false;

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
    _toast(
      AppL10n.t('$label panoya kopyalandı.', '$label copied to clipboard.'),
    );
  }

  Future<void> _handleExportBackupFile() async {
    if (_backupBusy) return;
    setState(() => _backupBusy = true);
    HapticFeedback.lightImpact();
    final result = await widget.controller.exportBackupToFile();
    if (!mounted) return;
    setState(() => _backupBusy = false);

    switch (result) {
      case BackupFileSaveResult.saved:
        _toast(
          AppL10n.t(
            'Yedek .json dosyası olarak kaydedildi.',
            'Backup saved as a .json file.',
          ),
        );
      case BackupFileSaveResult.cancelled:
        break;
      case BackupFileSaveResult.unsupported:
        _toast(
          AppL10n.t(
            'Dosyaya kaydetme yalnızca Android cihazlarda çalışır. Panoya Kopyala kullanabilirsin.',
            'Saving to a file is Android-only. You can use Copy Backup instead.',
          ),
        );
      case BackupFileSaveResult.error:
        _toast(
          AppL10n.t(
            'Dosya kaydedilemedi. Farklı bir klasör seçerek tekrar dene.',
            'Could not save the file. Try choosing a different folder.',
          ),
        );
    }
  }

  Future<void> _handleImportBackupFile() async {
    if (_backupBusy) return;
    setState(() => _backupBusy = true);
    HapticFeedback.lightImpact();
    final status = await widget.controller.importBackupFromFile();
    if (!mounted) return;
    setState(() => _backupBusy = false);

    switch (status) {
      case BackupFileImportStatus.restored:
        _toast(
          AppL10n.t(
            'Yedek dosyadan başarıyla geri yüklendi.',
            'Backup restored from file successfully.',
          ),
        );
      case BackupFileImportStatus.cancelled:
        break;
      case BackupFileImportStatus.unsupported:
        _toast(
          AppL10n.t(
            'Dosyadan yükleme yalnızca Android cihazlarda çalışır. Metinden Yükle kullanabilirsin.',
            'File restore is Android-only. You can use Paste JSON instead.',
          ),
        );
      case BackupFileImportStatus.invalidFormat:
        _toast(
          AppL10n.t(
            'Geçersiz yedek dosyası. Geçerli bir GTD .json dosyası seç.',
            'Invalid backup file. Choose a valid GTD .json file.',
          ),
        );
    }
  }

  void _addDomain() {
    final raw = _domainController.text.trim();
    if (raw.isEmpty) return;
    widget.controller.addBlockedDomain(raw);
    _domainController.clear();
    if (widget.controller.vpnRunning) {
      _toast(
        AppL10n.t(
          'Site eklendi ve yerel engelleyici güncellendi.',
          'Site added and local blocker updated.',
        ),
      );
    }
  }

  void _addDomainPack(DomainPack pack) {
    HapticFeedback.selectionClick();
    final added = widget.controller.addDomainPack(pack.domains);
    if (added == 0) {
      _toast(
        AppL10n.t(
          '${pack.localizedName} paketindeki tüm siteler zaten listede.',
          'All sites from ${pack.localizedName} are already blocked.',
        ),
      );
    } else {
      _toast(
        AppL10n.t(
          '${pack.localizedName}: $added yeni site listeye eklendi.',
          '${pack.localizedName}: added $added new sites.',
        ),
      );
    }
  }

  void _removeDomain(String domain) {
    final removed = widget.controller.removeBlockedDomain(domain);
    if (!removed && widget.controller.isStrictModeLocked) {
      _toast(
        AppL10n.t(
          'Katı Mod kilitliyken engelli site silinemez.',
          'Blocked sites cannot be removed while Strict Mode is locked.',
        ),
      );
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
      _toast(AppL10n.t('Kriz adımı eklendi.', 'Panic step added.'));
    }
  }

  void _removePanicAction(String action) {
    final removed = widget.controller.removePanicAction(action);
    if (!removed) {
      _toast(
        AppL10n.t(
          'En az 1 kriz adımı kalmalıdır.',
          'At least 1 panic step must remain.',
        ),
      );
    }
  }

  Future<void> _handleAddPanicTile() async {
    final c = widget.controller;
    if (!c.isAndroidNativeSupported) {
      _toast(
        AppL10n.t(
          'Hızlı Ayarlar kutucuğu yalnızca Android cihazlarda çalışır.',
          'Quick Settings tile is only available on Android devices.',
        ),
      );
      return;
    }
    HapticFeedback.lightImpact();
    final added = await c.requestAddPanicTile();
    if (!mounted) return;
    if (added) {
      _toast(
        AppL10n.t(
          '"GTD Kriz Modu" üst bildirim paneline eklendi.',
          '"GTD Panic Mode" added to Quick Settings.',
        ),
      );
    } else {
      _toast(
        AppL10n.t(
          'Üst bildirim panelini indir → Düzenle (kalem) → "GTD Kriz Modu" kutucuğunu yukarı sürükle.',
          'Pull down Quick Settings → Edit → drag "GTD Panic Mode" tile to the top.',
        ),
      );
    }
  }

  Future<void> _handleOpenVpnSettings() async {
    final c = widget.controller;
    if (!c.isAndroidNativeSupported) {
      _toast(
        AppL10n.t(
          'VPN ayarları yalnızca Android cihazlarda açılır.',
          'VPN settings are only available on Android devices.',
        ),
      );
      return;
    }
    HapticFeedback.selectionClick();
    final opened = await c.openVpnSettings();
    if (!mounted) return;
    if (!opened) {
      _toast(
        AppL10n.t(
          'Ayarlar → Ağ ve İnternet → VPN bölümünden Get The Discipline\'i seçebilirsin.',
          'Open Settings → Network & Internet → VPN and select Get The Discipline.',
        ),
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
                  AppL10n.t(
                    'GİZLİLİK VE VERİ POLİTİKASI',
                    'PRIVACY & DATA POLICY',
                  ),
                  style: GtdText.label(color: GtdColors.accent),
                ),
                const SizedBox(height: 10),
                Text(
                  AppL10n.t(
                    'Get The Discipline tamamen çevrimdışı (offline-first) çalışır. Hesap, sunucu veya takip aracı kullanmaz.',
                    'Get The Discipline works completely offline-first. No accounts, no servers, and no trackers.',
                  ),
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: GtdColors.textPrimary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                _privacyPoint(
                  AppL10n.t(
                    'Veriler yalnızca cihazında kalır',
                    'Data stays on your device',
                  ),
                  AppL10n.t(
                    'Sayaçların, görevlerin, takvim kayıtların, notların ve PIN bilgin yalnızca telefonunun yerel hafızasında saklanır.',
                    'Your counters, tasks, calendar logs, notes, and PIN are stored exclusively in local storage on your phone.',
                  ),
                ),
                const SizedBox(height: 10),
                _privacyPoint(
                  AppL10n.t('Yerel VPN engelleyici', 'Local VPN blocker'),
                  AppL10n.t(
                    'İnternet trafiğini hiçbir uzak sunucuya yönlendirmez; yalnızca cihaz içinde engelli alan adlarının DNS sorgularını durdurur.',
                    'Never routes traffic to any remote server; it only filters DNS requests for blocked domains locally on-device.',
                  ),
                ),
                const SizedBox(height: 10),
                _privacyPoint(
                  AppL10n.t(
                    'Erişilebilirlik ve Cihaz Yöneticisi',
                    'Accessibility & Device Admin',
                  ),
                  AppL10n.t(
                    'Yalnızca Katı Mod veya Planlı Kilit aktifken seçtiğin uygulamaları engellemek ve kilidi erken kaldırmayı önlemek için çalışır. Şifre, mesaj veya ekran içeriği kaydedilmez.',
                    'Used solely during Strict Mode or Scheduled Lock to block selected apps and prevent early tampering. No passwords, messages, or screen content are ever logged.',
                  ),
                ),
                const SizedBox(height: 10),
                _privacyPoint(
                  AppL10n.t('Veri kontrolü sende', 'You control your data'),
                  AppL10n.t(
                    'İstediğin an Ayarlar → Yedekleme (JSON) bölümünden tüm verilerini dışa aktarabilir veya uygulamayı kaldırarak tamamen silebilirsin.',
                    'Export all your data anytime via Settings → Backup (JSON), or delete everything by uninstalling the app.',
                  ),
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
                    child: Text(
                      AppL10n.t('TAMAM', 'OK'),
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
        AppL10n.t(
          'Riskli Saat Uyarısı her gün ${insight.reminderTimeLabel} için açıldı.',
          'High-Risk Hour Alert enabled daily at ${insight.reminderTimeLabel}.',
        ),
      );
    } else {
      _toast(
        AppL10n.t(
          'Bildirim izni verilmedi. Uygulama ayarlarından izin ver.',
          'Notification permission denied. Allow it in app settings.',
        ),
      );
    }
  }

  Future<void> _handleToggleVpn() async {
    if (_vpnBusy) return;
    final c = widget.controller;
    if (!c.isAndroidNativeSupported) {
      _toast(
        AppL10n.t(
          'Yerel site engelleyici yalnızca Android cihazlarda çalışır.',
          'Local site blocker is only available on Android devices.',
        ),
      );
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
        AppL10n.t(
          'Yerel site engelleyici aktif (${c.blockedDomains.length} alan adı).',
          'Local site blocker active (${c.blockedDomains.length} domains).',
        ),
      );
    } else if (!wasRunning && !nowRunning) {
      _toast(
        AppL10n.t(
          'VPN izni verilmediği için engelleyici başlatılamadı.',
          'Blocker could not start without VPN permission.',
        ),
      );
    } else if (wasRunning && nowRunning) {
      _toast(
        AppL10n.t(
          'Katı Mod kilitliyken yerel site engelleyici kapatılamaz.',
          'Local site blocker cannot be stopped while Strict Mode is locked.',
        ),
      );
    } else if (wasRunning && !nowRunning) {
      _toast(
        AppL10n.t(
          'Yerel site engelleyici kapatıldı.',
          'Local site blocker stopped.',
        ),
      );
    }
  }

  Future<void> _handleToggleReminder(ReminderConfig reminder, bool value) async {
    final c = widget.controller;
    HapticFeedback.selectionClick();
    final ok = await c.toggleReminder(reminder.id, value);
    if (!mounted) return;
    if (!ok && value) {
      _toast(
        AppL10n.t(
          'Bildirim izni verilmedi. Telefon ayarlarından bildirim iznini aç.',
          'Notification permission denied. Enable notifications in phone settings.',
        ),
      );
      return;
    }
    if (value) {
      _toast(
        AppL10n.t(
          '${reminder.localizedLabel} her gün ${reminder.formattedTime} için ayarlandı.',
          '${reminder.localizedLabel} scheduled daily at ${reminder.formattedTime}.',
        ),
      );
    } else {
      _toast(
        AppL10n.t(
          '${reminder.localizedLabel} kapatıldı.',
          '${reminder.localizedLabel} turned off.',
        ),
      );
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
          ? AppL10n.t(
              '${reminder.localizedLabel} saati $h:$m olarak güncellendi.',
              '${reminder.localizedLabel} updated to $h:$m.',
            )
          : AppL10n.t(
              '${reminder.localizedLabel} saati $h:$m yapıldı (açmak için anahtarı kaydır).',
              '${reminder.localizedLabel} set to $h:$m (toggle switch to enable).',
            ),
    );
  }

  Future<void> _sendTestNotification() async {
    final c = widget.controller;
    if (!c.isAndroidNativeSupported) {
      _toast(
        AppL10n.t(
          'Test bildirimi yalnızca Android cihazlarda çalışır.',
          'Test notifications are only available on Android devices.',
        ),
      );
      return;
    }
    HapticFeedback.lightImpact();
    final sent = await c.sendTestNotification();
    if (!mounted) return;
    _toast(
      sent
          ? AppL10n.t('Test bildirimi gönderildi.', 'Test notification sent.')
          : AppL10n.t(
              'Bildirim izni verilmedi. Uygulama ayarlarından izin ver.',
              'Notification permission denied. Allow it in app settings.',
            ),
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
                setSheet(
                  () => errorText =
                      AppL10n.t('Mevcut PIN hatalı.', 'Current PIN is incorrect.'),
                );
                return;
              }
              if (!RegExp(r'^\d{4}$').hasMatch(newPin)) {
                setSheet(
                  () => errorText = AppL10n.t(
                    'Yeni PIN 4 rakamdan oluşmalıdır.',
                    'New PIN must be 4 digits.',
                  ),
                );
                return;
              }
              if (newPin != confirmPin) {
                setSheet(
                  () => errorText = AppL10n.t(
                    'Yeni PIN tekrarı eşleşmiyor.',
                    'New PIN entries do not match.',
                  ),
                );
                return;
              }
              c.setAppPin(newPin);
              Navigator.of(ctx).pop();
              _toast(
                hasPin
                    ? AppL10n.t(
                        'Uygulama PIN’i güncellendi.',
                        'App PIN updated.',
                      )
                    : AppL10n.t(
                        'Uygulama PIN’i aktif edildi.',
                        'App PIN enabled.',
                      ),
              );
            }

            void removePin() {
              if (!c.verifyAppPin(currentPin)) {
                setSheet(
                  () => errorText = AppL10n.t(
                    'Kaldırmak için mevcut PIN’i gir.',
                    'Enter current PIN to remove it.',
                  ),
                );
                return;
              }
              c.clearAppPin();
              Navigator.of(ctx).pop();
              _toast(
                AppL10n.t(
                  'Uygulama PIN kilidi kaldırıldı.',
                  'App PIN lock removed.',
                ),
              );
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
                          ? AppL10n.t(
                              'UYGULAMA PIN’İNİ DÜZENLE',
                              'EDIT APP PIN',
                            )
                          : AppL10n.t(
                              '4 HANELİ PIN OLUŞTUR',
                              'CREATE 4-DIGIT PIN',
                            ),
                      style: GtdText.label(color: GtdColors.accent),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppL10n.t(
                        'Uygulama açılışında ve arka plandan döndüğünde 4 haneli PIN sorulur.',
                        'A 4-digit PIN will be required when opening or returning to the app.',
                      ),
                      style: const TextStyle(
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
                        decoration: gtdInputDecoration(
                          AppL10n.t('Mevcut 4 haneli PIN', 'Current 4-digit PIN'),
                        ),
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
                      decoration: gtdInputDecoration(
                        AppL10n.t('Yeni 4 haneli PIN', 'New 4-digit PIN'),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      obscureText: true,
                      maxLength: 4,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged: (v) => confirmPin = v,
                      style: const TextStyle(color: GtdColors.textPrimary),
                      decoration: gtdInputDecoration(
                        AppL10n.t('Yeni PIN (Tekrar)', 'Confirm New PIN'),
                      ),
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
                          hasPin
                              ? AppL10n.t('PIN’İ GÜNCELLE', 'UPDATE PIN')
                              : AppL10n.t('PIN’İ KAYDET', 'SAVE PIN'),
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
                          child: Text(
                            AppL10n.t('PIN Kilidini Kaldır', 'Remove PIN Lock'),
                          ),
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
                          AppL10n.t(
                            'YEDEKTEN GERİ YÜKLE (JSON)',
                            'RESTORE FROM BACKUP (JSON)',
                          ),
                          style: GtdText.label(color: GtdColors.accent),
                        ),
                        TextButton(
                          onPressed: () async {
                            final data = await Clipboard.getData(
                              Clipboard.kTextPlain,
                            );
                            final clip = data?.text?.trim() ?? '';
                            if (clip.isEmpty) {
                              _toast(
                                AppL10n.t(
                                  'Panoda metin bulunamadı.',
                                  'No text found in clipboard.',
                                ),
                              );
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
                          child: Text(
                            AppL10n.t('Panodan Yapıştır', 'Paste Clipboard'),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppL10n.t(
                        'Daha önce kopyaladığın GTD JSON yedeğini buraya yapıştır. Mevcut kayıtların yerine geçer.',
                        'Paste a previously copied GTD JSON backup here. It will replace your current local data.',
                      ),
                      style: const TextStyle(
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
                                  _toast(
                                    AppL10n.t(
                                      'Yedek başarıyla geri yüklendi.',
                                      'Backup restored successfully.',
                                    ),
                                  );
                                } else {
                                  _toast(
                                    AppL10n.t(
                                      'Geçersiz yedek formatı. Tam JSON metnini yapıştırdığından emin ol.',
                                      'Invalid backup format. Make sure you pasted the full JSON text.',
                                    ),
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
                          busy
                              ? AppL10n.t('YÜKLENİYOR...', 'RESTORING...')
                              : AppL10n.t('GERİ YÜKLE', 'RESTORE'),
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
    _toast(
      AppL10n.t('Başlangıç tarihi güncellendi.', 'Start date updated.'),
    );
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
                    AppL10n.t('ANA TETİKLEYİCİLER', 'PRIMARY TRIGGERS'),
                    style: GtdText.label(color: GtdColors.accent),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppL10n.t(
                      'Seni en çok zorlayan durumları seç. Serin sıfırlanmaz.',
                      'Select the situations that challenge you most. Your streak is not affected.',
                    ),
                    style: const TextStyle(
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
                            AppL10n.translateTrigger(trigger),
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
                        _toast(
                          AppL10n.t(
                            'Tetikleyiciler güncellendi.',
                            'Triggers updated.',
                          ),
                        );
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
                        AppL10n.t('KAYDET', 'SAVE'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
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
    String draft = widget.controller.localizedManifesto;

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
                AppL10n.t('NEDEN BAŞLADIM?', 'WHY I STARTED'),
                style: GtdText.label(color: GtdColors.accent),
              ),
              const SizedBox(height: 6),
              Text(
                AppL10n.t(
                  'Ana sayfada ve kriz anında karşına çıkacak ana notun.',
                  'Your core note shown on Home and in Panic Mode.',
                ),
                style: const TextStyle(
                  fontSize: 12,
                  color: GtdColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                initialValue: widget.controller.localizedManifesto,
                maxLines: 4,
                onChanged: (v) => draft = v,
                style: const TextStyle(
                  color: GtdColors.textPrimary,
                  height: 1.5,
                ),
                decoration: gtdInputDecoration(
                  AppL10n.t('Neden başladın?', 'Why did you start?'),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    widget.controller.updateManifesto(draft);
                    Navigator.of(ctx).pop();
                    _toast(
                      AppL10n.t('Ana not güncellendi.', 'Core note updated.'),
                    );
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
                    AppL10n.t('KAYDET', 'SAVE'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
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

  Widget _buildLanguageCard(GtdController c) {
    final options = [
      (code: 'system', label: AppL10n.t('Sistem', 'System')),
      (code: 'tr', label: 'Türkçe'),
      (code: 'en', label: 'English'),
    ];
    return GtdCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GtdSectionHeader(
            title: AppL10n.t('DİL / LANGUAGE', 'LANGUAGE / DİL'),
            trailing: Text(
              AppL10n.isEnglish ? 'EN' : 'TR',
              style: GtdText.mono(
                size: 11.5,
                color: GtdColors.accent,
                letterSpacing: 0.6,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: options.map((opt) {
              final selected = c.languageCode == opt.code;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      c.setLanguageCode(opt.code);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? GtdColors.accent : GtdColors.bg,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: selected
                              ? GtdColors.accent
                              : GtdColors.borderSubtle,
                        ),
                      ),
                      child: Text(
                        opt.label,
                        style: TextStyle(
                          fontSize: 12,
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
            }).toList(),
          ),
        ],
      ),
    );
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

        // Language selector (System / TR / EN)
        _buildLanguageCard(c),
        const SizedBox(height: 16),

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
                title: AppL10n.t('YEREL SİTE ENGELLEYİCİ', 'LOCAL SITE BLOCKER'),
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
                        ? (strictLocked
                            ? AppL10n.t('KİLİTLİ', 'LOCKED')
                            : AppL10n.t('AKTİF', 'ACTIVE'))
                        : AppL10n.t('KAPALI', 'OFF'),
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
                                ? AppL10n.t(
                                    'Özel liste korunuyor',
                                    'Custom blocklist active',
                                  )
                                : AppL10n.t(
                                    'Yerel VPN engelleyiciyi aç',
                                    'Enable local VPN blocker',
                                  ),
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: GtdColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            c.vpnRunning
                                ? AppL10n.t(
                                    '${domains.length} site · ${c.vpnBlockedCount} istek engellendi',
                                    '${domains.length} sites · ${c.vpnBlockedCount} requests blocked',
                                  )
                                : AppL10n.t(
                                    '${domains.length} site engellenmeye hazır',
                                    '${domains.length} sites ready to block',
                                  ),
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
                  title: AppL10n.t(
                    'Her Zaman Açık VPN Ayarları',
                    'Always-On VPN Settings',
                  ),
                  value: AppL10n.t(
                    'Telefon yeniden başlayınca engelleyici otomatik açılsın',
                    'Keep the blocker running automatically after reboot',
                  ),
                  onTap: _handleOpenVpnSettings,
                ),
              ],
              const SizedBox(height: 10),
              Text(
                c.isAndroidNativeSupported
                    ? AppL10n.t(
                        'Dışarıya veri göndermez; yalnızca cihaz içi DNS sorgularını filtreler. Çalışması için Android Ayarlar → Özel DNS seçeneğini Kapalı veya Otomatik yap. Opera dahili VPN veya tarayıcı içi güvenli DNS (DoH) bu katmanı atlayabilir.',
                        'Never sends data externally; filters DNS queries strictly on-device. Set Android Private DNS to Off or Automatic for it to work. Built-in browser VPNs or DoH may bypass this layer.',
                      )
                    : AppL10n.t(
                        'Yerel VPN engelleyici yalnızca Android cihazda çalışır. Aşağıdaki listeyi yine de düzenleyip hosts olarak kopyalayabilirsin.',
                        'Local VPN blocker is Android-only. You can still edit the list below and copy it as a hosts block.',
                      ),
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
              GtdSectionHeader(
                title: AppL10n.t('ÖZEL ENGELLEME LİSTESİ', 'CUSTOM BLOCKLIST'),
              ),
              const SizedBox(height: 6),
              Text(
                strictLocked
                    ? AppL10n.t(
                        'Katı Mod kilitli: yeni site veya paket ekleyebilirsin ama mevcut siteleri silemezsin.',
                        'Strict Mode locked: you can add new sites or packs, but cannot delete existing ones.',
                      )
                    : AppL10n.t(
                        'Eklediğin siteler (ve alt domainleri) yukarıdaki yerel engelleyici açıkken anında engellenir.',
                        'Sites (and their subdomains) are blocked immediately while the local blocker is active.',
                      ),
                style: TextStyle(
                  fontSize: 11.5,
                  color: strictLocked ? GtdColors.accent : GtdColors.textMuted,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                AppL10n.t('HAZIR PAKET EKLE', 'ADD PRESET PACK'),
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
                        allAdded
                            ? '✓ ${pack.localizedName}'
                            : '+ ${pack.localizedName}',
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
                      decoration: gtdInputDecoration(
                        AppL10n.t(
                          'Domain ekle (örn. youtube.com)',
                          'Add domain (e.g. youtube.com)',
                        ),
                      ),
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
                Text(
                  AppL10n.t(
                    'Liste boş. Engellemek istediğin site adresini yukarıdan ekle.',
                    'List is empty. Add a website above to block it.',
                  ),
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: GtdColors.textMuted,
                  ),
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
                          _copy(
                            hostsText,
                            AppL10n.t('hosts bloğu', 'Hosts block'),
                          );
                        },
                  icon: const Icon(Icons.terminal_rounded, size: 15),
                  label: Text(
                    AppL10n.t('Hosts Bloğunu Kopyala', 'Copy Hosts Block'),
                    style: const TextStyle(fontSize: 12.5),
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
              GtdSectionHeader(
                title: AppL10n.t('GİZLİLİK VE KİLİT', 'PRIVACY & LOCK'),
              ),
              const SizedBox(height: 12),
              _settingRow(
                icon: c.hasAppPin
                    ? Icons.pin_rounded
                    : Icons.lock_open_rounded,
                title: AppL10n.t('Uygulama PIN Kilidi', 'App PIN Lock'),
                value: c.hasAppPin
                    ? AppL10n.t(
                        'Aktif (4 haneli PIN) · Değiştir veya kaldır',
                        'Active (4-digit PIN) · Change or remove',
                      )
                    : AppL10n.t(
                        'Kapalı · Açılışta 4 haneli PIN sor',
                        'Off · Require 4-digit PIN on launch',
                      ),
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppL10n.t('Gizli Görünüm', 'Discreet Mode'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: GtdColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppL10n.t(
                              'Başlığı "GTD" yapar ve ana notu dokunana kadar gizler.',
                              'Changes the header to "GTD" and hides your core note until tapped.',
                            ),
                            style: const TextStyle(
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

        // Backup & Restore (JSON File + Clipboard)
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GtdSectionHeader(
                title: AppL10n.t('YEDEKLEME (JSON)', 'BACKUP (JSON)'),
              ),
              const SizedBox(height: 6),
              Text(
                AppL10n.t(
                  'Tüm sayaçlarını, takvimini, görevlerini ve ayarlarını doğrudan .json dosyası olarak kaydedip istediğin zaman geri yükleyebilirsin.',
                  'Save all your counters, calendar, tasks, and settings directly as a .json file and restore them anytime.',
                ),
                style: const TextStyle(
                  fontSize: 11.5,
                  color: GtdColors.textMuted,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _backupBusy ? null : _handleExportBackupFile,
                      icon: const Icon(Icons.save_alt_rounded, size: 16),
                      label: Text(
                        AppL10n.t('Dosya Kaydet', 'Save File'),
                        style: const TextStyle(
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
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _backupBusy ? null : _handleImportBackupFile,
                      icon: const Icon(Icons.folder_open_rounded, size: 16),
                      label: Text(
                        AppL10n.t('Dosyadan Yükle', 'Load File'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: GtdColors.accent,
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
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _backupBusy
                          ? null
                          : () {
                              final json = c.exportBackupJson();
                              _copy(
                                json,
                                AppL10n.t('JSON yedeği', 'JSON backup'),
                              );
                            },
                      icon: const Icon(Icons.copy_rounded, size: 14),
                      label: Text(
                        AppL10n.t('Panoya Kopyala', 'Copy JSON'),
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: GtdColors.textSecondary,
                        side: const BorderSide(color: GtdColors.borderSubtle),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _backupBusy ? null : _openImportBackupSheet,
                      icon: const Icon(Icons.paste_rounded, size: 14),
                      label: Text(
                        AppL10n.t('Metinden Yükle', 'Paste JSON'),
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: GtdColors.textSecondary,
                        side: const BorderSide(color: GtdColors.borderSubtle),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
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
              GtdSectionHeader(
                title: AppL10n.t('HATIRLATICILAR', 'REMINDERS'),
              ),
              const SizedBox(height: 6),
              Text(
                AppL10n.t(
                  'Saate dokunarak zamanı değiştir, anahtarla açıp kapat. Telefon yeniden başlasa da kayıtlı kalır.',
                  'Tap the time to edit, toggle to enable. Persists across phone restarts.',
                ),
                style: const TextStyle(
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
                              r.localizedLabel,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: GtdColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              r.localizedBody,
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
                  label: Text(
                    AppL10n.t(
                      'Test Bildirimi Gönder',
                      'Send Test Notification',
                    ),
                    style: const TextStyle(fontSize: 12.5),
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
                    ? '${AppL10n.t('SAYAÇ VE TERCİHLER', 'COUNTER & PREFERENCES')} · ${active.localizedName.toUpperCase()}'
                    : AppL10n.t('SAYAÇ VE TERCİHLER', 'COUNTER & PREFERENCES'),
              ),
              const SizedBox(height: 12),
              _settingRow(
                icon: Icons.schedule_rounded,
                title: AppL10n.t(
                  'Başlangıç Tarihi ve Saati',
                  'Start Date & Time',
                ),
                value: _formatDate(c.streakStart),
                onTap: _pickStreakStart,
              ),
              const SizedBox(height: 8),
              _settingRow(
                icon: Icons.bolt_rounded,
                title: AppL10n.t('Ana Tetikleyiciler', 'Primary Triggers'),
                value: c.primaryTriggers
                    .map(AppL10n.translateTrigger)
                    .join(', '),
                onTap: _openTriggersSheet,
              ),
              const SizedBox(height: 8),
              _settingRow(
                icon: Icons.edit_note_rounded,
                title: AppL10n.t(
                  'Neden Başladım? (Ana Not)',
                  'Why I Started (Core Note)',
                ),
                value: c.discreetMode ? '••••••••' : c.localizedManifesto,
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
                title: AppL10n.t(
                  'KRİZ MODU VE HIZLI KISAYOL',
                  'PANIC MODE & SHORTCUT',
                ),
                trailing: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    c.resetPanicActions();
                    _toast(
                      AppL10n.t(
                        'Kriz adımları varsayılana döndürüldü.',
                        'Panic steps reset to defaults.',
                      ),
                    );
                  },
                  child: Text(
                    AppL10n.t('Sıfırla', 'Reset'),
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: GtdColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _settingRow(
                icon: Icons.flash_on_rounded,
                title: AppL10n.t(
                  'Hızlı Ayarlar Kriz Kutucuğu',
                  'Quick Settings Panic Tile',
                ),
                value: AppL10n.t(
                  'Üst bildirim panelinden tek dokunuşla Kriz Modu’nu aç',
                  'Launch Panic Mode with one tap from Quick Settings',
                ),
                onTap: _handleAddPanicTile,
              ),
              const SizedBox(height: 14),
              Text(
                AppL10n.t(
                  'KRİZ ANINDA UYGULANACAK ADIMLAR',
                  'PANIC ACTION CHECKLIST',
                ),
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
                        AppL10n.t(
                          'Örn: Abdest al veya dışarı yürüyüşe çık',
                          'e.g. Take a cold shower or go for a walk',
                        ),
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
                          AppL10n.translateDefaultText(step),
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
              GtdSectionHeader(
                title: AppL10n.t('BIRAKMA SEBEPLERİM', 'MY REASONS'),
              ),
              const SizedBox(height: 6),
              Text(
                AppL10n.t(
                  'Kriz Modu açıldığında bu sebepler sırayla karşına çıkar.',
                  'These reasons rotate on screen when you open Panic Mode.',
                ),
                style: const TextStyle(fontSize: 12, color: GtdColors.textMuted),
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
                      decoration: gtdInputDecoration(
                        AppL10n.t(
                          'Yeni bir sebep ekle...',
                          'Add a new reason...',
                        ),
                      ),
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
                Text(
                  AppL10n.t('Henüz sebep eklenmedi.', 'No reasons added yet.'),
                  style: const TextStyle(
                    fontSize: 13,
                    color: GtdColors.textMuted,
                  ),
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
                            AppL10n.translateDefaultText(r),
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
                title: AppL10n.t('DNS ENGELLEME (HAZIR)', 'DNS BLOCKING'),
                trailing: Text(
                  AppL10n.t('Ücretsiz', 'Free'),
                  style: GtdText.label(
                    size: 10,
                    color: GtdColors.accent,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppL10n.t(
                  'Yerel VPN engelleyici yerine tüm yetişkin sitelerini sistem genelinde filtrelemek istersen:\n'
                      'Android: Ayarlar → Ağ ve İnternet → Özel DNS alanına adresi yapıştır.',
                  'To filter adult sites system-wide instead of using the local VPN:\n'
                      'Android: paste the hostname in Settings → Network & Internet → Private DNS.',
                ),
                style: const TextStyle(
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
                              dns.localizedName,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: GtdColors.textPrimary,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () =>
                                _copy(dns.privateDnsHost, dns.localizedName),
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
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.copy_rounded,
                                    size: 12,
                                    color: GtdColors.accent,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    AppL10n.t('Kopyala', 'Copy'),
                                    style: const TextStyle(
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
                        dns.localizedDescription,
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
                    ? '${AppL10n.t('TETİKLEYİCİ ANALİZİ', 'TRIGGER ANALYSIS')} · ${active.localizedName.toUpperCase()}'
                    : AppL10n.t('TETİKLEYİCİ ANALİZİ', 'TRIGGER ANALYSIS'),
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
                        AppL10n.translateTrigger(t),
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
                        AppL10n.t('EN RİSKLİ SAAT DİLİMİ', 'HIGHEST-RISK WINDOW'),
                        style: GtdText.label(
                          size: 9.5,
                          color: GtdColors.danger,
                          letterSpacing: 1.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        AppL10n.t(
                          'En çok ${riskyHour.windowLabel} arasında zorlanıyorsun (${riskyHour.count}/${riskyHour.totalRelapses} kayıt · %${riskyHour.percentage}).',
                          'You struggle most between ${riskyHour.windowLabel} (${riskyHour.count}/${riskyHour.totalRelapses} logs · ${riskyHour.percentage}%).',
                        ),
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
                            AppL10n.t(
                              'Bu saate uyarı kur (${riskyHour.reminderTimeLabel})',
                              'Set alert before this window (${riskyHour.reminderTimeLabel})',
                            ),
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
                Text(
                  AppL10n.t(
                    'Henüz sıfırlama kaydı yok. Temiz ilerliyorsun.',
                    'No reset logs yet. You are staying clean.',
                  ),
                  style: const TextStyle(
                    fontSize: 13,
                    color: GtdColors.textSecondary,
                  ),
                )
              else
                ...sortedTriggers.map((entry) {
                  final ratio = entry.value / relapses.length;
                  final pct = (ratio * 100).round();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              AppL10n.translateTrigger(entry.key),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: GtdColors.textPrimary,
                              ),
                            ),
                            Text(
                              AppL10n.t(
                                '${entry.value} kez · %$pct',
                                '${entry.value}x · $pct%',
                              ),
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
                    ? '${AppL10n.t('HEDEFLER', 'MILESTONES')} · ${active.localizedName.toUpperCase()}'
                    : AppL10n.t('HEDEFLER', 'MILESTONES'),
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
                          '${m.days}${AppL10n.dayUnitShort().toUpperCase()}',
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
                              m.localizedTitle,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: unlocked
                                    ? GtdColors.textPrimary
                                    : GtdColors.textSecondary,
                              ),
                            ),
                            Text(
                              m.localizedSubtitle,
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
                    ? '${AppL10n.t('SIFIRLAMA GEÇMİŞİ', 'RESET HISTORY')} · ${active.localizedName.toUpperCase()}'
                    : AppL10n.t('SIFIRLAMA GEÇMİŞİ', 'RESET HISTORY'),
              ),
              const SizedBox(height: 12),
              if (relapses.isEmpty)
                Text(
                  AppL10n.t(
                    'Temiz sayfa. Hiç sıfırlama kaydı bulunmuyor.',
                    'Clean slate. No reset entries recorded.',
                  ),
                  style: const TextStyle(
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
                              r.localizedTrigger,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: GtdColors.danger,
                              ),
                            ),
                            Text(
                              AppL10n.t(
                                'Şiddet ${r.intensity}/5 · ${r.lostStreakDays}g seri',
                                'Intensity ${r.intensity}/5 · ${r.lostStreakDays}d streak',
                              ),
                              style: const TextStyle(
                                fontSize: 11,
                                color: GtdColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          r.localizedNote,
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
                title: AppL10n.t('HAKKINDA VE GİZLİLİK', 'ABOUT & PRIVACY'),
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
              Text(
                AppL10n.t(
                  'Get The Discipline · %100 cihaz içi ve reklamsız disiplin aracı.',
                  'Get The Discipline · 100% on-device, ad-free discipline toolkit.',
                ),
                style: const TextStyle(
                  fontSize: 11.5,
                  color: GtdColors.textMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              _settingRow(
                icon: Icons.verified_user_outlined,
                title: AppL10n.t(
                  'Gizlilik ve Veri Politikası',
                  'Privacy & Data Policy',
                ),
                value: AppL10n.t(
                  'Veriler cihazından dışarı çıkmaz · Detayları gör',
                  'Your data never leaves your device · View details',
                ),
                onTap: _openPrivacySheet,
              ),
              const SizedBox(height: 8),
              _settingRow(
                icon: Icons.info_outline_rounded,
                title: AppL10n.t(
                  'Sürüm Bilgisini Kopyala',
                  'Copy Version Info',
                ),
                value: 'Get The Discipline ${c.appVersionLabel} · Haduva',
                onTap: () => _copy(
                  'Get The Discipline ${c.appVersionLabel}',
                  AppL10n.t('Sürüm bilgisi', 'Version info'),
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
