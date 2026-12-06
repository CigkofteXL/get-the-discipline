import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/state/gtd_controller.dart';
import '../../core/theme/app_theme.dart';
import '../dashboard/dashboard_screen.dart';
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
    final conquered = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PanicScreen(manifesto: widget.controller.manifesto),
      ),
    );
    if (conquered == true && mounted) {
      widget.controller.recordConqueredUrge();
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Dürtüyü yendin! (+25 XP)'),
          duration: Duration(seconds: 2),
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
              child: CircularProgressIndicator(color: GtdColors.gold),
            ),
          );
        }

        final pages = [
          DashboardScreen(
            controller: widget.controller,
            onOpenProtocolTab: () => setState(() => _selectedIndex = 1),
          ),
          ProtocolScreen(controller: widget.controller),
          ShieldScreen(controller: widget.controller),
        ];

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 18,
            title: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: GtdColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: GtdColors.borderStrong),
                  ),
                  child: const Icon(
                    Icons.shield_rounded,
                    size: 16,
                    color: GtdColors.gold,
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
                padding: const EdgeInsets.only(right: 16),
                child: InkWell(
                  onTap: _openPanicMode,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: GtdColors.danger.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: GtdColors.danger.withValues(alpha: 0.7),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 14,
                          color: GtdColors.danger,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'KRİZ MODU',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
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
          body: SafeArea(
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
          bottomNavigationBar: _buildBottomNav(),
        );
      },
    );
  }

  Widget _buildBottomNav() {
    const items = [
      (icon: Icons.shield_outlined, active: Icons.shield_rounded, label: 'Panel'),
      (
        icon: Icons.check_circle_outline,
        active: Icons.check_circle,
        label: 'Protokol'
      ),
      (
        icon: Icons.analytics_outlined,
        active: Icons.analytics_rounded,
        label: 'Analiz & Kalkan'
      ),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: GtdColors.surface,
        border: Border(top: BorderSide(color: GtdColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                      borderRadius: BorderRadius.circular(12),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: selected
                              ? GtdColors.surfaceHighlight
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? GtdColors.borderStrong
                                : Colors.transparent,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              selected ? item.active : item.icon,
                              size: 20,
                              color: selected
                                  ? GtdColors.textPrimary
                                  : GtdColors.textMuted,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                letterSpacing: 0.3,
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
    );
  }
}
