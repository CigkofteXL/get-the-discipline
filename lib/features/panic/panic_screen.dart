import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';

class PanicScreen extends StatefulWidget {
  const PanicScreen({super.key, required this.manifesto});

  final String manifesto;

  @override
  State<PanicScreen> createState() => _PanicScreenState();
}

class _PanicScreenState extends State<PanicScreen> {
  int _cycleTick = 0;
  Timer? _breathTimer;

  final List<bool> _completedActions = [false, false, false, false];

  static const List<String> _actions = [
    'Telefonu bırak ve hemen ayağa kalk.',
    'Yüzünü ve enseni soğuk suyla yıka.',
    'Hemen 20 şınav veya 30 squat çek.',
    'Yalnız olduğun odadan derhal çık.',
  ];

  @override
  void initState() {
    super.initState();
    _breathTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        _cycleTick = (_cycleTick + 1) % 16;
      });
    });
  }

  @override
  void dispose() {
    _breathTimer?.cancel();
    super.dispose();
  }

  String get _phaseLabel {
    if (_cycleTick < 4) return 'NEFES AL';
    if (_cycleTick < 8) return 'TUT';
    if (_cycleTick < 12) return 'YAVAŞÇA VER';
    return 'BEKLE';
  }

  double get _orbSize => _cycleTick < 8 ? 156 : 104;

  int get _phaseCountdown => 4 - (_cycleTick % 4);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GtdColors.bg,
      appBar: AppBar(
        title: const Text('ACİL MÜDAHALE'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        GtdColors.danger.withValues(alpha: 0.16),
                        GtdColors.surface,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: GtdColors.danger.withValues(alpha: 0.65),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'ANLIK DÜRTÜ GEÇİCİDİR, PİŞMANLIK KALICI.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                          color: GtdColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        height: 168,
                        child: Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 900),
                            curve: Curves.easeInOut,
                            width: _orbSize,
                            height: _orbSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: GtdColors.danger.withValues(alpha: 0.14),
                              border: Border.all(
                                color: GtdColors.danger,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      GtdColors.danger.withValues(alpha: 0.28),
                                  blurRadius: 28,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '$_phaseCountdown',
                                  style: const TextStyle(
                                    fontSize: 38,
                                    fontWeight: FontWeight.w800,
                                    height: 1,
                                    color: GtdColors.textPrimary,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _phaseLabel,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.4,
                                    color: GtdColors.danger,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        '4-4-4-4 Kutu Nefes Tekniği ile nabzını düşür.',
                        style: TextStyle(
                          fontSize: 12,
                          color: GtdColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                GtdCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'KENDİNE VERDİĞİN SÖZ',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                          color: GtdColors.gold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '"${widget.manifesto}"',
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
                const SizedBox(height: 16),
                const Text(
                  'ŞİMDİ UYGULA',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    color: GtdColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                ...List.generate(_actions.length, (i) {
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
                            ? GtdColors.emerald.withValues(alpha: 0.1)
                            : GtdColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: done ? GtdColors.emerald : GtdColors.border,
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
                                ? GtdColors.emerald
                                : GtdColors.textSecondary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _actions[i],
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: done
                                    ? GtdColors.textSecondary
                                    : GtdColors.textPrimary,
                                decoration:
                                    done ? TextDecoration.lineThrough : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GtdColors.textPrimary,
                    foregroundColor: GtdColors.bg,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'DÜRTÜYÜ YENDİM — KONTROL BENDE (+25 XP)',
                    style: TextStyle(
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
    );
  }
}
