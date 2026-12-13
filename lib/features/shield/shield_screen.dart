import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models/gtd_models.dart';
import '../../core/state/gtd_controller.dart';
import '../../core/theme/app_theme.dart';

class ShieldScreen extends StatefulWidget {
  const ShieldScreen({super.key, required this.controller});

  final GtdController controller;

  @override
  State<ShieldScreen> createState() => _ShieldScreenState();
}

class _ShieldScreenState extends State<ShieldScreen> {
  final TextEditingController _domainController = TextEditingController();
  final TextEditingController _reasonController = TextEditingController();

  @override
  void dispose() {
    _domainController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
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
  }

  void _addReason() {
    final raw = _reasonController.text.trim();
    if (raw.isEmpty) return;
    widget.controller.addReason(raw);
    _reasonController.clear();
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

  String _formatDate(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}.${two(dt.month)}.${dt.year} · ${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final relapses = c.relapses;
    final domains = c.blockedDomains;
    final reasons = c.reasons;

    final Map<String, int> triggerCounts = {};
    for (final r in relapses) {
      triggerCounts[r.trigger] = (triggerCounts[r.trigger] ?? 0) + 1;
    }
    final sortedTriggers = triggerCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 108),
      children: [
        // Counter & Preferences (replaces replay onboarding)
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GtdSectionHeader(title: 'SAYAÇ VE TERCİHLER'),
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
                value: c.manifesto,
                onTap: _openMainNoteSheet,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Personal Reasons (shown inside Panic Mode)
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
                title: 'DNS ENGELLEME',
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
                'Android: Ayarlar → Ağ ve İnternet → Özel DNS alanına adresi yapıştır.\n'
                'Bilgisayar: Ağ Ayarları → IPv4 DNS alanına IP adresini gir.',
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

        // Custom Domain Blocklist + /etc/hosts export
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GtdSectionHeader(title: 'ÖZEL ENGELLEME LİSTESİ'),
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
                          gtdInputDecoration('Domain ekle (örn. example.com)'),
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
                          onTap: () => c.removeBlockedDomain(d),
                          child: const Icon(
                            Icons.close_rounded,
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
                  onPressed: () {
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

        // Trigger Analysis
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GtdSectionHeader(title: 'TETİKLEYİCİ ANALİZİ'),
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
              const GtdSectionHeader(title: 'HEDEFLER'),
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
                          color: unlocked
                              ? GtdColors.accentSoft
                              : GtdColors.bg,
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
              const GtdSectionHeader(title: 'SIFIRLAMA GEÇMİŞİ'),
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
