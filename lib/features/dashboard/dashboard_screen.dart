import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models/gtd_models.dart';
import '../../core/state/gtd_controller.dart';
import '../../core/theme/app_theme.dart';
import 'widgets/streak_ring.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onOpenProtocolTab,
  });

  final GtdController controller;
  final VoidCallback onOpenProtocolTab;

  void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  void _openRelapseSheet(BuildContext context) {
    String selectedTrigger = kTriggers.first;
    int intensity = 3;
    String note = '';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: GtdColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: GtdColors.borderStrong),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'BOZULMA ANALİZ KAYDI',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                        color: GtdColors.danger,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Sebebi tespit et, zayıf noktayı kapat ve yeni seriye başla.',
                      style: TextStyle(
                        fontSize: 13,
                        color: GtdColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: kTriggers.map((trigger) {
                        final selected = trigger == selectedTrigger;
                        return GestureDetector(
                          onTap: () => setSheet(() => selectedTrigger = trigger),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? GtdColors.danger.withValues(alpha: 0.18)
                                  : GtdColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: selected
                                    ? GtdColors.danger
                                    : GtdColors.border,
                              ),
                            ),
                            child: Text(
                              trigger,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? GtdColors.textPrimary
                                    : GtdColors.textSecondary,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'DÜRTÜ ŞİDDETİ',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.3,
                            color: GtdColors.textSecondary,
                          ),
                        ),
                        Text(
                          '$intensity / 5',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: GtdColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: intensity.toDouble(),
                      min: 1,
                      max: 5,
                      divisions: 4,
                      activeColor: GtdColors.danger,
                      onChanged: (v) => setSheet(() => intensity = v.round()),
                    ),
                    TextFormField(
                      maxLines: 3,
                      onChanged: (v) => note = v,
                      style: const TextStyle(color: GtdColors.textPrimary),
                      decoration: gtdInputDecoration(
                        'Bir dahaki sefere neyi farklı yapacaksın?',
                        focusColor: GtdColors.danger,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: GtdColors.textSecondary,
                              side: const BorderSide(color: GtdColors.border),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: const Text('Vazgeç'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              controller.recordRelapse(
                                trigger: selectedTrigger,
                                intensity: intensity,
                                note: note,
                              );
                              Navigator.of(ctx).pop();
                              _toast(context, 'Kayıt alındı. Yeni seri şimdi başladı.');
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: GtdColors.danger,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: const Text(
                              'Kaydet ve Sıfırla',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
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

  void _openManifestoSheet(BuildContext context) {
    String draft = controller.manifesto;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: GtdColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: GtdColors.borderStrong),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'KİŞİSEL MANİFESTO',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                  color: GtdColors.gold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Bu cümle kriz anında doğrudan karşına çıkar. Net ve ciddi yaz.',
                style: TextStyle(fontSize: 12, color: GtdColors.textSecondary),
              ),
              const SizedBox(height: 14),
              TextFormField(
                initialValue: controller.manifesto,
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
                    controller.updateManifesto(draft);
                    Navigator.of(ctx).pop();
                    _toast(context, 'Manifesto güncellendi.');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GtdColors.textPrimary,
                    foregroundColor: GtdColors.bg,
                    padding: const EdgeInsets.symmetric(vertical: 14),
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

  @override
  Widget build(BuildContext context) {
    final elapsed = controller.elapsed;
    final days = elapsed.inDays;
    final hours = elapsed.inHours % 24;
    final minutes = elapsed.inMinutes % 60;
    final seconds = elapsed.inSeconds % 60;
    String two(int n) => n.toString().padLeft(2, '0');

    final tasks = controller.tasks;
    final completed = tasks.where((t) => t.isDone).length;
    final ratio = tasks.isEmpty ? 0.0 : completed / tasks.length;
    final nextM = controller.nextMilestone;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      children: [
        GtdCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'TEMİZ SÜRE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.7,
                      color: GtdColors.textSecondary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: GtdColors.gold.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: GtdColors.gold.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      controller.currentRank.title,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: GtdColors.gold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              StreakRing(
                progress: controller.nextMilestoneProgress,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$days',
                      style: const TextStyle(
                        fontSize: 56,
                        fontWeight: FontWeight.w800,
                        height: 1,
                        color: GtdColors.textPrimary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'GÜN',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2.0,
                        color: GtdColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: GtdColors.bg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: GtdColors.border),
                      ),
                      child: Text(
                        '${two(hours)}:${two(minutes)}:${two(seconds)}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.3,
                          color: GtdColors.textPrimary,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Sonraki hedef: ${nextM.title} (${nextM.days}g)',
                    style: const TextStyle(
                      fontSize: 12,
                      color: GtdColors.textSecondary,
                    ),
                  ),
                  Text(
                    '%${(controller.nextMilestoneProgress * 100).round()}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: GtdColors.gold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: controller.nextMilestoneProgress,
                  minHeight: 4,
                  backgroundColor: GtdColors.bg,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(GtdColors.gold),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _openRelapseSheet(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: GtdColors.textSecondary,
                        side: const BorderSide(color: GtdColors.borderStrong),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Sıfırla / Analiz',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        controller.recordConqueredUrge();
                        _toast(context, 'Dürtü yenildi! (+25 XP)');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: GtdColors.textPrimary,
                        foregroundColor: GtdColors.bg,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Dürtüyü Yendim',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Daily Pledge
        GestureDetector(
          onTap: () {
            if (controller.isDailyPledgeLocked) return;
            HapticFeedback.mediumImpact();
            controller.lockDailyPledge();
            _toast(context, 'Bugünün yemini kilitlendi (+50 XP)');
          },
          child: GtdCard(
            borderColor: controller.isDailyPledgeLocked
                ? GtdColors.emerald.withValues(alpha: 0.55)
                : null,
            child: Row(
              children: [
                Icon(
                  controller.isDailyPledgeLocked
                      ? Icons.verified_rounded
                      : Icons.fingerprint_rounded,
                  color: controller.isDailyPledgeLocked
                      ? GtdColors.emerald
                      : GtdColors.textPrimary,
                  size: 26,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        controller.isDailyPledgeLocked
                            ? 'BUGÜNÜN YEMİNİ VERİLDİ'
                            : 'GÜNLÜK SÖZ VER (+50 XP)',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.3,
                          color: controller.isDailyPledgeLocked
                              ? GtdColors.emerald
                              : GtdColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        controller.isDailyPledgeLocked
                            ? 'Bugün temiz ve odaklı kalma sözün kayıt altında.'
                            : 'Bugün dürtülerine yenilmeyeceğine söz ver.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: GtdColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 4 Metrics
        Row(
          children: [
            Expanded(
              child: _MetricBox(
                label: 'EN UZUN SERİ',
                value: '${controller.bestStreak.inDays} Gün',
                icon: Icons.military_tech_outlined,
                accent: GtdColors.gold,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricBox(
                label: 'DİSİPLİN PUANI',
                value: '${controller.disciplineXp} XP',
                icon: Icons.bolt_rounded,
                accent: GtdColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _MetricBox(
                label: 'YENİLEN DÜRTÜ',
                value: '${controller.urgesConquered} Kez',
                icon: Icons.shield_outlined,
                accent: GtdColors.emerald,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricBox(
                label: 'BUGÜN ODAK',
                value: '${controller.focusMinutesToday} dk',
                icon: Icons.timelapse_rounded,
                accent: GtdColors.blue,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Daily Protocol Preview
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'GÜNLÜK PROTOKOL',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                      color: GtdColors.textSecondary,
                    ),
                  ),
                  Text(
                    '$completed / ${tasks.length}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: GtdColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 4,
                  backgroundColor: GtdColors.bg,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(GtdColors.emerald),
                ),
              ),
              const SizedBox(height: 10),
              ...tasks.take(4).map((t) {
                return InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    controller.toggleTask(t.id);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Row(
                      children: [
                        Icon(
                          t.isDone
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 19,
                          color: t.isDone
                              ? GtdColors.emerald
                              : GtdColors.textMuted,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            t.title,
                            style: TextStyle(
                              fontSize: 13,
                              color: t.isDone
                                  ? GtdColors.textMuted
                                  : GtdColors.textPrimary,
                              decoration: t.isDone
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              if (tasks.length > 4)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: onOpenProtocolTab,
                    child: const Text(
                      'Tümünü gör →',
                      style: TextStyle(
                        fontSize: 12,
                        color: GtdColors.textSecondary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Personal Manifesto
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'KİŞİSEL MANİFESTO',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                      color: GtdColors.gold,
                    ),
                  ),
                  InkWell(
                    onTap: () => _openManifestoSheet(context),
                    child: const Text(
                      'Düzenle',
                      style: TextStyle(
                        fontSize: 12,
                        color: GtdColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '"${controller.manifesto}"',
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.55,
                  fontStyle: FontStyle.italic,
                  color: GtdColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricBox extends StatelessWidget {
  const _MetricBox({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return GtdCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                  color: GtdColors.textMuted,
                ),
              ),
              Icon(icon, size: 15, color: accent),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: GtdColors.textPrimary,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
