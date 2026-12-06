import 'dart:ui';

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

  @override
  void dispose() {
    _domainController.dispose();
    super.dispose();
  }

  void _copy(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label panoya kopyalandı.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _addDomain() {
    final raw = _domainController.text.trim();
    if (raw.isEmpty) return;
    widget.controller.addBlockedDomain(raw);
    _domainController.clear();
  }

  String _formatDate(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}.${two(dt.month)}.${dt.year} • ${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final relapses = c.relapses;
    final domains = c.blockedDomains;

    final Map<String, int> triggerCounts = {};
    for (final r in relapses) {
      triggerCounts[r.trigger] = (triggerCounts[r.trigger] ?? 0) + 1;
    }
    final sortedTriggers = triggerCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      children: [
        // DNS Shield Card
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'DNS KALKANI (ÜCRETSİZ ENGELLEME)',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                  color: GtdColors.gold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Android: Ayarlar → Ağ ve İnternet → Özel DNS alanına adresi yapıştır.\n'
                'Fedora: Ağ Ayarları → IPv4 DNS alanına IP adresini gir.',
                style: TextStyle(
                  fontSize: 12,
                  color: GtdColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              ...kDnsProviders.map((dns) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: GtdColors.bg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: GtdColors.border),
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
                                color: GtdColors.surfaceElevated,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: GtdColors.borderStrong),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.copy_rounded,
                                    size: 13,
                                    color: GtdColors.gold,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Kopyala',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: GtdColors.gold,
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
                        '${dns.privateDnsHost}  •  ${dns.ipv4}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: GtdColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        dns.description,
                        style: const TextStyle(
                          fontSize: 11,
                          color: GtdColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Custom Domain Blocklist + /etc/hosts export
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ÖZEL ENGELLEME LİSTESİ (/etc/hosts)',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                  color: GtdColors.textSecondary,
                ),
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
                      decoration: gtdInputDecoration('Domain ekle (örn. example.com)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _addDomain,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: GtdColors.textPrimary,
                      foregroundColor: GtdColors.bg,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Icon(Icons.add, size: 20),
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
                      border: Border.all(color: GtdColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          d,
                          style: const TextStyle(
                            fontSize: 12,
                            color: GtdColors.textPrimary,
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
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    final hostsText = domains
                        .map((d) => '0.0.0.0 $d\n0.0.0.0 www.$d')
                        .join('\n');
                    _copy(hostsText, '/etc/hosts bloğu');
                  },
                  icon: const Icon(Icons.terminal_rounded, size: 16),
                  label: const Text('Linux /etc/hosts Bloğunu Kopyala'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: GtdColors.blue,
                    side: BorderSide(
                      color: GtdColors.blue.withValues(alpha: 0.45),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Trigger Analysis
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'TETİKLEYİCİ ANALİZİ',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                  color: GtdColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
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
                              '${entry.value} kez • %${(ratio * 100).round()}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: GtdColors.textSecondary,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 5,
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
        const SizedBox(height: 12),

        // Milestones
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'KİLOMETRE TAŞLARI',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                  color: GtdColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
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
                              ? GtdColors.gold.withValues(alpha: 0.16)
                              : GtdColors.bg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: unlocked ? GtdColors.gold : GtdColors.border,
                          ),
                        ),
                        child: Text(
                          '${m.days}G',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: unlocked
                                ? GtdColors.gold
                                : GtdColors.textMuted,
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
                        size: 18,
                        color: unlocked ? GtdColors.gold : GtdColors.textMuted,
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Relapse History
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SIFIRLAMA GEÇMİŞİ',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                  color: GtdColors.textSecondary,
                ),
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
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: GtdColors.bg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: GtdColors.border),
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
                              'Şiddet ${r.intensity}/5 • ${r.lostStreakDays}g seri',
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
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _formatDate(r.date),
                          style: const TextStyle(
                            fontSize: 10,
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
      ],
    );
  }
}
