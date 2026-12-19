import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/models/gtd_models.dart';
import '../../core/state/gtd_controller.dart';
import '../../core/theme/app_theme.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.controller});

  final GtdController controller;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _totalSteps = 4;

  int _step = 0;
  int _cleanDaysAgo = 0;
  DateTime? _customStartDate;
  final Set<String> _selectedTriggers = {'Gece Geç Saat', 'Stres'};
  late final TextEditingController _addictionController;
  late final TextEditingController _moneyController;
  late final TextEditingController _minutesController;
  late final TextEditingController _manifestoController;
  bool _manifestoEdited = false;

  List<({int days, String label, String sub})> get _dayPresets => [
        (
          days: 0,
          label: AppL10n.t('Şimdi başlıyorum', 'Starting right now'),
          sub: AppL10n.t(
            'Sayaç 00:00:00 olarak başlar',
            'Counter begins at 00:00:00',
          ),
        ),
        (
          days: 1,
          label: AppL10n.t('1 gündür temizim', 'Clean for 1 day'),
          sub: AppL10n.t('Dünden devam et', 'Continue from yesterday'),
        ),
        (
          days: 3,
          label: AppL10n.t('3 gündür temizim', 'Clean for 3 days'),
          sub: AppL10n.t(
            'İlk 3 gün takvime işlenir',
            'First 3 days logged on calendar',
          ),
        ),
        (
          days: 7,
          label: AppL10n.t('1 haftadır temizim', 'Clean for 1 week'),
          sub: AppL10n.t(
            '7 günlük zincirle başla',
            'Start with a 7-day chain',
          ),
        ),
        (
          days: 14,
          label: AppL10n.t('14 gündür temizim', 'Clean for 14 days'),
          sub: AppL10n.t(
            '2 haftalık seriyi taşı',
            'Carry over your 2-week streak',
          ),
        ),
      ];

  List<String> get _manifestoPresets => AppL10n.isEnglish
      ? const [
          'I will not trade my self-respect and future for instant gratification.',
          'I will master my mind, my time, and my body.',
          'I take ownership instead of escaping when things get hard.',
        ]
      : const [
          'Anlık hazlar için özsaygımı ve geleceğimi satmayacağım.',
          'Zihnime, vaktime ve bedenime hakim olacağım.',
          'Zor anlarda kaçmak yerine sorumluluk alıyorum.',
        ];

  @override
  void initState() {
    super.initState();
    _addictionController = TextEditingController();
    _moneyController = TextEditingController();
    _minutesController = TextEditingController();
    _manifestoController = TextEditingController(
      text: widget.controller.localizedManifesto,
    );
  }

  @override
  void dispose() {
    _addictionController.dispose();
    _moneyController.dispose();
    _minutesController.dispose();
    _manifestoController.dispose();
    super.dispose();
  }

  DateTime get _resolvedStartDate {
    if (_customStartDate != null) return _customStartDate!;
    if (_cleanDaysAgo <= 0) return DateTime.now();
    return DateTime.now().subtract(Duration(days: _cleanDaysAgo));
  }

  String get _resolvedAddictionName {
    final name = _addictionController.text.trim();
    return name.isEmpty ? AppL10n.t('Hedefim', 'My Goal') : name;
  }

  double get _resolvedDailyMoney {
    final raw = _moneyController.text.trim().replaceAll(',', '.');
    return double.tryParse(raw) ?? 0;
  }

  int get _resolvedDailyMinutes {
    return int.tryParse(_minutesController.text.trim()) ?? 0;
  }

  void _toggleLanguage() {
    HapticFeedback.selectionClick();
    final nextCode = AppL10n.isEnglish ? 'tr' : 'en';
    widget.controller.setLanguageCode(nextCode);
    if (!_manifestoEdited) {
      _manifestoController.text = widget.controller.localizedManifesto;
    }
    setState(() {});
  }

  Future<void> _pickCustomDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _resolvedStartDate,
      firstDate: now.subtract(const Duration(days: 365)),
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
    if (picked != null) {
      setState(() {
        _customStartDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          now.hour,
          now.minute,
        );
        _cleanDaysAgo = -1;
      });
    }
  }

  void _finish() {
    widget.controller.completeOnboarding(
      addictionName: _addictionController.text.trim().isEmpty
          ? null
          : _addictionController.text.trim(),
      dailyMoneyCost: _resolvedDailyMoney,
      dailyMinutesSpent: _resolvedDailyMinutes,
      streakStart: _resolvedStartDate,
      triggers: _selectedTriggers.toList(),
      manifesto: _manifestoEdited
          ? _manifestoController.text
          : widget.controller.manifesto,
    );
  }

  void _next() {
    HapticFeedback.lightImpact();
    if (_step < _totalSteps - 1) {
      setState(() => _step += 1);
      return;
    }
    _finish();
  }

  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$d.$m.${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GtdColors.bg,
      body: Stack(
        children: [
          Positioned(
            top: -120,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: Container(
                  width: 360,
                  height: 360,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        GtdColors.accent.withValues(alpha: 0.14),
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
                constraints: const BoxConstraints(maxWidth: 500),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Bar
                      Row(
                        children: [
                          if (_step > 0)
                            IconButton(
                              onPressed: () => setState(() => _step -= 1),
                              icon: const Icon(
                                Icons.arrow_back_rounded,
                                size: 20,
                                color: GtdColors.textSecondary,
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            )
                          else
                            Text(
                              'GTD',
                              style: GtdText.display(
                                size: 15,
                                letterSpacing: 3.0,
                                color: GtdColors.accent,
                              ),
                            ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Row(
                              children: List.generate(_totalSteps, (i) {
                                final active = i <= _step;
                                return Expanded(
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 240),
                                    height: 3,
                                    margin: EdgeInsets.only(
                                      right: i < _totalSteps - 1 ? 6 : 0,
                                    ),
                                    decoration: BoxDecoration(
                                      color: active
                                          ? GtdColors.accent
                                          : GtdColors.border,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                          const SizedBox(width: 10),
                          GestureDetector(
                            onTap: _toggleLanguage,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: GtdColors.surfaceElevated,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: GtdColors.borderSubtle,
                                ),
                              ),
                              child: Text(
                                AppL10n.isEnglish ? 'EN' : 'TR',
                                style: GtdText.mono(
                                  size: 10.5,
                                  weight: FontWeight.w700,
                                  color: GtdColors.accent,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          TextButton(
                            onPressed: _finish,
                            style: TextButton.styleFrom(
                              foregroundColor: GtdColors.textMuted,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              AppL10n.t('Atla', 'Skip'),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 240),
                          child: SingleChildScrollView(
                            key: ValueKey<String>(
                              '$_step-${AppL10n.isEnglish}',
                            ),
                            child: _buildStep(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _next,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: GtdColors.textPrimary,
                            foregroundColor: GtdColors.bg,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            _step < _totalSteps - 1
                                ? AppL10n.t('DEVAM ET', 'CONTINUE')
                                : AppL10n.t('BAŞLA', 'GET STARTED'),
                            style: GtdText.label(
                              size: 12,
                              color: GtdColors.bg,
                              letterSpacing: 1.8,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep() {
    if (_step == 0) {
      final currentText = _addictionController.text.trim();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppL10n.t('ADIM 01 / 04', 'STEP 01 / 04'),
            style: GtdText.label(color: GtdColors.accent),
          ),
          const SizedBox(height: 12),
          Text(
            AppL10n.t(
              'Neyi bırakmak istiyorsun?',
              'What do you want to quit?',
            ),
            style: GtdText.display(
              size: 30,
              letterSpacing: -0.8,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppL10n.t(
              'İlk sayacını seç ya da kendi hedefini yaz. İstersen sonra birden fazla sayaç ekleyebilirsin.',
              'Pick your first counter or type your own goal. You can add more counters anytime.',
            ),
            style: const TextStyle(
              fontSize: 14,
              color: GtdColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 22),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: kAddictionPresets.map((preset) {
              final display = AppL10n.translateAddictionPreset(preset);
              final selected =
                  currentText.toLowerCase() == preset.toLowerCase() ||
                      currentText.toLowerCase() == display.toLowerCase();
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _addictionController.text = display);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? GtdColors.accentSoft
                        : GtdColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected
                          ? GtdColors.accent
                          : GtdColors.borderSubtle,
                    ),
                  ),
                  child: Text(
                    display,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? GtdColors.accent
                          : GtdColors.textSecondary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _addictionController,
            maxLength: 28,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontSize: 14, color: GtdColors.textPrimary),
            decoration: gtdInputDecoration(
              AppL10n.t(
                'Veya kendi hedefini yaz (örn. Bahis, Kahve, Reels)',
                'Or type your own goal (e.g. Betting, Coffee, Reels)',
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            AppL10n.t(
              'TASARRUF HESABI (İSTEĞE BAĞLI)',
              'SAVINGS TRACKER (OPTIONAL)',
            ),
            style: GtdText.label(size: 10, letterSpacing: 1.4),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _moneyController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: GtdColors.textPrimary,
                  ),
                  decoration: gtdInputDecoration(
                    AppL10n.t('Günlük TL (örn. 90)', 'Daily cost (e.g. 10)'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _minutesController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: GtdColors.textPrimary,
                  ),
                  decoration: gtdInputDecoration(
                    AppL10n.t('Günlük dk (örn. 60)', 'Daily min (e.g. 60)'),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    if (_step == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppL10n.t('ADIM 02 / 04', 'STEP 02 / 04'),
            style: GtdText.label(color: GtdColors.accent),
          ),
          const SizedBox(height: 12),
          Text(
            AppL10n.t('Başlangıç tarihin ne?', 'When did you start?'),
            style: GtdText.display(
              size: 30,
              letterSpacing: -0.8,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppL10n.t(
              '$_resolvedAddictionName için zaten birkaç gündür temizsen serini sıfırlamadan doğrudan taşıyabilirsin.',
              'If you are already clean on $_resolvedAddictionName, bring your existing streak right over.',
            ),
            style: const TextStyle(
              fontSize: 14,
              color: GtdColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          ..._dayPresets.map((preset) {
            final selected =
                _customStartDate == null && _cleanDaysAgo == preset.days;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _cleanDaysAgo = preset.days;
                    _customStartDate = null;
                  });
                },
                child: GtdCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 15,
                  ),
                  radius: 16,
                  highlight: selected,
                  borderColor: selected
                      ? GtdColors.accent.withValues(alpha: 0.7)
                      : null,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              preset.label,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: GtdColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              preset.sub,
                              style: const TextStyle(
                                fontSize: 12,
                                color: GtdColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        selected
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 20,
                        color:
                            selected ? GtdColors.accent : GtdColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 4),
          GestureDetector(
            onTap: _pickCustomDate,
            child: GtdCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              radius: 16,
              highlight: _customStartDate != null,
              borderColor: _customStartDate != null
                  ? GtdColors.accent.withValues(alpha: 0.7)
                  : null,
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 18,
                    color: GtdColors.accent,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _customStartDate == null
                          ? AppL10n.t(
                              'Takvimden özel tarih seç',
                              'Pick a custom date from calendar',
                            )
                          : AppL10n.t(
                              'Seçilen tarih: ${_formatDate(_customStartDate!)}',
                              'Selected date: ${_formatDate(_customStartDate!)}',
                            ),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: GtdColors.textPrimary,
                      ),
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
        ],
      );
    }

    if (_step == 2) {
      final selectedDisplay =
          _selectedTriggers.map(AppL10n.translateTrigger).join(', ');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppL10n.t('ADIM 03 / 04', 'STEP 03 / 04'),
            style: GtdText.label(color: GtdColors.accent),
          ),
          const SizedBox(height: 12),
          Text(
            AppL10n.t(
              'Seni en çok ne tetikliyor?',
              'What triggers you the most?',
            ),
            style: GtdText.display(
              size: 30,
              letterSpacing: -0.8,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppL10n.t(
              'Tetikleyiciyi tanımak önlem almayı kolaylaştırır. Birden fazla seçebilirsin.',
              'Knowing your triggers makes prevention easier. Select as many as apply.',
            ),
            style: const TextStyle(
              fontSize: 14,
              color: GtdColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: kTriggers.map((trigger) {
              final selected = _selectedTriggers.contains(trigger);
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    if (selected && _selectedTriggers.length > 1) {
                      _selectedTriggers.remove(trigger);
                    } else {
                      _selectedTriggers.add(trigger);
                    }
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? GtdColors.accentSoft
                        : GtdColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? GtdColors.accent
                          : GtdColors.borderSubtle,
                    ),
                  ),
                  child: Text(
                    AppL10n.translateTrigger(trigger),
                    style: TextStyle(
                      fontSize: 14,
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
          const SizedBox(height: 24),
          GtdCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.shield_outlined,
                  size: 18,
                  color: GtdColors.accent,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    AppL10n.t(
                      'Seçtiğin tetikleyiciler ($selectedDisplay) Ayarlar bölümünde izlenir; istediğin zaman değiştirebilirsin.',
                      'Selected triggers ($selectedDisplay) are tracked in Settings and can be edited anytime.',
                    ),
                    style: const TextStyle(
                      fontSize: 12,
                      color: GtdColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppL10n.t('ADIM 04 / 04', 'STEP 04 / 04'),
          style: GtdText.label(color: GtdColors.accent),
        ),
        const SizedBox(height: 12),
        Text(
          AppL10n.t('Neden başlıyorsun?', 'Why are you starting?'),
          style: GtdText.display(
            size: 30,
            letterSpacing: -0.8,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          AppL10n.t(
            'Zorlandığın anda ekranı açtığında seni durduracak en net sebebi yaz.',
            'Write the clearest reason that will stop you when urges hit.',
          ),
          style: const TextStyle(
            fontSize: 14,
            color: GtdColors.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 22),
        TextField(
          controller: _manifestoController,
          maxLines: 4,
          onChanged: (_) => _manifestoEdited = true,
          style: const TextStyle(
            fontSize: 15,
            color: GtdColors.textPrimary,
            height: 1.55,
          ),
          decoration: gtdInputDecoration(
            AppL10n.t(
              'Kendine verdiğin sözü buraya yaz...',
              'Write your commitment to yourself here...',
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          AppL10n.t('HAZIR SEÇENEKLER', 'QUICK PRESETS'),
          style: GtdText.label(size: 10),
        ),
        const SizedBox(height: 10),
        ..._manifestoPresets.map((line) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _manifestoController.text = line;
                  _manifestoEdited = true;
                });
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: GtdColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: GtdColors.borderSubtle),
                ),
                child: Text(
                  '"$line"',
                  style: const TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: GtdColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
