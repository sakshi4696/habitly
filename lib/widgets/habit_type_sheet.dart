import 'package:flutter/material.dart';
import '../models/habit.dart';

/// Bottom sheet shown when the user taps "+": asks what kind of habit
/// they want before opening the matching add screen. Returns null if the
/// sheet is dismissed.
Future<HabitType?> showHabitTypeSheet(BuildContext context) {
  return showModalBottomSheet<HabitType>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (context) => const _HabitTypeSheet(),
  );
}

class _HabitTypeSheet extends StatelessWidget {
  const _HabitTypeSheet();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      decoration: const BoxDecoration(
        color: Color(0xFFFFFBFA),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.black12,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'New Habit',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'How do you want to track it?',
              style: TextStyle(
                fontSize: 14,
                color: Colors.black.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 18),
            const _TypeOption(
              type: HabitType.yesNo,
              emoji: '✅',
              color: Color(0xFFD9F2E3), // mint, from the habit card palette
              title: 'Yes or No',
              example:
                  'e.g. Did you wake up early today? Did you exercise? Did you meditate?',
            ),
            const SizedBox(height: 12),
            const _TypeOption(
              type: HabitType.measurable,
              emoji: '📏',
              color: Color(0xFFDCE7FF), // periwinkle, from the habit card palette
              title: 'Measurable',
              example:
                  'e.g. How many km did you run today? How many pages did you read?',
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeOption extends StatelessWidget {
  final HabitType type;
  final String emoji;
  final Color color;
  final String title;
  final String example;

  const _TypeOption({
    required this.type,
    required this.emoji,
    required this.color,
    required this.title,
    required this.example,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.pop(context, type),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.6),
                  shape: BoxShape.circle,
                ),
                child: Text(emoji, style: const TextStyle(fontSize: 26)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      example,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.3,
                        color: Colors.black.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, color: Colors.black.withOpacity(0.5)),
            ],
          ),
        ),
      ),
    );
  }
}
