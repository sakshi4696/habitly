import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/habit.dart' show capitalizeFirst;

/// What the measurable-habit screen hands back to the home screen.
class MeasurableHabitDraft {
  final String name;
  final String unit;
  final double target;
  const MeasurableHabitDraft(this.name, this.unit, this.target);
}

class _Suggestion {
  final String emoji;
  final String name;
  final String unit;
  final double target;
  const _Suggestion(this.emoji, this.name, this.unit, this.target);
}

const _suggestions = [
  _Suggestion('📖', 'Read', 'pages', 10),
  _Suggestion('💧', 'Drink Water', 'glasses', 8),
  _Suggestion('🏃', 'Run', 'km', 3),
  _Suggestion('🚶', 'Walk', 'steps', 8000),
  _Suggestion('🧘', 'Meditation', 'minutes', 15),
  _Suggestion('📚', 'Study', 'hours', 2),
  _Suggestion('💪', 'Push-ups', 'reps', 20),
  _Suggestion('📱', 'Screen Time', 'hours', 2),
];

class AddMeasurableHabitScreen extends StatefulWidget {
  final List<String> existingNames;

  const AddMeasurableHabitScreen({super.key, required this.existingNames});

  @override
  State<AddMeasurableHabitScreen> createState() =>
      _AddMeasurableHabitScreenState();
}

class _AddMeasurableHabitScreenState extends State<AddMeasurableHabitScreen> {
  final _nameController = TextEditingController();
  final _unitController = TextEditingController();
  final _targetController = TextEditingController();
  String? _nameError;
  String? _targetError;

  @override
  void dispose() {
    _nameController.dispose();
    _unitController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  void _applySuggestion(_Suggestion s) {
    setState(() {
      _nameController.text = s.name;
      _unitController.text = s.unit;
      _targetController.text =
          s.target == s.target.roundToDouble() ? '${s.target.toInt()}' : '${s.target}';
      _nameError = null;
      _targetError = null;
    });
  }

  void _save() {
    final name = capitalizeFirst(_nameController.text);
    final unit = _unitController.text.trim();
    final target = double.tryParse(_targetController.text.trim());

    String? nameError;
    String? targetError;
    if (name.isEmpty) {
      nameError = 'Please enter a habit name';
    } else if (widget.existingNames
        .any((n) => n.toLowerCase() == name.toLowerCase())) {
      nameError = 'That habit already exists';
    }
    if (target == null || target <= 0) {
      targetError = 'Enter a number above 0';
    }
    if (nameError != null || targetError != null) {
      setState(() {
        _nameError = nameError;
        _targetError = targetError;
      });
      return;
    }
    Navigator.pop(context, MeasurableHabitDraft(name, unit, target!));
  }

  InputDecoration _decoration(String hint, String? error) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        errorText: error,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFF0F0F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFF0F0F0)),
        ),
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 18),
        child: Text(
          text,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(title: const Text('Measurable Habit')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
        children: [
          Text(
            'Quick picks',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.black.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in _suggestions)
                GestureDetector(
                  onTap: () => _applySuggestion(s),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F2F2),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Text(
                      '${s.emoji}  ${s.name}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          _label('Habit name'),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.sentences,
            decoration: _decoration('e.g. Read', _nameError),
            onChanged: (_) {
              if (_nameError != null) setState(() => _nameError = null);
            },
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Daily target'),
                    TextField(
                      controller: _targetController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      decoration: _decoration('e.g. 10', _targetError),
                      onChanged: (_) {
                        if (_targetError != null) {
                          setState(() => _targetError = null);
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Unit'),
                    TextField(
                      controller: _unitController,
                      decoration: _decoration('e.g. pages', null),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            "A day counts toward your streak once you reach the target.",
            style: TextStyle(fontSize: 13, color: Colors.black.withOpacity(0.5)),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: SizedBox(
        width: 200,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
          ),
          onPressed: _save,
          child: const Text(
            'Save Habit',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}
