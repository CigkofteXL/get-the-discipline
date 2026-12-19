import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/gtd_models.dart';
import '../state/gtd_controller.dart';
import 'app_theme.dart';

class AddictionSwitcherBar extends StatelessWidget {
  const AddictionSwitcherBar({
    super.key,
    required this.controller,
  });

  final GtdController controller;

  @override
  Widget build(BuildContext context) {
    final addictions = controller.addictions;
    final activeId = controller.activeAddictionId;
    if (addictions.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: addictions.map((tracker) {
              final selected = tracker.id == activeId;
              final compact = formatDurationCompact(
                controller.elapsedFor(tracker).inSeconds,
              );
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () {
                    if (selected) return;
                    HapticFeedback.selectionClick();
                    controller.selectAddiction(tracker.id);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? GtdColors.accentSoft
                          : GtdColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected
                            ? GtdColors.accent.withValues(alpha: 0.75)
                            : GtdColors.borderSubtle,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected
                                ? GtdColors.accent
                                : GtdColors.textMuted,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          tracker.localizedName,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? GtdColors.textPrimary
                                : GtdColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          compact,
                          style: GtdText.mono(
                            size: 11,
                            color: selected
                                ? GtdColors.accent
                                : GtdColors.textMuted,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }
}
