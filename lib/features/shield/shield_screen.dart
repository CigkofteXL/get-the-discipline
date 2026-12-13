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

  void _toast(String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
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

  Future<void> _pickStreakStartDateTime() async {
    final now = DateTime.now();
    final current = widget.controller.streakStart;

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: current.isAfter(now) ? now : current,
      firstDate: now.subtract(const Duration(days: 3650)),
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
      initialTime: TimeOfDay.fromDateTime(current),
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
    _toast('Başlangıç tarihi güncellendi.');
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
        // General Settings (replaces reopening onboarding)
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GtdSectionHeader(title: 'TEMEL AYARLAR'),
              const SizedBox(height: 12),
              InkWell(
                onTap: _pickStreakStartDateTime,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: GtdColors.bg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: GtdColors.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 18,
                        color: GtdColors.accent,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Başlangıç Tarihi',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: GtdColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _formatDate(c.streakStart),
                              style: GtdText.mono(
                                size: 11.5,
                                color: GtdColors.textSecondary,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Text(
                        'Değiştir',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: GtdColors.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text('ANA TETİKLEYİCİLERİN', style: GtdText.label(size: 10)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kTriggers.map((trigger) {
                  final selected = c.primaryTriggers.contains(trigger);
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      c.togglePrimaryTrigger(trigger);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? GtdColors.accentSoft : GtdColors.bg,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: selected
                              ? GtdColors.accent
                              : GtdColors.borderSubtle,
                        ),
                      ),
                      child: Text(
                        trigger,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? GtdColors.accent
                              : GtdColors.textSecondary,
                        ),
                      ),
                    ),
                  );
                }).toList(),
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

        // DNS Block Guide Card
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
              const SizedBox(height: 6),
              const Text(
                'Not: Şimdilik yalnızca liste olarak kaydedilir. Android içi otomatik site engelleme yerel VPN servisi ile eklenecek.',
                style: TextStyle(fontSize: 11.5, color: GtdColors.textMuted),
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
                          gtdInputDecoration('Site ekle (örn. example.com)'),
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
                    _copy(hostsText, 'hosts listesi');
                  },
                  icon: const Icon(Icons.copy_all_rounded, size: 15),
                  label: const Text(
                    'Hosts Listesi Olarak Kopyala',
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
              if (sortedTriggers.isEmpty)
                const Text(
                  'Henüz bozulma kaydı yok. Temiz ilerliyorsun.',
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
              const GtdSectionHeader(title: 'BOZULMA GEÇMİŞİ'),
              const SizedBox(height: 12),
              if (relapses.isEmpty)
                const Text(
                  'Temiz sayfa. Hiç bozulma kaydı bulunmuyor.',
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
}
