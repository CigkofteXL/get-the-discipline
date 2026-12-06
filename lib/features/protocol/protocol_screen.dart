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
  TaskCategory? _selectedCategory;

  void _openAddTaskSheet() {
    String title = '';
    TaskCategory category = TaskCategory.irade;
    int xp = 25;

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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'YENİ DİSİPLİN GÖREVİ',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                      color: GtdColors.textPrimary,
                    ),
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
                    children: TaskCategory.values.map((cat) {
                      final selected = cat == category;
                      return GestureDetector(
                        onTap: () => setSheet(() => category = cat),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? GtdColors.textPrimary
                                : GtdColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: selected
                                  ? GtdColors.textPrimary
                                  : GtdColors.border,
                            ),
                          ),
                          child: Text(
                            cat.label,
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
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [15, 25, 40].map((val) {
                      final selected = xp == val;
                      final label = val == 15
                          ? 'Standart (+15)'
                          : val == 25
                              ? 'Zorlu (+25)'
                              : 'Kritik (+40)';
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () => setSheet(() => xp = val),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: selected
                                    ? GtdColors.gold.withValues(alpha: 0.16)
                                    : GtdColors.surfaceElevated,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: selected
                                      ? GtdColors.gold
                                      : GtdColors.border,
                                ),
                              ),
                              child: Text(
                                label,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? GtdColors.gold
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
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        'PROTOKOLE EKLE',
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

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final tasks = _selectedCategory == null
        ? c.tasks
        : c.tasks.where((t) => t.category == _selectedCategory).toList();

    final totalSeconds = c.focusPresetMinutes * 60;
    final focusProgress = 1.0 - (c.focusSecondsLeft / totalSeconds);
    final mins = c.focusSecondsLeft ~/ 60;
    final secs = c.focusSecondsLeft % 60;
    String two(int n) => n.toString().padLeft(2, '0');

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      children: [
        // Deep Work Timer Card
        GtdCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'DERİN ODAK ZAMANLAYICI',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                      color: GtdColors.textSecondary,
                    ),
                  ),
                  Text(
                    'Bugün: ${c.focusMinutesToday} dk',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: GtdColors.blue,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [25, 50, 90].map((m) {
                  final selected = c.focusPresetMinutes == m;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GestureDetector(
                        onTap: () => c.setFocusPreset(m),
                        child: Container(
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
                                  : GtdColors.border,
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
                }).toList(),
              ),
              const SizedBox(height: 20),
              StreakRing(
                size: 172,
                progress: focusProgress.clamp(0.0, 1.0),
                startColor: GtdColors.blue,
                endColor: GtdColors.emerald,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${two(mins)}:${two(secs)}',
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: GtdColors.textPrimary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      c.isFocusRunning ? 'AKTİF' : 'HAZIR',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                        color: c.isFocusRunning
                            ? GtdColors.emerald
                            : GtdColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: c.resetFocusTimer,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: GtdColors.textSecondary,
                        side: const BorderSide(color: GtdColors.borderStrong),
                        padding: const EdgeInsets.symmetric(vertical: 13),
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
                      ),
                      child: Text(
                        c.isFocusRunning ? 'DURAKLAT' : 'ODAĞI BAŞLAT',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Tasks Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'GÜNLÜK PROTOKOL GÖREVLERİ',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
                color: GtdColors.textSecondary,
              ),
            ),
            InkWell(
              onTap: _openAddTaskSheet,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: GtdColors.textPrimary,
                  borderRadius: BorderRadius.circular(8),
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
          ],
        ),
        const SizedBox(height: 10),

        // Filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _categoryChip(null, 'Tümü'),
              ...TaskCategory.values.map((cat) => _categoryChip(cat, cat.label)),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Task list
        GtdCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: tasks.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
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
                    return InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        c.toggleTask(task.id);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            Icon(
                              task.isDone
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 20,
                              color: task.isDone
                                  ? GtdColors.emerald
                                  : GtdColors.textMuted,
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
                                    '${task.category.label} • +${task.xp} XP',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: GtdColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () => c.deleteTask(task.id),
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 17,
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
      ],
    );
  }

  Widget _categoryChip(TaskCategory? category, String label) {
    final selected = _selectedCategory == category;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _selectedCategory = category),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? GtdColors.textPrimary : GtdColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? GtdColors.textPrimary : GtdColors.border,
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
