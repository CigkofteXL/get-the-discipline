import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models/gtd_models.dart';
import '../../core/state/gtd_controller.dart';
import '../../core/theme/app_theme.dart';
import '../dashboard/widgets/streak_ring.dart';

class ProtocolScreen extends StatefulWidget {
  const ProtocolScreen({super.key, required this.controller});

  final GtdController controller;

  @override
  State<ProtocolScreen> createState() => _ProtocolScreenState();
}

class _ProtocolScreenState extends State<ProtocolScreen> {
  static const List<int> _defaultPresets = [25, 50, 90];
  static const List<String> _weekdayLabels = [
    'Pzt',
    'Sal',
    'Çar',
    'Per',
    'Cum',
    'Cmt',
    'Paz',
  ];

  String? _selectedCategory;
  String? _selectedHeatmapDayKey;

  void _toast(String msg) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  Future<String?> _openAddCategoryDialog() async {
    String draft = '';
    return showDialog<String>(
      context: context,
      builder: (ctx) {
        void submit() {
          final clean = draft.trim();
          if (clean.isEmpty) return;
          final added = widget.controller.addCategory(clean);
          if (!added) {
            _toast('Bu kategori zaten var.');
            return;
          }
          Navigator.of(ctx).pop(clean);
        }

        return AlertDialog(
          backgroundColor: GtdColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: GtdColors.borderStrong),
          ),
          title: Text(
            'YENİ KATEGORİ',
            style: GtdText.label(color: GtdColors.accent),
          ),
          content: TextFormField(
            autofocus: true,
            maxLength: 24,
            onChanged: (v) => draft = v,
            onFieldSubmitted: (_) => submit(),
            style: const TextStyle(color: GtdColors.textPrimary),
            decoration: gtdInputDecoration('Örn: Sağlık, Okuma, Ev'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              style: TextButton.styleFrom(
                foregroundColor: GtdColors.textSecondary,
              ),
              child: const Text('Vazgeç'),
            ),
            ElevatedButton(
              onPressed: submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: GtdColors.textPrimary,
                foregroundColor: GtdColors.bg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Ekle',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmDeleteCategory(String category) async {
    final categories = widget.controller.taskCategories;
    if (categories.length <= 1) {
      _toast('En az bir kategori kalmalıdır.');
      return;
    }
    final fallback = categories.firstWhere((c) => c != category);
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
            'KATEGORİYİ SİL',
            style: GtdText.label(color: GtdColors.danger),
          ),
          content: Text(
            '"$category" kategorisi silinsin mi? Bu kategorideki görevler "$fallback" kategorisine taşınacak.',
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

    if (confirmed == true) {
      widget.controller.deleteCategory(category);
      if (_selectedCategory == category && mounted) {
        setState(() => _selectedCategory = null);
      }
      _toast('"$category" silindi.');
    }
  }

  Future<void> _openCustomFocusDialog() async {
    String draft = widget.controller.focusPresetMinutes.toString();
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        void submit() {
          final parsed = int.tryParse(draft.trim());
          if (parsed == null || parsed < 1 || parsed > 360) {
            _toast('1 ile 360 dakika arasında bir sayı gir.');
            return;
          }
          HapticFeedback.selectionClick();
          widget.controller.setFocusPreset(parsed);
          Navigator.of(ctx).pop();
        }

        return AlertDialog(
          backgroundColor: GtdColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: GtdColors.borderStrong),
          ),
          title: Text(
            'ÖZEL ODAK SÜRESİ',
            style: GtdText.label(color: GtdColors.accent),
          ),
          content: TextFormField(
            initialValue: draft,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (v) => draft = v,
            onFieldSubmitted: (_) => submit(),
            style: const TextStyle(color: GtdColors.textPrimary),
            decoration: gtdInputDecoration('Dakika (1 - 360)'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              style: TextButton.styleFrom(
                foregroundColor: GtdColors.textSecondary,
              ),
              child: const Text('Vazgeç'),
            ),
            ElevatedButton(
              onPressed: submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: GtdColors.textPrimary,
                foregroundColor: GtdColors.bg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Ayarla',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );
  }

  void _openAddTaskSheet() {
    final initialCategories = widget.controller.taskCategories;
    String title = '';
    String category = _selectedCategory != null &&
            initialCategories.contains(_selectedCategory)
        ? _selectedCategory!
        : (initialCategories.isNotEmpty ? initialCategories.first : 'İrade');
    int xp = 25;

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
            final categories = widget.controller.taskCategories;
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
                    Text(
                      'YENİ GÖREV',
                      style: GtdText.label(color: GtdColors.accent),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      autofocus: true,
                      onChanged: (v) => title = v,
                      style: const TextStyle(color: GtdColors.textPrimary),
                      decoration: gtdInputDecoration(
                        'Örn: 30 sayfa kitap oku veya 100 şınav',
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ...categories.map((cat) {
                          final selected = cat == category;
                          return GestureDetector(
                            onTap: () => setSheet(() => category = cat),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? GtdColors.textPrimary
                                    : GtdColors.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: selected
                                      ? GtdColors.textPrimary
                                      : GtdColors.borderSubtle,
                                ),
                              ),
                              child: Text(
                                cat,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: selected
                                      ? GtdColors.bg
                                      : GtdColors.textSecondary,
                                ),
                              ),
                            ),
                          );
                        }),
                        GestureDetector(
                          onTap: () async {
                            final added = await _openAddCategoryDialog();
                            if (added != null) {
                              setSheet(() => category = added);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: GtdColors.accentSoft,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: GtdColors.accent.withValues(alpha: 0.5),
                              ),
                            ),
                            child: const Text(
                              '+ Kategori',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: GtdColors.accent,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [15, 25, 40].map((val) {
                        final selected = xp == val;
                        final label = val == 15
                            ? 'Standart (+15)'
                            : val == 25
                                ? 'Zorlu (+25)'
                                : 'Önemli (+40)';
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              onTap: () => setSheet(() => xp = val),
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? GtdColors.accentSoft
                                      : GtdColors.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: selected
                                        ? GtdColors.accent
                                        : GtdColors.borderSubtle,
                                  ),
                                ),
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? GtdColors.accent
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
                        onPressed: () {
                          if (title.trim().isEmpty) return;
                          widget.controller.addTask(
                            title: title,
                            category: category,
                            xp: xp,
                          );
                          Navigator.of(ctx).pop();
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
                          'GÖREV EKLE',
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
  }

  Color _heatmapColor(int level, {required bool isFuture}) {
    if (isFuture) return GtdColors.bg.withValues(alpha: 0.35);
    switch (level) {
      case 1:
        return GtdColors.accent.withValues(alpha: 0.22);
      case 2:
        return GtdColors.accent.withValues(alpha: 0.45);
      case 3:
        return GtdColors.accent.withValues(alpha: 0.72);
      case 4:
        return GtdColors.accent;
      default:
        return GtdColors.surfaceHighlight;
    }
  }

  String _formatShortDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$d.$m';
  }

  Widget _buildWeeklyScoreCard(WeeklyDisciplineScore score) {
    return GtdCard(
      highlight: true,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GtdSectionHeader(
            title: 'HAFTALIK DİSİPLİN SKORU',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: GtdColors.accentSoft,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: GtdColors.accent.withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                score.gradeLabel,
                style: GtdText.label(
                  size: 9.5,
                  color: GtdColors.accent,
                  letterSpacing: 1.4,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${score.totalScore}',
                style: GtdText.display(
                  size: 46,
                  color: GtdColors.accent,
                  letterSpacing: -1.5,
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Text(
                  '/ 100',
                  style: GtdText.mono(
                    size: 14,
                    color: GtdColors.textMuted,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Son 7 gün',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: GtdColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${score.completedTasksLast7Days} görev · ${score.focusMinutesLast7Days} dk odak',
                    style: const TextStyle(
                      fontSize: 11,
                      color: GtdColors.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          _ScoreBreakdownBar(
            label: 'Görevler',
            detail:
                '${score.completedTasksLast7Days}/${score.possibleTasksLast7Days}',
            points: score.taskScore,
            maxPoints: 45,
          ),
          const SizedBox(height: 10),
          _ScoreBreakdownBar(
            label: 'Odak Süresi',
            detail:
                '${score.focusMinutesLast7Days}/${GtdController.weeklyFocusTargetMinutes} dk',
            points: score.focusScore,
            maxPoints: 30,
          ),
          const SizedBox(height: 10),
          _ScoreBreakdownBar(
            label: 'Temiz Günler',
            detail: '${score.cleanDaysLast7Days}/7 gün',
            points: score.cleanScore,
            maxPoints: 25,
          ),
        ],
      ),
    );
  }

  Widget _buildHeatmapCard(List<HeatmapDay> days) {
    final activeDays = days.where((d) => !d.isFuture && d.level > 0).length;
    HeatmapDay? selectedDay;
    if (_selectedHeatmapDayKey != null) {
      for (final d in days) {
        if (d.dayKey == _selectedHeatmapDayKey && !d.isFuture) {
          selectedDay = d;
          break;
        }
      }
    }
    selectedDay ??= days.firstWhere(
      (d) => d.isToday,
      orElse: () => days.last,
    );

    return GtdCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GtdSectionHeader(
            title: 'AYLIK ISI HARİTASI',
            trailing: Text(
              '$activeDays aktif gün',
              style: GtdText.mono(
                size: 11.5,
                color: GtdColors.accent,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: _weekdayLabels
                .map(
                  (label) => Expanded(
                    child: Center(
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: GtdColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: days.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              childAspectRatio: 1.0,
            ),
            itemBuilder: (context, index) {
              final day = days[index];
              final isSelected =
                  !day.isFuture && selectedDay?.dayKey == day.dayKey;
              return GestureDetector(
                onTap: day.isFuture
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedHeatmapDayKey = day.dayKey);
                      },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  decoration: BoxDecoration(
                    color: _heatmapColor(day.level, isFuture: day.isFuture),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: isSelected
                          ? GtdColors.textPrimary
                          : day.isToday
                              ? GtdColors.accent
                              : GtdColors.borderSubtle,
                      width: isSelected || day.isToday ? 1.4 : 0.8,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: day.isFuture
                      ? null
                      : Text(
                          '${day.date.day}',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: day.isToday || day.level >= 3
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: day.level >= 3
                                ? GtdColors.bg
                                : GtdColors.textSecondary,
                          ),
                        ),
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_formatShortDate(selectedDay.date)}${selectedDay.isToday ? ' (Bugün)' : ''} · '
                  '${selectedDay.completedTasks}/${selectedDay.totalTasks} görev · '
                  '${selectedDay.focusMinutes} dk odak',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: GtdColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Az',
                    style: TextStyle(fontSize: 10, color: GtdColors.textMuted),
                  ),
                  const SizedBox(width: 4),
                  for (int lvl = 0; lvl <= 4; lvl++)
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      decoration: BoxDecoration(
                        color: _heatmapColor(lvl, isFuture: false),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  const SizedBox(width: 4),
                  const Text(
                    'Çok',
                    style: TextStyle(fontSize: 10, color: GtdColors.textMuted),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final weeklyScore = c.weeklyDisciplineScore;
    final heatmapDays = c.buildMonthlyHeatmap(weeks: 5);
    final categories = c.taskCategories;
    final activeFilter =
        _selectedCategory != null && categories.contains(_selectedCategory)
            ? _selectedCategory
            : null;
    final tasks = activeFilter == null
        ? c.tasks
        : c.tasks.where((t) => t.category == activeFilter).toList();

    final isCustomPreset = !_defaultPresets.contains(c.focusPresetMinutes);
    final totalSeconds =
        c.focusPresetMinutes <= 0 ? 60 : c.focusPresetMinutes * 60;
    final focusProgress = 1.0 - (c.focusSecondsLeft / totalSeconds);
    final hours = c.focusSecondsLeft ~/ 3600;
    final mins = (c.focusSecondsLeft % 3600) ~/ 60;
    final secs = c.focusSecondsLeft % 60;
    String two(int n) => n.toString().padLeft(2, '0');
    final timerText = hours > 0
        ? '${two(hours)}:${two(mins)}:${two(secs)}'
        : '${two(mins)}:${two(secs)}';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 108),
      children: [
        // Weekly Discipline Score (0-100)
        _buildWeeklyScoreCard(weeklyScore),
        const SizedBox(height: 18),

        // Focus Timer Card
        GtdCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              GtdSectionHeader(
                title: 'ODAK ZAMANLAYICI',
                trailing: Text(
                  'Bugün ${c.focusMinutesToday} dk',
                  style: GtdText.mono(size: 12, color: GtdColors.accent),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  ..._defaultPresets.map((m) {
                    final selected = c.focusPresetMinutes == m;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            c.setFocusPreset(m);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected
                                  ? GtdColors.textPrimary
                                  : GtdColors.bg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selected
                                    ? GtdColors.textPrimary
                                    : GtdColors.borderSubtle,
                              ),
                            ),
                            child: Text(
                              '$m dk',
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
                  }),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: GestureDetector(
                        onTap: _openCustomFocusDialog,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isCustomPreset
                                ? GtdColors.accent
                                : GtdColors.bg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isCustomPreset
                                  ? GtdColors.accent
                                  : GtdColors.borderSubtle,
                            ),
                          ),
                          child: Text(
                            isCustomPreset
                                ? '${c.focusPresetMinutes} dk'
                                : 'Özel',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isCustomPreset
                                  ? GtdColors.bg
                                  : GtdColors.accent,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              StreakRing(
                size: 184,
                progress: focusProgress.clamp(0.0, 1.0),
                startColor: GtdColors.textPrimary,
                endColor: GtdColors.accent,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      timerText,
                      style: GtdText.display(
                        size: hours > 0 ? 28 : 38,
                        letterSpacing: -1.0,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      c.isFocusRunning ? 'AKTİF' : 'HAZIR',
                      style: GtdText.label(
                        size: 10,
                        color: c.isFocusRunning
                            ? GtdColors.accent
                            : GtdColors.textMuted,
                        letterSpacing: 2.0,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: c.resetFocusTimer,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: GtdColors.textSecondary,
                        side: const BorderSide(color: GtdColors.borderSubtle),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Sıfırla'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        c.toggleFocusTimer();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: c.isFocusRunning
                            ? GtdColors.surfaceHighlight
                            : GtdColors.textPrimary,
                        foregroundColor: c.isFocusRunning
                            ? GtdColors.textPrimary
                            : GtdColors.bg,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        c.isFocusRunning ? 'DURAKLAT' : 'BAŞLAT',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Tasks Header
        GtdSectionHeader(
          title: 'GÜNLÜK GÖREVLER & ZİNCİR',
          trailing: InkWell(
            onTap: _openAddTaskSheet,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: GtdColors.textPrimary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                '+ Görev Ekle',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: GtdColors.bg,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Filter chips + add category
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _categoryChip(null, 'Tümü', activeFilter),
              ...categories.map((cat) => _categoryChip(cat, cat, activeFilter)),
              GestureDetector(
                onTap: () async {
                  final added = await _openAddCategoryDialog();
                  if (added != null && mounted) {
                    setState(() => _selectedCategory = added);
                    _toast('"$added" kategorisi eklendi.');
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: GtdColors.accentSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: GtdColors.accent.withValues(alpha: 0.45),
                    ),
                  ),
                  child: const Text(
                    '+ Kategori',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: GtdColors.accent,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Bir kategoriyi silmek için üzerine uzun bas.',
          style: TextStyle(fontSize: 11, color: GtdColors.textMuted),
        ),
        const SizedBox(height: 10),

        // Task list with habit streak badges
        GtdCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: tasks.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 26),
                  child: Center(
                    child: Text(
                      'Bu kategoride görev yok.',
                      style: TextStyle(
                        fontSize: 13,
                        color: GtdColors.textSecondary,
                      ),
                    ),
                  ),
                )
              : Column(
                  children: tasks.map((task) {
                    final streak = c.taskStreak(task);
                    final subtitleParts = <String>[
                      task.category,
                      '+${task.xp} XP',
                      if (task.bestStreak > 1) 'En iyi ${task.bestStreak}g',
                    ];

                    return InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        c.toggleTask(task.id);
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        child: Row(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              width: 21,
                              height: 21,
                              decoration: BoxDecoration(
                                color: task.isDone
                                    ? GtdColors.accent
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: task.isDone
                                      ? GtdColors.accent
                                      : GtdColors.borderStrong,
                                  width: 1.4,
                                ),
                              ),
                              child: task.isDone
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 14,
                                      color: GtdColors.bg,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    task.title,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: task.isDone
                                          ? GtdColors.textMuted
                                          : GtdColors.textPrimary,
                                      decoration: task.isDone
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    subtitleParts.join(' · '),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: GtdColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (streak > 0) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: GtdColors.accentSoft,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: GtdColors.accent
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.local_fire_department_rounded,
                                      size: 13,
                                      color: GtdColors.accent,
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      '${streak}g',
                                      style: GtdText.mono(
                                        size: 11,
                                        weight: FontWeight.w700,
                                        color: GtdColors.accent,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            IconButton(
                              onPressed: () => c.deleteTask(task.id),
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: GtdColors.textMuted,
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
        ),
        const SizedBox(height: 18),

        // Monthly Discipline Heatmap
        _buildHeatmapCard(heatmapDays),
      ],
    );
  }

  Widget _categoryChip(
    String? category,
    String label,
    String? activeFilter,
  ) {
    final selected = activeFilter == category;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _selectedCategory = category),
        onLongPress: category == null
            ? null
            : () {
                HapticFeedback.mediumImpact();
                _confirmDeleteCategory(category);
              },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? GtdColors.textPrimary : GtdColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? GtdColors.textPrimary : GtdColors.borderSubtle,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? GtdColors.bg : GtdColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ScoreBreakdownBar extends StatelessWidget {
  const _ScoreBreakdownBar({
    required this.label,
    required this.detail,
    required this.points,
    required this.maxPoints,
  });

  final String label;
  final String detail;
  final int points;
  final int maxPoints;

  @override
  Widget build(BuildContext context) {
    final ratio = maxPoints <= 0 ? 0.0 : (points / maxPoints).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: GtdColors.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              detail,
              style: const TextStyle(
                fontSize: 11,
                color: GtdColors.textMuted,
              ),
            ),
            const Spacer(),
            Text(
              '$points/$maxPoints',
              style: GtdText.mono(
                size: 11.5,
                color: GtdColors.textSecondary,
                letterSpacing: 0.3,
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
            backgroundColor: GtdColors.border,
            valueColor: const AlwaysStoppedAnimation<Color>(GtdColors.accent),
          ),
        ),
      ],
    );
  }
}
