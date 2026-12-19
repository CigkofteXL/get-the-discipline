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

  void _openAddictionSheet(BuildContext context, {AddictionTracker? existing}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: GtdColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: GtdColors.borderStrong),
      ),
      builder: (_) => _AddictionEditorSheet(
        controller: controller,
        existing: existing,
        onMessage: (msg) => _toast(context, msg),
      ),
    );
  }

  void _openRelapseSheet(BuildContext context) {
    final active = controller.activeAddiction;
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
                      'SIFIRLAMA KAYDI · ${active.name.toUpperCase()}',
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
                                '${active.name} sıfırlandı. Yeni seri şimdi başladı.',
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

  String _formatLiveInline(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final days = d.inDays;
    final hours = d.inHours % 24;
    final minutes = d.inMinutes % 60;
    final seconds = d.inSeconds % 60;
    if (days > 0) {
      return '${days}g ${two(hours)}:${two(minutes)}:${two(seconds)}';
    }
    return '${two(hours)}:${two(minutes)}:${two(seconds)}';
  }

  @override
  Widget build(BuildContext context) {
    final addictions = controller.addictions;
    final active = controller.activeAddiction;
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
    final weeklyScore = controller.weeklyDisciplineScore;

    final hasActiveSavings =
        active.dailyMoneyCost > 0 || active.dailyMinutesSpent > 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 108),
      children: [
        // ==================== HERO COUNTER (ACTIVE) ====================
        Column(
          children: [
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
              decoration: BoxDecoration(
                color: GtdColors.accentSoft,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: GtdColors.accent.withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                '${active.name.toUpperCase()} · ${controller.currentRank.title}',
                style: GtdText.label(
                  size: 10,
                  color: GtdColors.accent,
                  letterSpacing: 1.8,
                ),
              ),
            ),
            const SizedBox(height: 18),
            StreakRing(
              size: 232,
              progress: controller.nextMilestoneProgress,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('TEMİZ SÜRE', style: GtdText.label(size: 10)),
                  const SizedBox(height: 6),
                  Text(
                    '$days',
                    style: GtdText.display(size: 68, letterSpacing: -2.5),
                  ),
                  Text(
                    'GÜN',
                    style: GtdText.label(
                      size: 11,
                      color: GtdColors.textSecondary,
                      letterSpacing: 3.0,
                    ),
                  ),
                  const SizedBox(height: 10),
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
            const SizedBox(height: 12),
            Text(
              'Sonraki hedef · ${nextM.title} (${nextM.days}g) · %${(controller.nextMilestoneProgress * 100).round()}',
              style: const TextStyle(
                fontSize: 12,
                color: GtdColors.textMuted,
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
        const SizedBox(height: 22),

        // ==================== ALL ADDICTION COUNTERS ====================
        GtdCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GtdSectionHeader(
                title: 'SAYAÇLARIM (${addictions.length})',
                trailing: InkWell(
                  onTap: () => _openAddictionSheet(context),
                  borderRadius: BorderRadius.circular(9),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: GtdColors.accentSoft,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: GtdColors.accent.withValues(alpha: 0.5),
                      ),
                    ),
                    child: const Text(
                      '+ Ekle',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: GtdColors.accent,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ...addictions.map((tracker) {
                final selected = tracker.id == active.id;
                final trackerElapsed = controller.elapsedFor(tracker);
                final savedMoney = controller.savedMoneyFor(tracker);
                final savedMins = controller.savedMinutesFor(tracker);
                final savingsParts = <String>[
                  if (tracker.dailyMoneyCost > 0) formatMoneyTl(savedMoney),
                  if (tracker.dailyMinutesSpent > 0)
                    formatMinutesCompact(savedMins),
                ];

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      controller.selectAddiction(tracker.id);
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? GtdColors.surfaceHighlight
                            : GtdColors.bg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? GtdColors.accent.withValues(alpha: 0.7)
                              : GtdColors.borderSubtle,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: selected
                                  ? GtdColors.accent
                                  : GtdColors.borderStrong,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tracker.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: GtdColors.textPrimary,
                                  ),
                                ),
                                if (savingsParts.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    '${savingsParts.join(' · ')} tasarruf',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: GtdColors.textMuted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _formatLiveInline(trackerElapsed),
                            style: GtdText.mono(
                              size: 12.5,
                              weight: FontWeight.w600,
                              color: selected
                                  ? GtdColors.accent
                                  : GtdColors.textSecondary,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            onPressed: () => _openAddictionSheet(
                              context,
                              existing: tracker,
                            ),
                            icon: const Icon(
                              Icons.edit_outlined,
                              size: 16,
                              color: GtdColors.textMuted,
                            ),
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                            padding: EdgeInsets.zero,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 16),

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

        // ==================== WEEKLY DISCIPLINE SCORE ====================
        GtdCard(
          padding: const EdgeInsets.all(18),
          highlight: weeklyScore.totalScore >= 70,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GtdSectionHeader(
                title: 'HAFTALIK DİSİPLİN SKORU',
                trailing: InkWell(
                  onTap: onOpenProtocolTab,
                  child: const Text(
                    'Isı haritası →',
                    style: TextStyle(
                      fontSize: 12,
                      color: GtdColors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${weeklyScore.totalScore}',
                    style: GtdText.display(
                      size: 40,
                      letterSpacing: -1.5,
                      color: weeklyScore.totalScore >= 50
                          ? GtdColors.accent
                          : GtdColors.textPrimary,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6, left: 4),
                    child: Text(
                      '/ 100',
                      style: GtdText.mono(
                        size: 13,
                        color: GtdColors.textMuted,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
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
                    child: Text(
                      weeklyScore.gradeLabel,
                      style: GtdText.label(
                        size: 10,
                        color: GtdColors.accent,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: weeklyScore.totalScore / 100.0,
                  minHeight: 5,
                  backgroundColor: GtdColors.border,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(GtdColors.accent),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _ScoreBreakdownTile(
                      label: 'GÖREV',
                      points: '${weeklyScore.taskScore}/45',
                      detail:
                          '${weeklyScore.weeklyTasksCompleted}/${weeklyScore.weeklyTaskTarget}',
                    ),
                  ),
                  Container(width: 1, height: 28, color: GtdColors.borderSubtle),
                  Expanded(
                    child: _ScoreBreakdownTile(
                      label: 'ODAK',
                      points: '${weeklyScore.focusScore}/30',
                      detail: '${weeklyScore.weeklyFocusMinutes} dk',
                    ),
                  ),
                  Container(width: 1, height: 28, color: GtdColors.borderSubtle),
                  Expanded(
                    child: _ScoreBreakdownTile(
                      label: 'TEMİZ GÜN',
                      points: '${weeklyScore.cleanScore}/25',
                      detail: '${weeklyScore.weeklyCleanDays}/7 gün',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ==================== MONEY & TIME SAVED ====================
        GtdCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GtdSectionHeader(
                title: 'TOPLAM TASARRUF',
                trailing: InkWell(
                  onTap: () => _openAddictionSheet(context, existing: active),
                  child: Text(
                    controller.hasAnySavingsConfig
                        ? 'Düzenle'
                        : 'Maliyet ekle →',
                    style: const TextStyle(
                      fontSize: 12,
                      color: GtdColors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _StripStat(
                      label: 'PARA TASARRUFU',
                      value: formatMoneyTl(controller.totalSavedMoney),
                      accent: true,
                    ),
                  ),
                  Container(width: 1, height: 28, color: GtdColors.borderSubtle),
                  Expanded(
                    child: _StripStat(
                      label: 'ZAMAN TASARRUFU',
                      value: formatMinutesCompact(controller.totalSavedMinutes),
                    ),
                  ),
                ],
              ),
              if (addictions.length > 1 && hasActiveSavings) ...[
                const SizedBox(height: 12),
                Text(
                  '${active.name}: ${formatMoneyTl(controller.savedMoneyFor(active))} · ${formatMinutesCompact(controller.savedMinutesFor(active))}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: GtdColors.textMuted,
                  ),
                ),
              ] else if (!controller.hasAnySavingsConfig) ...[
                const SizedBox(height: 10),
                const Text(
                  'Her sayaç için günlük harcanan TL veya dakikayı girerek biriken tasarrufunu canlı gör.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: GtdColors.textMuted,
                    height: 1.4,
                  ),
                ),
              ],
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
                title: addictions.length > 1
                    ? 'GÜNLÜK KONTROL · ${active.name.toUpperCase()}'
                    : 'GÜNLÜK KONTROL',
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
                final streak = controller.taskStreak(t);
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
                        if (streak > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: GtdColors.accentSoft,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              '${streak}g',
                              style: GtdText.mono(
                                size: 10.5,
                                weight: FontWeight.w700,
                                color: GtdColors.accent,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ],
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
              _DiscreetNoteBox(
                text: controller.manifesto,
                discreet: controller.discreetMode,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ScoreBreakdownTile extends StatelessWidget {
  const _ScoreBreakdownTile({
    required this.label,
    required this.points,
    required this.detail,
  });

  final String label;
  final String points;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: GtdText.label(size: 9, letterSpacing: 1.2)),
        const SizedBox(height: 4),
        Text(
          points,
          style: GtdText.mono(
            size: 12.5,
            weight: FontWeight.w700,
            color: GtdColors.textPrimary,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          detail,
          style: const TextStyle(
            fontSize: 10.5,
            color: GtdColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _DiscreetNoteBox extends StatefulWidget {
  const _DiscreetNoteBox({
    required this.text,
    required this.discreet,
  });

  final String text;
  final bool discreet;

  @override
  State<_DiscreetNoteBox> createState() => _DiscreetNoteBoxState();
}

class _DiscreetNoteBoxState extends State<_DiscreetNoteBox> {
  bool _revealed = false;

  @override
  void didUpdateWidget(covariant _DiscreetNoteBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.discreet && _revealed) {
      _revealed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hidden = widget.discreet && !_revealed;
    return GestureDetector(
      onTap: widget.discreet
          ? () {
              HapticFeedback.selectionClick();
              setState(() => _revealed = !_revealed);
            }
          : null,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.only(left: 14),
        decoration: const BoxDecoration(
          border: Border(
            left: BorderSide(color: GtdColors.accent, width: 2),
          ),
        ),
        child: hidden
            ? const Row(
                children: [
                  Icon(
                    Icons.visibility_off_outlined,
                    size: 15,
                    color: GtdColors.textMuted,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Gizli görünüm açık · Görmek için dokun',
                      style: TextStyle(
                        fontSize: 13,
                        color: GtdColors.textMuted,
                      ),
                    ),
                  ),
                ],
              )
            : Text(
                '"${widget.text}"',
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  fontStyle: FontStyle.italic,
                  color: GtdColors.textPrimary,
                ),
              ),
      ),
    );
  }
}

class _AddictionEditorSheet extends StatefulWidget {
  const _AddictionEditorSheet({
    required this.controller,
    required this.onMessage,
    this.existing,
  });

  final GtdController controller;
  final AddictionTracker? existing;
  final void Function(String message) onMessage;

  @override
  State<_AddictionEditorSheet> createState() => _AddictionEditorSheetState();
}

class _AddictionEditorSheetState extends State<_AddictionEditorSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _moneyController;
  late final TextEditingController _minutesController;
  late DateTime _streakStart;
  bool _startChanged = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _moneyController = TextEditingController(
      text: e != null && e.dailyMoneyCost > 0
          ? (e.dailyMoneyCost == e.dailyMoneyCost.roundToDouble()
              ? e.dailyMoneyCost.round().toString()
              : e.dailyMoneyCost.toString())
          : '',
    );
    _minutesController = TextEditingController(
      text: e != null && e.dailyMinutesSpent > 0
          ? e.dailyMinutesSpent.toString()
          : '',
    );
    _streakStart = e?.streakStart ?? DateTime.now();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _moneyController.dispose();
    _minutesController.dispose();
    super.dispose();
  }

  String _formatDateTime(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}.${two(dt.month)}.${dt.year} · ${two(dt.hour)}:${two(dt.minute)}';
  }

  Future<void> _pickStartDateTime() async {
    final now = DateTime.now();
    final minDate = now.subtract(const Duration(days: 3650));
    final initial = _streakStart.isAfter(now)
        ? now
        : (_streakStart.isBefore(minDate) ? minDate : _streakStart);

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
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
      initialTime: TimeOfDay.fromDateTime(initial),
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

    setState(() {
      _streakStart = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
      _startChanged = true;
    });
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      widget.onMessage('Sayaç adı boş olamaz.');
      return;
    }
    final rawMoney = _moneyController.text.trim().replaceAll(',', '.');
    final money = double.tryParse(rawMoney) ?? 0;
    final minutes = int.tryParse(_minutesController.text.trim()) ?? 0;

    if (_isEdit) {
      widget.controller.updateAddiction(
        id: widget.existing!.id,
        name: name,
        streakStart: _startChanged ? _streakStart : null,
        dailyMoneyCost: money,
        dailyMinutesSpent: minutes,
      );
      Navigator.of(context).pop();
      widget.onMessage('"$name" güncellendi.');
    } else {
      widget.controller.addAddiction(
        name: name,
        streakStart: _streakStart,
        dailyMoneyCost: money,
        dailyMinutesSpent: minutes,
      );
      Navigator.of(context).pop();
      widget.onMessage('"$name" sayacı eklendi.');
    }
  }

  Future<void> _confirmDelete() async {
    final target = widget.existing;
    if (target == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: GtdColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: GtdColors.borderStrong),
          ),
          title: Text(
            'SAYACI SİL',
            style: GtdText.label(color: GtdColors.danger),
          ),
          content: Text(
            '"${target.name}" sayacı ve bu sayaca ait geçmiş kayıtlar silinsin mi?',
            style: const TextStyle(
              fontSize: 13.5,
              color: GtdColors.textSecondary,
              height: 1.45,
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
                backgroundColor: GtdColors.danger,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Sil',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      widget.controller.deleteAddiction(target.id);
      Navigator.of(context).pop();
      widget.onMessage('"${target.name}" silindi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canDelete = _isEdit && widget.controller.addictions.length > 1;

    return Padding(
      padding: EdgeInsets.only(
        left: 22,
        right: 22,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 26,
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
              _isEdit ? 'SAYACI DÜZENLE' : 'YENİ SAYAÇ EKLE',
              style: GtdText.label(color: GtdColors.accent),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nameController,
              maxLength: 28,
              style: const TextStyle(color: GtdColors.textPrimary),
              decoration: gtdInputDecoration('Örn: Sigara, Kumar, Sosyal Medya'),
            ),
            if (!_isEdit) ...[
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: kAddictionPresets.map((preset) {
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _nameController.text = preset;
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
                        preset,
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
            ] else
              const SizedBox(height: 8),
            InkWell(
              onTap: _pickStartDateTime,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: GtdColors.bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: GtdColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 18,
                      color: GtdColors.accent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Başlangıç Tarihi ve Saati',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: GtdColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _formatDateTime(_streakStart),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: GtdColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: GtdColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'GÜNLÜK MALİYET (TL)',
                        style: GtdText.label(size: 9.5, letterSpacing: 1.2),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _moneyController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                        ],
                        style: const TextStyle(color: GtdColors.textPrimary),
                        decoration: gtdInputDecoration('Opsiyonel (örn. 80)'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'GÜNLÜK SÜRE (DK)',
                        style: GtdText.label(size: 9.5, letterSpacing: 1.2),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _minutesController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        style: const TextStyle(color: GtdColors.textPrimary),
                        decoration: gtdInputDecoration('Opsiyonel (örn. 60)'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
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
                  _isEdit ? 'DEĞİŞİKLİKLERİ KAYDET' : 'SAYACI EKLE',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            if (canDelete) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: _confirmDelete,
                  style: TextButton.styleFrom(
                    foregroundColor: GtdColors.danger,
                  ),
                  child: const Text('Bu Sayacı Sil'),
                ),
              ),
            ],
          ],
        ),
      ),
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
