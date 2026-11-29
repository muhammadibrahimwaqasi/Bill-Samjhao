import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/format.dart';

/// Hero panel ka "fuse": last date jitni qareeb, peeli line utni bhari.
/// Last date guzar jaye to laal.
class DueMeter extends StatelessWidget {
  final String? dueDate;
  const DueMeter({super.key, required this.dueDate});

  @override
  Widget build(BuildContext context) {
    final days = daysLeft(dueDate);
    final overdue = days != null && days < 0;
    final barColor = overdue ? const Color(0xFFFF8A80) : AppColors.volt;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: dueProgress(dueDate)),
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 8,
              color: barColor,
              backgroundColor: Colors.white.withValues(alpha: 0.14),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text(
              dueText(dueDate),
              style: AppText.font(
                  size: 14, weight: FontWeight.w600, color: barColor),
            ),
            const Spacer(),
            if (dueDate != null)
              Text(
                'Due ${formatDate(dueDate)}',
                style: AppText.font(
                    size: 13, color: Colors.white.withValues(alpha: 0.7)),
              ),
          ],
        ),
      ],
    );
  }
}
