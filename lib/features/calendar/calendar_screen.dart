import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models/gtd_models.dart';
import '../../core/state/gtd_controller.dart';
import '../../core/theme/addiction_switcher.dart';
import '../../core/theme/app_theme.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.controller});

  final GtdController controller;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _displayedMonth;

  static const List<String> _months = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];

  static const List<String> _weekdays = [
    'Pt',
    'Sa',
    'Ça',
    'Pe',
    'Cu',
    'Ct',
    'Pz',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _displayedMonth = DateTime(now.year, now.month, 1);
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  void _changeMonth(int delta) {
    HapticFeedback.selectionClick();
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + delta,
        1,
      );
    });
  }

  void _openDayStatusSheet(DateTime date) {
    final c = widget.controller;
    final current = c.statusForDate(date);
    final label = '${date.day} ${_months[date.month - 1]} ${date.year}';
    final headerText = c.addictions.length > 1
        ? 'GÜN KAYDI · ${c.activeAddiction.name.toUpperCase()}'
        : 'GÜN KAYDI';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: GtdColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: GtdColors.borderStrong),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(headerText, style: GtdText.label(color: GtdColors.accent)),
              const SizedBox(height: 4),
              Text(
                label,
                style: GtdText.display(size: 20, letterSpacing: -0.4),
              ),
              const SizedBox(height: 18),
              _statusOption(
                ctx: ctx,
                date: date,
                status: DayStatus.clean,
                current: current,
                title: 'Temiz Gün',
                subtitle: 'Kontrol bendeydi, zincir bozulmadı.',
                color: GtdColors.textPrimary,
                icon: Icons.check_circle_outline_rounded,
              ),
              const SizedBox(height: 8),
              _statusOption(
                ctx: ctx,
                date: date,
                status: DayStatus.tough,
                current: current,
                title: 'Zorlandım ama Dayandım',
                subtitle: 'Dürtü geldi ama yenilmedim.',
                color: GtdColors.accent,
                icon: Icons.shield_outlined,
              ),
              const SizedBox(height: 8),
              _statusOption(
                ctx: ctx,
                date: date,
                status: DayStatus.relapse,
                current: current,
                title: 'Bozuldu',
                subtitle: 'Bu günü sıfırlama olarak işaretle.',
                color: GtdColors.danger,
                icon: Icons.close_rounded,
              ),
              if (current != null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () {
                      final restored = widget.controller.setDayStatus(
                        date,
                        null,
                      );
                      Navigator.of(ctx).pop();
                      if (restored && mounted) {
                        _toast('Kayıt temizlendi. Önceki süren geri yüklendi.');
                      }
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: GtdColors.textMuted,
                    ),
                    child: const Text('Kaydı Temizle'),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _statusOption({
    required BuildContext ctx,
    required DateTime date,
    required DayStatus status,
    required DayStatus? current,
    required String title,
    required String subtitle,
    required Color color,
    required IconData icon,
  }) {
    final selected = current == status;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        final restored = widget.controller.setDayStatus(date, status);
        Navigator.of(ctx).pop();
        if (restored && mounted) {
          _toast('Gün güncellendi. Önceki süren geri yüklendi.');
        }
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.14) : GtdColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color : GtdColors.borderSubtle,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: GtdColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: GtdColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final year = _displayedMonth.year;
    final month = _displayedMonth.month;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final firstWeekday = DateTime(year, month, 1).weekday; // 1=Mon..7=Sun
    final leadingBlanks = firstWeekday - 1;
    final totalCells = leadingBlanks + daysInMonth;
    final rowCount = (totalCells / 7).ceil();

    final cleanThisMonth = c.cleanDaysInMonth(year, month);
    final elapsedDaysInMonth =
        (year == now.year && month == now.month) ? now.day : daysInMonth;
    final consistency = elapsedDaysInMonth == 0
        ? 0
        : ((cleanThisMonth / elapsedDaysInMonth) * 100).round().clamp(0, 100);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 108),
      children: [
        AddictionSwitcherBar(controller: c),

        // Top Summary Strip
        GtdCard(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          child: Row(
            children: [
              Expanded(
                child: _CalStat(
                  label: 'BU AY TEMİZ',
                  value: '$cleanThisMonth gün',
                ),
              ),
              Container(width: 1, height: 28, color: GtdColors.borderSubtle),
              Expanded(
                child: _CalStat(
                  label: 'TUTARLILIK',
                  value: '%$consistency',
                  accent: true,
                ),
              ),
              Container(width: 1, height: 28, color: GtdColors.borderSubtle),
              Expanded(
                child: _CalStat(
                  label: 'TOPLAM KAYIT',
                  value: '${c.totalLoggedCleanDays()}g',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Main Calendar Card
        GtdCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => _changeMonth(-1),
                    icon: const Icon(
                      Icons.chevron_left_rounded,
                      color: GtdColors.textSecondary,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  Text(
                    '${_months[month - 1]} $year',
                    style: GtdText.display(size: 17, letterSpacing: -0.2),
                  ),
                  IconButton(
                    onPressed: () => _changeMonth(1),
                    icon: const Icon(
                      Icons.chevron_right_rounded,
                      color: GtdColors.textSecondary,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: _weekdays.map((day) {
                  return Expanded(
                    child: Center(
                      child: Text(
                        day,
                        style: GtdText.label(
                          size: 10,
                          color: GtdColors.textMuted,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              ...List.generate(rowCount, (r) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Row(
                    children: List.generate(7, (col) {
                      final cellIndex = r * 7 + col;
                      final dayNum = cellIndex - leadingBlanks + 1;
                      if (dayNum < 1 || dayNum > daysInMonth) {
                        return const Expanded(child: SizedBox(height: 44));
                      }
                      final date = DateTime(year, month, dayNum);
                      final isFuture = date.isAfter(today);
                      final isToday = date == today;
                      final status = c.statusForDate(date);

                      Color bgColor = GtdColors.bg;
                      Color borderColor = GtdColors.borderSubtle;
                      Color textColor = isFuture
                          ? GtdColors.textMuted.withValues(alpha: 0.45)
                          : GtdColors.textSecondary;

                      if (status == DayStatus.clean) {
                        bgColor = GtdColors.accent.withValues(alpha: 0.16);
                        borderColor = GtdColors.accent.withValues(alpha: 0.55);
                        textColor = GtdColors.textPrimary;
                      } else if (status == DayStatus.tough) {
                        bgColor = GtdColors.surfaceHighlight;
                        borderColor = GtdColors.accent.withValues(alpha: 0.8);
                        textColor = GtdColors.accent;
                      } else if (status == DayStatus.relapse) {
                        bgColor = GtdColors.dangerSoft;
                        borderColor = GtdColors.danger.withValues(alpha: 0.7);
                        textColor = GtdColors.danger;
                      }

                      if (isToday) {
                        borderColor = GtdColors.textPrimary;
                        textColor = GtdColors.textPrimary;
                      }

                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: GestureDetector(
                            onTap: isFuture
                                ? null
                                : () => _openDayStatusSheet(date),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              height: 44,
                              decoration: BoxDecoration(
                                color: bgColor,
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(
                                  color: borderColor,
                                  width: isToday ? 1.5 : 0.9,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '$dayNum',
                                    style: GtdText.mono(
                                      size: 12.5,
                                      weight: isToday || status != null
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: textColor,
                                      letterSpacing: 0,
                                    ),
                                  ),
                                  if (status != null) ...[
                                    const SizedBox(height: 3),
                                    Container(
                                      width: 4,
                                      height: 4,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: status == DayStatus.clean
                                            ? GtdColors.accent
                                            : status == DayStatus.tough
                                                ? GtdColors.textPrimary
                                                : GtdColors.danger,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                );
              }),
              const SizedBox(height: 10),
              // Legend
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _legendItem('Temiz', GtdColors.accent),
                  const SizedBox(width: 16),
                  _legendItem('Zorlandım', GtdColors.textPrimary),
                  const SizedBox(width: 16),
                  _legendItem('Bozdum', GtdColors.danger),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 28-Day Chain Heatmap
        GtdCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GtdSectionHeader(title: 'SON 28 GÜN ZİNCİRİ'),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  return Column(
                    children: List.generate(4, (weekIdx) {
                      return Padding(
                        padding: EdgeInsets.only(bottom: weekIdx < 3 ? 6 : 0),
                        child: Row(
                          children: List.generate(7, (dayIdx) {
                            final offset = 27 - (weekIdx * 7 + dayIdx);
                            final d = today.subtract(Duration(days: offset));
                            final st = c.statusForDate(d);
                            Color cellColor = GtdColors.surfaceHighlight;
                            if (st == DayStatus.clean) {
                              cellColor = GtdColors.accent;
                            } else if (st == DayStatus.tough) {
                              cellColor =
                                  GtdColors.accent.withValues(alpha: 0.45);
                            } else if (st == DayStatus.relapse) {
                              cellColor = GtdColors.danger;
                            }
                            return Expanded(
                              child: GestureDetector(
                                onTap: () => _openDayStatusSheet(d),
                                child: Container(
                                  height: 22,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: cellColor,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      );
                    }),
                  );
                },
              ),
              const SizedBox(height: 10),
              const Text(
                'Herhangi bir güne dokunarak durumunu güncelleyebilirsin.',
                style: TextStyle(fontSize: 11.5, color: GtdColors.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _legendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: GtdColors.textSecondary),
        ),
      ],
    );
  }
}

class _CalStat extends StatelessWidget {
  const _CalStat({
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
