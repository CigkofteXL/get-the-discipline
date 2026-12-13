import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/state/gtd_controller.dart';
import '../../core/theme/app_theme.dart';
import '../calendar/calendar_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../guide/guide_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../panic/panic_screen.dart';
import '../protocol/protocol_screen.dart';
import '../shield/shield_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.controller});

  final GtdController controller;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  Future<void> _openPanicMode() async {
    HapticFeedback.heavyImpact();
    final remaining = widget.controller.urgeCooldownRemaining;
    final minsLeft = (remaining.inSeconds / 60).ceil();

    final conquered = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PanicScreen(
          manifesto: widget.controller.manifesto,
          reasons: widget.controller.reasons,
          canRecordUrge: widget.controller.canRecordConqueredUrge,
          cooldownMinutesLeft: minsLeft,
        ),
      ),
    );
    if (conquered == true && mounted) {
      final recorded = widget.controller.recordConqueredUrge();
      final nextMinsLeft =
          (widget.controller.urgeCooldownRemaining.inSeconds / 60).ceil();
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            recorded
                ? 'Dürtüyü yendin! (+25 XP)'
                : 'Krizden çıkıldı. Yeni puan için $nextMinsLeft dk bekle.',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        if (!widget.controller.initialized) {
          return const Scaffold(
            backgroundColor: GtdColors.bg,
            body: Center(
              child: CircularProgressIndicator(
                color: GtdColors.accent,
                strokeWidth: 2,
              ),
            ),
          );
        }

        if (!widget.controller.onboardingCompleted) {
          return OnboardingScreen(controller: widget.controller);
        }

        final pages = [
          DashboardScreen(
            controller: widget.controller,
            onOpenProtocolTab: () => setState(() => _selectedIndex = 2),
            onOpenCalendarTab: () => setState(() => _selectedIndex = 1),
          ),
          CalendarScreen(controller: widget.controller),
          ProtocolScreen(controller: widget.controller),
          const GuideScreen(),
          ShieldScreen(controller: widget.controller),
        ];

        return Scaffold(
          backgroundColor: GtdColors.bg,
          extendBody: true,
          appBar: AppBar(
            titleSpacing: 20,
            title: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: GtdColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: GtdColors.borderSubtle),
                  ),
                  child: const Icon(
                    Icons.shield_rounded,
                    size: 14,
                    color: GtdColors.accent,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'GET THE DISCIPLINE',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 18),
                child: InkWell(
                  onTap: _openPanicMode,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: GtdColors.dangerSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: GtdColors.danger.withValues(alpha: 0.55),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 13,
                          color: GtdColors.danger,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'KRİZ',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: GtdColors.danger,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: Stack(
            children: [
              Positioned(
                top: -140,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      width: 340,
                      height: 340,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            GtdColors.accent.withValues(alpha: 0.08),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 540),
                    child: IndexedStack(
                      index: _selectedIndex,
                      children: pages,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _buildFloatingNav(),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFloatingNav() {
    const items = [
      (icon: Icons.home_outlined, active: Icons.home_rounded, label: 'Ana Sayfa'),
      (
        icon: Icons.calendar_month_outlined,
        active: Icons.calendar_month_rounded,
        label: 'Takvim'
      ),
      (
        icon: Icons.check_circle_outline_rounded,
        active: Icons.check_circle_rounded,
        label: 'Görevler'
      ),
      (
        icon: Icons.menu_book_outlined,
        active: Icons.menu_book_rounded,
        label: 'Rehber'
      ),
      (
        icon: Icons.settings_outlined,
        active: Icons.settings_rounded,
        label: 'Ayarlar'
      ),
    ];

    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: GtdColors.surfaceElevated.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: GtdColors.borderTopLit, width: 0.8),
                  ),
                  child: Row(
                    children: List.generate(items.length, (i) {
                      final selected = i == _selectedIndex;
                      final item = items[i];
                      return Expanded(
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _selectedIndex = i);
                          },
                          borderRadius: BorderRadius.circular(15),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 2,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? GtdColors.surfaceHighlight
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  selected ? item.active : item.icon,
                                  size: 19,
                                  color: selected
                                      ? GtdColors.accent
                                      : GtdColors.textMuted,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    letterSpacing: 0.1,
                                    color: selected
                                        ? GtdColors.textPrimary
                                        : GtdColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
