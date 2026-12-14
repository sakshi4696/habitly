enum HabitType { yesNo, measurable }

class Habit {
  final String id;
  String name;
  // For measurable habits, a day is in here once its logged value reaches
  // the target. Keeping this list in sync means streaks, stats, progress
  // and the calendar all work for both habit types without changes.
  List<String> completedDates; // stored as 'yyyy-MM-dd' strings
  final DateTime createdAt;

  final HabitType type;
  // Measurable habits only: the daily goal (e.g. 10), its unit
  // (e.g. "pages"), and the amount logged on each day.
  double target;
  String unit;
  Map<String, double> values;

  Habit({
    required this.id,
    required this.name,
    List<String>? completedDates,
    DateTime? createdAt,
    this.type = HabitType.yesNo,
    this.target = 1,
    this.unit = '',
    Map<String, double>? values,
  })  : completedDates = completedDates ?? [],
        createdAt = createdAt ?? DateTime.now(),
        values = values ?? {};

  bool get isMeasurable => type == HabitType.measurable;

  double valueOn(String dateStr) => values[dateStr] ?? 0;

  // Logs an amount for a day and marks the day done when it hits the target.
  void setValue(String dateStr, double value) {
    if (value <= 0) {
      values.remove(dateStr);
    } else {
      values[dateStr] = value;
    }
    completedDates.remove(dateStr);
    if (value >= target) completedDates.add(dateStr);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'completedDates': completedDates,
        'createdAt': createdAt.toIso8601String(),
        'type': type.name,
        if (isMeasurable) ...{
          'target': target,
          'unit': unit,
          'values': values,
        },
      };

  factory Habit.fromJson(Map<String, dynamic> json) {
    final dates = List<String>.from(json['completedDates'] ?? []);

    // Habits saved before this field existed won't have 'createdAt'.
    // Best guess for those: use their earliest completed date, or
    // today if they have no history at all yet.
    DateTime createdAt;
    if (json['createdAt'] != null) {
      createdAt = DateTime.parse(json['createdAt']);
    } else if (dates.isNotEmpty) {
      final parsedDates = dates.map(DateTime.parse).toList()..sort();
      createdAt = parsedDates.first;
    } else {
      createdAt = DateTime.now();
    }

    // Habits saved before habit types existed are all Yes/No.
    final type = json['type'] == HabitType.measurable.name
        ? HabitType.measurable
        : HabitType.yesNo;
    final rawValues = (json['values'] as Map?) ?? const {};

    return Habit(
      id: json['id'],
      name: capitalizeFirst(json['name']),
      completedDates: dates,
      createdAt: createdAt,
      type: type,
      target: (json['target'] as num?)?.toDouble() ?? 1,
      unit: json['unit'] ?? '',
      values: rawValues.map(
        (k, v) => MapEntry(k as String, (v as num).toDouble()),
      ),
    );
  }

  bool get isDoneToday => completedDates.contains(_formatDate(DateTime.now()));

  // Counts consecutive days ending today (or yesterday, if today isn't done yet)
  int get streak {
    int count = 0;
    DateTime day = DateTime.now();

    if (!completedDates.contains(_formatDate(day))) {
      day = day.subtract(const Duration(days: 1));
    }

    while (completedDates.contains(_formatDate(day))) {
      count++;
      day = day.subtract(const Duration(days: 1));
    }
    return count;
  }

  static String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

// Shows 5 instead of 5.0, but keeps 2.5 as is.
String formatAmount(double value) =>
    value == value.roundToDouble() ? value.toInt().toString() : value.toString();

// "sleep" -> "Sleep". Only the first letter changes; the rest is left as typed.
String capitalizeFirst(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return trimmed;
  return trimmed[0].toUpperCase() + trimmed.substring(1);
}
