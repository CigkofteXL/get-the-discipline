import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_l10n.dart';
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

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  bool _initialLockChecked = false;
  bool _pinLocked = false;
  bool _pendingPanicOpen = false;
  bool _panicOpen = false;
  String _pinInput = '';
  bool _pinError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.setOpenPanicHandler(_handleExternalPanicTrigger);
    unawaited(_checkPendingPanicLaunch());
  }

  @override
  void dispose() {
    widget.controller.setOpenPanicHandler(null);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _checkPendingPanicLaunch() async {
    final pending = await widget.controller.consumePendingPanicLaunch();
    if (pending && mounted) {
      _handleExternalPanicTrigger();
    }
  }

  void _handleExternalPanicTrigger() {
    if (!mounted) return;
    if (!widget.controller.initialized ||
        !widget.controller.onboardingCompleted ||
        (_pinLocked && widget.controller.hasAppPin)) {
      _pendingPanicOpen = true;
      return;
    }
    _pendingPanicOpen = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_panicOpen) {
        _openPanicMode();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      if (widget.controller.hasAppPin && !_pinLocked) {
        setState(() {
          _pinLocked = true;
          _pinInput = '';
          _pinError = false;
        });
      }
    } else if (state == AppLifecycleState.resumed) {
      widget.controller.syncFocusTimer();
      widget.controller.refreshStrictModeStatus();
      widget.controller.refreshVpnStatus();
      widget.controller.refreshBatteryOptimizationStatus();
      unawaited(_checkPendingPanicLaunch());
    }
  }

  void _onPinDigit(String digit) {
    if (_pinInput.length >= 4) return;
    HapticFeedback.selectionClick();
    final next = _pinInput + digit;
    if (next.length < 4) {
      setState(() {
        _pinInput = next;
        _pinError = false;
      });
      return;
    }
    if (widget.controller.verifyAppPin(next)) {
      HapticFeedback.lightImpact();
      setState(() {
        _pinLocked = false;
        _pinInput = '';
        _pinError = false;
      });
      if (_pendingPanicOpen) {
        _pendingPanicOpen = false;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_panicOpen) {
            _openPanicMode();
          }
        });
      }
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _pinInput = '';
        _pinError = true;
      });
    }
  }

  void _onPinBackspace() {
    if (_pinInput.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pinInput = _pinInput.substring(0, _pinInput.length - 1);
      _pinError = false;
    });
  }

  Future<void> _openPanicMode() async {
    if (_panicOpen) return;
    _panicOpen = true;
    HapticFeedback.heavyImpact();
    final remaining = widget.controller.urgeCooldownRemaining;
    final minsLeft = (remaining.inSeconds / 60).ceil();

    final conquered = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PanicScreen(
          manifesto: widget.controller.localizedManifesto,
          reasons: widget.controller.reasons
              .map(AppL10n.translateDefaultText)
              .toList(),
          actions: widget.controller.panicActions
              .map(AppL10n.translateDefaultText)
              .toList(),
          canRecordUrge: widget.controller.canRecordConqueredUrge,
          cooldownMinutesLeft: minsLeft,
        ),
      ),
    );
    _panicOpen = false;
    if (conquered == true && mounted) {
      final recorded = widget.controller.recordConqueredUrge();
      final nextMinsLeft =
          (widget.controller.urgeCooldownRemaining.inSeconds / 60).ceil();
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            recorded
                ? AppL10n.t('Dürtüyü yendin! (+25 XP)', 'Urge conquered! (+25 XP)')
                : AppL10n.t(
                    'Krizden çıkıldı. Yeni puan için $nextMinsLeft dk bekle.',
                    'Exited panic mode. Wait $nextMinsLeft min for next XP.',
                  ),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Widget _buildPinLockScreen() {
    return Scaffold(
      backgroundColor: GtdColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: GtdColors.accentSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: GtdColors.accent.withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Icon(
                      Icons.lock_rounded,
                      size: 22,
                      color: GtdColors.accent,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'GTD',
                    style: GtdText.display(
                      size: 20,
                      letterSpacing: 3.0,
                      color: GtdColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _pinError
                        ? AppL10n.t('PIN hatalı, tekrar dene', 'Incorrect PIN, try again')
                        : AppL10n.t('4 haneli PIN kodunu gir', 'Enter your 4-digit PIN'),
                    style: TextStyle(
                      fontSize: 13,
                      color:
                          _pinError ? GtdColors.danger : GtdColors.textSecondary,
                      fontWeight: _pinError ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 26),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(4, (i) {
                      final filled = i < _pinInput.length;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        width: 14,
                        height: 14,
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: filled
                              ? GtdColors.accent
                              : (_pinError
                                  ? GtdColors.dangerSoft
                                  : GtdColors.surfaceHighlight),
                          border: Border.all(
                            color: filled
                                ? GtdColors.accent
                                : (_pinError
                                    ? GtdColors.danger
                                    : GtdColors.borderStrong),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 34),
                  _pinRow(const ['1', '2', '3']),
                  const SizedBox(height: 12),
                  _pinRow(const ['4', '5', '6']),
                  const SizedBox(height: 12),
                  _pinRow(const ['7', '8', '9']),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(width: 72, height: 60),
                      const SizedBox(width: 16),
                      _pinKey('0', () => _onPinDigit('0')),
                      const SizedBox(width: 16),
                      SizedBox(
                        width: 72,
                        height: 60,
                        child: InkWell(
                          onTap: _onPinBackspace,
                          borderRadius: BorderRadius.circular(16),
                          child: const Center(
                            child: Icon(
                              Icons.backspace_outlined,
                              size: 22,
                              color: GtdColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pinRow(List<String> digits) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _pinKey(digits[0], () => _onPinDigit(digits[0])),
        const SizedBox(width: 16),
        _pinKey(digits[1], () => _onPinDigit(digits[1])),
        const SizedBox(width: 16),
        _pinKey(digits[2], () => _onPinDigit(digits[2])),
      ],
    );
  }

  Widget _pinKey(String label, VoidCallback onTap) {
    return SizedBox(
      width: 72,
      height: 60,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: GtdColors.surfaceElevated,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: GtdColors.borderSubtle),
          ),
          child: Text(
            label,
            style: GtdText.display(size: 24, letterSpacing: 0),
          ),
        ),
      ),
    );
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

        if (!_initialLockChecked) {
          _initialLockChecked = true;
          _pinLocked = widget.controller.hasAppPin;
        }

        if (!widget.controller.onboardingCompleted) {
          return OnboardingScreen(controller: widget.controller);
        }

        if (_pinLocked && widget.controller.hasAppPin) {
          return _buildPinLockScreen();
        }

        if (_pendingPanicOpen && !_panicOpen) {
          _pendingPanicOpen = false;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && !_panicOpen) {
              _openPanicMode();
            }
          });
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

        final titleText =
            widget.controller.discreetMode ? 'GTD' : 'GET THE DISCIPLINE';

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
                Expanded(
                  child: Text(
                    titleText,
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
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          size: 13,
                          color: GtdColors.danger,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          AppL10n.t('KRİZ', 'PANIC'),
                          style: const TextStyle(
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
    final items = [
      (
        icon: Icons.home_outlined,
        active: Icons.home_rounded,
        label: AppL10n.t('Ana Sayfa', 'Home'),
      ),
      (
        icon: Icons.calendar_month_outlined,
        active: Icons.calendar_month_rounded,
        label: AppL10n.t('Takvim', 'Calendar'),
      ),
      (
        icon: Icons.check_circle_outline_rounded,
        active: Icons.check_circle_rounded,
        label: AppL10n.t('Görevler', 'Tasks'),
      ),
      (
        icon: Icons.menu_book_outlined,
        active: Icons.menu_book_rounded,
        label: AppL10n.t('Rehber', 'Guide'),
      ),
      (
        icon: Icons.settings_outlined,
        active: Icons.settings_rounded,
        label: AppL10n.t('Ayarlar', 'Settings'),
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
