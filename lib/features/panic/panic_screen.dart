import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/gtd_l10n.dart';
import '../../core/models/gtd_models.dart';
import '../../core/theme/app_theme.dart';

class PanicScreen extends StatefulWidget {
  const PanicScreen({
    super.key,
    required this.manifesto,
    required this.reasons,
    this.actions = kDefaultPanicActions,
    this.canRecordUrge = true,
    this.cooldownMinutesLeft = 0,
    this.isEnglish = false,
  });

  final String manifesto;
  final List<String> reasons;
  final List<String> actions;
  final bool canRecordUrge;
  final int cooldownMinutesLeft;
  final bool isEnglish;

  @override
  State<PanicScreen> createState() => _PanicScreenState();
}

class _PanicScreenState extends State<PanicScreen> {
  int _cycleTick = 0;
  int _reasonIndex = 0;
  bool _submitted = false;
  Timer? _breathTimer;

  late final GtdL10n _l;
  late final List<String> _resolvedActions;
  late final List<bool> _completedActions;

  List<String> get _allReminders {
    final m = _l.defaultManifesto(widget.manifesto.trim());
    final items = <String>[
      if (m.isNotEmpty) m,
      ...widget.reasons
          .where((r) => r.trim() != widget.manifesto.trim())
          .map((r) => _l.defaultManifesto(r.trim())),
    ];
    if (items.isEmpty) {
      return [
        _l.t(
          'Anlık dürtü geçicidir, pişmanlık kalıcı.',
          'The urge is temporary; regret lasts.',
        ),
      ];
    }
    return items;
  }

  @override
  void initState() {
    super.initState();
    _l = GtdL10n(isEn: widget.isEnglish);
    final cleaned = widget.actions
        .map((a) => _l.defaultPanicAction(a.trim()))
        .where((a) => a.isNotEmpty)
        .toList();
    _resolvedActions = cleaned.isEmpty
        ? kDefaultPanicActions.map(_l.defaultPanicAction).toList()
        : cleaned;
    _completedActions = List<bool>.filled(_resolvedActions.length, false);

    _breathTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        _cycleTick = (_cycleTick + 1) % 16;
        if (_cycleTick == 0 && _allReminders.length > 1) {
          _reasonIndex = (_reasonIndex + 1) % _allReminders.length;
        }
      });
    });
  }

  @override
  void dispose() {
    _breathTimer?.cancel();
    super.dispose();
  }

  void _finish(bool conquered) {
    if (_submitted) return;
    _submitted = true;
    Navigator.of(context).pop(conquered);
  }

  String get _phaseLabel {
    if (_cycleTick < 4) return _l.t('NEFES AL', 'INHALE');
    if (_cycleTick < 8) return _l.t('TUT', 'HOLD');
    if (_cycleTick < 12) return _l.t('YAVAŞÇA VER', 'EXHALE');
    return _l.t('BEKLE', 'HOLD');
  }

  double get _orbSize => _cycleTick < 8 ? 168 : 112;

  int get _phaseCountdown => 4 - (_cycleTick % 4);

  @override
  Widget build(BuildContext context) {
    final reminders = _allReminders;
    final activeReminder = reminders[_reasonIndex % reminders.length];
    final buttonText = widget.canRecordUrge
        ? _l.t('DÜRTÜYÜ YENDİM (+25 XP)', 'URGE CONQUERED (+25 XP)')
        : _l.t(
            'KRİZDEN ÇIK (${widget.cooldownMinutesLeft} DK BEKLEME)',
            'EXIT PANIC (${widget.cooldownMinutesLeft} MIN COOLDOWN)',
          );

    return Scaffold(
      backgroundColor: GtdColors.bg,
      appBar: AppBar(
        title: Text(_l.t('KRİZ MODU', 'PANIC MODE')),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => _finish(false),
        ),
      ),
      body: Stack(
        children: [
          Positioned(
            top: -80,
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
                        GtdColors.danger.withValues(alpha: 0.16),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                  children: [
                    Column(
                      children: [
                        Text(
                          _l.t(
                            'ANLIK DÜRTÜ GEÇİCİDİR, PİŞMANLIK KALICI.',
                            'THE URGE IS TEMPORARY. REGRET LASTS.',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.6,
                            color: GtdColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          height: 184,
                          child: Center(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 900),
                              curve: Curves.easeInOut,
                              width: _orbSize,
                              height: _orbSize,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: GtdColors.dangerSoft,
                                border: Border.all(
                                  color: GtdColors.danger,
                                  width: 1.8,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: GtdColors.danger
                                        .withValues(alpha: 0.28),
                                    blurRadius: 34,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '$_phaseCountdown',
                                    style: GtdText.display(size: 42),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _phaseLabel,
                                    style: GtdText.label(
                                      size: 10.5,
                                      color: GtdColors.danger,
                                      letterSpacing: 1.8,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _l.t(
                            '4-4-4-4 Kutu Nefes ile nabzını düşür.',
                            'Lower your heart rate with 4-4-4-4 box breathing.',
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            color: GtdColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    GestureDetector(
                      onTap: reminders.length > 1
                          ? () => setState(
                                () => _reasonIndex =
                                    (_reasonIndex + 1) % reminders.length,
                              )
                          : null,
                      child: GtdCard(
                        highlight: true,
                        borderColor: GtdColors.accent.withValues(alpha: 0.35),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            GtdSectionHeader(
                              title: _l.t('NEDEN BAŞLADIN?', 'WHY YOU STARTED'),
                              trailing: reminders.length > 1
                                  ? Text(
                                      '${_reasonIndex + 1}/${reminders.length} · ${_l.t('Değiştir', 'Next')}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: GtdColors.textMuted,
                                      ),
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 10),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 250),
                              child: Text(
                                '"$activeReminder"',
                                key: ValueKey<String>(activeReminder),
                                style: const TextStyle(
                                  fontSize: 15,
                                  height: 1.55,
                                  fontStyle: FontStyle.italic,
                                  color: GtdColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    GtdSectionHeader(
                      title: _l.t('ŞİMDİ UYGULA', 'TAKE ACTION NOW'),
                    ),
                    const SizedBox(height: 10),
                    ...List.generate(_resolvedActions.length, (i) {
                      final done = _completedActions[i];
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _completedActions[i] = !done);
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: done
                                ? GtdColors.accentSoft
                                : GtdColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: done
                                  ? GtdColors.accent
                                  : GtdColors.borderSubtle,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                done
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                size: 20,
                                color: done
                                    ? GtdColors.accent
                                    : GtdColors.textMuted,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _resolvedActions[i],
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: done
                                        ? GtdColors.textSecondary
                                        : GtdColors.textPrimary,
                                    decoration: done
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
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: () => _finish(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.canRecordUrge
                            ? GtdColors.textPrimary
                            : GtdColors.surfaceHighlight,
                        foregroundColor: widget.canRecordUrge
                            ? GtdColors.bg
                            : GtdColors.textPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        buttonText,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
