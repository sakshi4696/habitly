import 'package:flutter/material.dart';
import '../models/habit.dart';
import '../services/habit_storage.dart';
import '../widgets/habit_card.dart';
import '../widgets/date_strip.dart';
import 'add_habit_screen.dart';
import 'add_measurable_habit_screen.dart';
import '../widgets/habit_type_sheet.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:url_launcher/url_launcher.dart';
import '../ads/ad_service.dart';
import '../widgets/banner_ad_bar.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  List<Habit> _habits = [];
  bool _loading = true;
  // Always midnight, never "now" — a time of day here made today compare as
  // later than today's midnight, so today was treated as a future day and
  // its tick boxes were locked until the user picked a date in the strip.
  DateTime _today = _dateOnly(DateTime.now());
  late DateTime _selectedDate = _today;
  bool _showAdPrivacy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadHabits();
    AdService.ready.addListener(_checkAdPrivacy);
    _checkAdPrivacy();
  }

  // EU/UK users must be able to change their ad consent later, so a
  // privacy button appears in the app bar only where Google says it's needed.
  Future<void> _checkAdPrivacy() async {
    final required = await AdService.privacyOptionsRequired();
    if (mounted && required != _showAdPrivacy) {
      setState(() => _showAdPrivacy = required);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AdService.ready.removeListener(_checkAdPrivacy);
    super.dispose();
  }

  // The app can stay open in the background overnight. When it comes back
  // on a new day, move "today" forward so the user isn't left on yesterday.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final now = _dateOnly(DateTime.now());
    if (now == _today) return;
    setState(() {
      if (_selectedDate == _today) _selectedDate = now;
      _today = now;
    });
  }

  Future<void> _loadHabits() async {
    final habits = await HabitStorage.loadHabits();
    setState(() {
      _habits = habits;
      _loading = false;
    });
  }

  String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool get _isFutureSelected =>
      _dateOnly(_selectedDate).isAfter(_dateOnly(DateTime.now()));

  Future<void> _toggleForSelectedDate(Habit habit) async {
    if (_isFutureSelected) return; // safety net — UI already disables this
    final dateStr = _formatDate(_selectedDate);
    setState(() {
      if (habit.completedDates.contains(dateStr)) {
        habit.completedDates.remove(dateStr);
      } else {
        habit.completedDates.add(dateStr);
      }
    });
    await HabitStorage.saveHabits(_habits);
  }

  static const _playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.sakshi.habitly';

  Future<void> _rateApp() async {
    // in_app_review has no web implementation, so on Chrome (or any web
    // build) we just open the Play Store page in a new tab instead —
    // that way the button is still testable without an Android device.
    if (kIsWeb) {
      await launchUrl(Uri.parse(_playStoreUrl), webOnlyWindowName: '_blank');
      return;
    }

    final inAppReview = InAppReview.instance;
    if (await inAppReview.isAvailable()) {
      inAppReview.requestReview();
    } else {
      inAppReview.openStoreListing(appStoreId: 'com.sakshi.habitly');
    }
  }

  Future<void> _addHabit() async {
    final type = await showHabitTypeSheet(context);
    if (type == null || !mounted) return;
    final countBefore = _habits.length;
    if (type == HabitType.measurable) {
      await _addMeasurableHabit();
    } else {
      await _addYesNoHabits();
    }
    // Finishing "add a habit" is a natural break. Never shown while ticking
    // habits off; AdService also keeps a long cooldown between ads.
    if (_habits.length > countBefore) AdService.maybeShowInterstitial();
  }

  Future<void> _addMeasurableHabit() async {
    final draft = await Navigator.push<MeasurableHabitDraft>(
      context,
      MaterialPageRoute(
        builder: (_) => AddMeasurableHabitScreen(
          existingNames: _habits.map((h) => h.name).toList(),
        ),
      ),
    );
    if (draft == null) return;
    setState(() {
      _habits.add(Habit(
        id: '${DateTime.now().millisecondsSinceEpoch}-${_habits.length}',
        name: capitalizeFirst(draft.name),
        type: HabitType.measurable,
        target: draft.target,
        unit: draft.unit,
      ));
    });
    await HabitStorage.saveHabits(_habits);
  }

  Future<void> _logValueForSelectedDate(Habit habit) async {
    if (_isFutureSelected) return;
    final dateStr = _formatDate(_selectedDate);
    final current = habit.valueOn(dateStr);
    final controller = TextEditingController(
      text: current > 0 ? formatAmount(current) : '',
    );
    final unitLabel = habit.unit.isEmpty ? '' : ' ${habit.unit}';

    final result = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(habit.name),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            hintText: '0',
            suffixText: habit.unit.isEmpty ? null : habit.unit,
            helperText: 'Target: ${formatAmount(habit.target)}$unitLabel',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(
              context,
              double.tryParse(controller.text.trim()) ?? 0,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == null) return;
    setState(() => habit.setValue(dateStr, result < 0 ? 0 : result));
    await HabitStorage.saveHabits(_habits);
  }

  Future<void> _addYesNoHabits() async {
    final names = await Navigator.push<List<String>>(
      context,
      MaterialPageRoute(
        builder: (_) => AddHabitScreen(
          existingNames: _habits.map((h) => h.name).toList(),
        ),
      ),
    );
    if (names == null || names.isEmpty) return;

    setState(() {
      for (final name in names) {
        final trimmed = capitalizeFirst(name);
        if (trimmed.isEmpty) continue;
        // Guard against duplicates one more time here, in case the same
        // name somehow made it through twice from the picker screen.
        final alreadyExists = _habits
            .any((h) => h.name.toLowerCase() == trimmed.toLowerCase());
        if (alreadyExists) continue;
        _habits.add(Habit(
          id: '${DateTime.now().millisecondsSinceEpoch}-${_habits.length}',
          name: trimmed,
        ));
      }
    });
    await HabitStorage.saveHabits(_habits);
  }

  Future<void> _deleteHabit(Habit habit) async {
    setState(() {
      _habits.removeWhere((h) => h.id == habit.id);
    });
    await HabitStorage.saveHabits(_habits);
  }

  bool _isDuplicateName(String name, {required String excludingId}) {
    return _habits.any((h) =>
        h.id != excludingId && h.name.toLowerCase() == name.toLowerCase());
  }

  Future<void> _editHabit(Habit habit) async {
    final controller = TextEditingController(text: habit.name);
    String? errorText;

    final newName = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Habit'),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(errorText: errorText),
            onChanged: (_) {
              if (errorText != null) setDialogState(() => errorText = null);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final trimmed = controller.text.trim();
                if (trimmed.isEmpty) {
                  setDialogState(() => errorText = 'Name cannot be empty');
                  return;
                }
                if (_isDuplicateName(trimmed, excludingId: habit.id)) {
                  setDialogState(() => errorText = 'A habit with this name already exists');
                  return;
                }
                Navigator.pop(context, trimmed);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (newName != null && newName.trim().isNotEmpty) {
      setState(() => habit.name = capitalizeFirst(newName));
      await HabitStorage.saveHabits(_habits);
    }
  }

  String _selectedDateLabel() {
    final today = DateTime.now();
    if (_isSameDay(_selectedDate, today)) return 'Today';

    const monthNames = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${monthNames[_selectedDate.month - 1]} ${_selectedDate.day}, ${_selectedDate.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Habit Tracker'),
        actions: [
          if (_showAdPrivacy)
            IconButton(
              icon: const Icon(Icons.privacy_tip_outlined),
              tooltip: 'Ad privacy settings',
              onPressed: AdService.showPrivacyOptions,
            ),
          IconButton(
            icon: const Icon(Icons.star_rate_rounded),
            tooltip: 'Rate Habitly',
            onPressed: _rateApp,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                DateStrip(
                  // A new key on a new day rebuilds the strip around the new today.
                  key: ValueKey(_today),
                  selectedDate: _selectedDate,
                  onDateSelected: (date) =>
                      setState(() => _selectedDate = _dateOnly(date)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(
                    children: [
                      Text(
                        _selectedDateLabel(),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (_isFutureSelected) ...[
                        const SizedBox(width: 8),
                        const Text(
                          "(can't log future days yet)",
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: _habits.isEmpty
                      ? const Center(child: Text('No habits yet. Tap + to add one.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: _habits.length,
                          itemBuilder: (context, index) {
                            final habit = _habits[index];
                            final dateStr = _formatDate(_selectedDate);
                            final done = habit.completedDates.contains(dateStr);
                            return HabitCard(
                              habit: habit,
                              done: done,
                              value: habit.valueOn(dateStr),
                              enabled: !_isFutureSelected,
                              onToggle: habit.isMeasurable
                                  ? () => _logValueForSelectedDate(habit)
                                  : () => _toggleForSelectedDate(habit),
                              onDelete: () => _deleteHabit(habit),
                              onEdit: () => _editHabit(habit),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addHabit,
        child: const Icon(Icons.add),
      ),
      // Banner sits just above the Habits/Stats/Progress bar. It collapses
      // to nothing when no ad is loaded (web, offline, tests).
      bottomNavigationBar: const BannerAdBar(),
    );
  }
}