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
    required this.onOpenCalendarTab,
  });

  final GtdController controller;
  final VoidCallback onOpenProtocolTab;
  final VoidCallback onOpenCalendarTab;

  void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  void _openRelapseSheet(BuildContext context) {
    String selectedTrigger = controller.primaryTriggers.isNotEmpty
        ? controller.primaryTriggers.first
        : kTriggers.first;
    int intensity = 3;
    String note = '';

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
                    const SizedBox(height: 18),
                    Text(
                      'SIFIRLAMA KAYDI',
                      style: GtdText.label(color: GtdColors.danger),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Suçluluk döngüsüne girme. Tetikleyiciyi seç, notunu al ve yeniden başla.',
                      style: TextStyle(
                        fontSize: 13,
                        color: GtdColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: kTriggers.map((trigger) {
                        final selected = trigger == selectedTrigger;
                        return GestureDetector(
                          onTap: () =>
                              setSheet(() => selectedTrigger = trigger),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? GtdColors.dangerSoft
                                  : GtdColors.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selected
                                    ? GtdColors.danger
                                    : GtdColors.borderSubtle,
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
                        Text('DÜRTÜ ŞİDDETİ', style: GtdText.label(size: 10)),
                        Text(
                          '$intensity / 5',
                          style: GtdText.mono(
                            size: 13,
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
                      inactiveColor: GtdColors.border,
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
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: GtdColors.textSecondary,
                              side: const BorderSide(color: GtdColors.border),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Vazgeç'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              controller.recordRelapse(
                                trigger: selectedTrigger,
                                intensity: intensity,
                                note: note,
                              );
                              Navigator.of(ctx).pop();
                              _toast(
                                context,
                                'Kayıt alındı. Yeni seri şimdi başladı.',
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: GtdColors.danger,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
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

  void _openReasonNoteSheet(BuildContext context) {
    String draft = controller.manifesto;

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
                'Kriz anında ekranı açtığında karşına çıkacak ana notun.',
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
                    _toast(context, 'Not güncellendi.');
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

  @override
  Widget build(BuildContext context) {
    final elapsed = controller.elapsed;
    final days = elapsed.inDays;
    final hours = elapsed.inHours % 24;
    final minutes = elapsed.inMinutes % 60;
    final seconds = elapsed.inSeconds % 60;
    String two(int n) => n.toString().padLeft(2, '0');

    final canRecordUrge = controller.canRecordConqueredUrge;
    final cooldown = controller.urgeCooldownRemaining;
    final cdMin = cooldown.inMinutes;
    final cdSec = cooldown.inSeconds % 60;
    final cdMinsLeft = (cooldown.inSeconds / 60).ceil();

    final tasks = controller.tasks;
    final completed = tasks.where((t) => t.isDone).length;
    final ratio = tasks.isEmpty ? 0.0 : completed / tasks.length;
    final nextM = controller.nextMilestone;
    final todayStatus = controller.todayStatus;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 108),
      children: [
        // ==================== HERO COUNTER ====================
        Column(
          children: [
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: GtdColors.accentSoft,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: GtdColors.accent.withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                controller.currentRank.title,
                style: GtdText.label(
                  size: 10,
                  color: GtdColors.accent,
                  letterSpacing: 2.0,
                ),
              ),
            ),
            const SizedBox(height: 20),
            StreakRing(
              size: 242,
              progress: controller.nextMilestoneProgress,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('TEMİZ SÜRE', style: GtdText.label(size: 10)),
                  const SizedBox(height: 6),
                  Text(
                    '$days',
                    style: GtdText.display(size: 72, letterSpacing: -2.5),
                  ),
                  Text(
                    'GÜN',
                    style: GtdText.label(
                      size: 11,
                      color: GtdColors.textSecondary,
                      letterSpacing: 3.0,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${two(hours)}:${two(minutes)}:${two(seconds)}',
                    style: GtdText.mono(
                      size: 14,
                      color: GtdColors.accent,
                      letterSpacing: 2.0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Sonraki hedef · ${nextM.title} (${nextM.days}g) · %${(controller.nextMilestoneProgress * 100).round()}',
              style: const TextStyle(
                fontSize: 12,
                color: GtdColors.textMuted,
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _openRelapseSheet(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: GtdColors.textSecondary,
                      side: const BorderSide(color: GtdColors.borderSubtle),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Süreyi Sıfırla',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      if (!canRecordUrge) {
                        _toast(
                          context,
                          'Bekleme süresi aktif. $cdMinsLeft dk sonra tekrar kaydedebilirsin.',
                        );
                        return;
                      }
                      HapticFeedback.mediumImpact();
                      final recorded = controller.recordConqueredUrge();
                      if (recorded) {
                        _toast(context, 'Dürtü yenildi. (+25 XP)');
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: canRecordUrge
                          ? GtdColors.textPrimary
                          : GtdColors.surfaceHighlight,
                      foregroundColor: canRecordUrge
                          ? GtdColors.bg
                          : GtdColors.textSecondary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      canRecordUrge
                          ? 'Dürtüyü Yendim'
                          : 'Bekle (${two(cdMin)}:${two(cdSec)})',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 26),

        // ==================== SUMMARY STRIP ====================
        GtdCard(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          child: Row(
            children: [
              Expanded(
                child: _StripStat(
                  label: 'EN İYİ SERİ',
                  value: controller.formattedBestStreak,
                ),
              ),
              Container(width: 1, height: 28, color: GtdColors.borderSubtle),
              Expanded(
                child: _StripStat(
                  label: 'PUAN',
                  value: '${controller.disciplineXp} XP',
                  accent: true,
                ),
              ),
              Container(width: 1, height: 28, color: GtdColors.borderSubtle),
              Expanded(
                child: _StripStat(
                  label: 'BUGÜN ODAK',
                  value: '${controller.focusMinutesToday} dk',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ==================== DAILY CHECK-IN ====================
        GtdCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GtdSectionHeader(
                title: 'GÜNLÜK KONTROL',
                trailing: InkWell(
                  onTap: onOpenCalendarTab,
                  child: const Text(
                    'Takvim →',
                    style: TextStyle(
                      fontSize: 12,
                      color: GtdColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _CheckInChip(
                      label: 'Temiz',
                      selected: todayStatus == DayStatus.clean,
                      activeColor: GtdColors.textPrimary,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        final restored = controller.setDayStatus(
                          DateTime.now(),
                          DayStatus.clean,
                        );
                        _toast(
                          context,
                          restored
                              ? 'Bugün temiz olarak işlendi. Önceki süren geri yüklendi.'
                              : 'Bugün temiz olarak işlendi.',
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _CheckInChip(
                      label: 'Zorlandım',
                      selected: todayStatus == DayStatus.tough,
                      activeColor: GtdColors.accent,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        final restored = controller.setDayStatus(
                          DateTime.now(),
                          DayStatus.tough,
                        );
                        _toast(
                          context,
                          restored
                              ? 'Zorlandın ama ayakta kaldın. Önceki süren geri yüklendi.'
                              : 'Zorlandın ama ayakta kaldın.',
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _CheckInChip(
                      label: 'Bozdum',
                      selected: todayStatus == DayStatus.relapse,
                      activeColor: GtdColors.danger,
                      onTap: () => _openRelapseSheet(context),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ==================== DAILY TASKS PREVIEW ====================
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GtdSectionHeader(
                title: 'GÜNLÜK GÖREVLER',
                trailing: Text(
                  '$completed / ${tasks.length}',
                  style: GtdText.mono(
                    size: 12,
                    color: GtdColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 3,
                  backgroundColor: GtdColors.border,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(GtdColors.accent),
                ),
              ),
              const SizedBox(height: 10),
              ...tasks.take(4).map((t) {
                return InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    controller.toggleTask(t.id);
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: t.isDone
                                ? GtdColors.accent
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: t.isDone
                                  ? GtdColors.accent
                                  : GtdColors.borderStrong,
                              width: 1.4,
                            ),
                          ),
                          child: t.isDone
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 14,
                                  color: GtdColors.bg,
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            t.title,
                            style: TextStyle(
                              fontSize: 13.5,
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
                    style: TextButton.styleFrom(
                      foregroundColor: GtdColors.textSecondary,
                      padding: EdgeInsets.zero,
                    ),
                    child: const Text(
                      'Tüm görevler →',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ==================== WHY I STARTED ====================
        GtdCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GtdSectionHeader(
                title: 'NEDEN BAŞLADIM?',
                trailing: InkWell(
                  onTap: () => _openReasonNoteSheet(context),
                  child: const Text(
                    'Düzenle',
                    style: TextStyle(
                      fontSize: 12,
                      color: GtdColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.only(left: 14),
                decoration: const BoxDecoration(
                  border: Border(
                    left: BorderSide(color: GtdColors.accent, width: 2),
                  ),
                ),
                child: Text(
                  '"${controller.manifesto}"',
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.6,
                    fontStyle: FontStyle.italic,
                    color: GtdColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StripStat extends StatelessWidget {
  const _StripStat({
    required this.label,
    required this.value,
    this.accent = false,
  });

  final String label;
  final String value;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: GtdText.label(size: 9, letterSpacing: 1.4)),
        const SizedBox(height: 6),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GtdText.display(
            size: 17,
            letterSpacing: -0.3,
            color: accent ? GtdColors.accent : GtdColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _CheckInChip extends StatelessWidget {
  const _CheckInChip({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? activeColor.withValues(alpha: 0.16)
              : GtdColors.bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? activeColor : GtdColors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? activeColor : GtdColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
