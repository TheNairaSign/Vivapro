import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:vivapro/features/contacts/data/important_date.dart';
import 'package:vivapro/features/contacts/presentation/widgets/favorites/important_dates_section.dart';
import 'package:vivapro/widgets/app_controls.dart';
import 'package:vivapro/widgets/custom_text_field.dart';

/// Adds or edits one [ImportantDate]; pops with it when saved.
class ImportantDateSheet extends StatefulWidget {
  final ImportantDate? initial;
  const ImportantDateSheet({super.key, this.initial});

  @override
  State<ImportantDateSheet> createState() => _ImportantDateSheetState();
}

class _ImportantDateSheetState extends State<ImportantDateSheet> {
  static const _other = 'Other';
  static const _presets = [ImportantDate.birthday, ImportantDate.anniversary];

  final _formKey = GlobalKey<FormState>();
  late String _kind;
  late final TextEditingController _name;
  late final TextEditingController _year;
  late int _month;
  late int _day;
  late int _early;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final initial = widget.initial ?? ImportantDate(month: now.month, day: now.day);
    final isPreset = _presets.contains(initial.label);
    _kind = isPreset ? initial.label : _other;
    _name = TextEditingController(text: isPreset ? '' : initial.label);
    _year = TextEditingController(text: initial.year?.toString() ?? '');
    _month = initial.month;
    _day = initial.day;
    _early = initial.remindDaysBefore;
  }

  @override
  void dispose() {
    _name.dispose();
    _year.dispose();
    super.dispose();
  }

  // In a leap year, so 29 February can be picked.
  int get _daysInMonth => DateTime(2000, _month + 1, 0).day;

  void _setMonth(int month) => setState(() {
        _month = month;
        if (_day > _daysInMonth) _day = _daysInMonth;
      });

  String? _validateYear(String? text) {
    if (text == null || text.isEmpty) return null;
    final year = int.tryParse(text);
    if (year == null || year < 1900 || year > DateTime.now().year) return 'Check the year';
    if (DateTime(year, _month, _day).month != _month) return 'No Feb 29 that year';
    return null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(ImportantDate(
      label: _kind == _other ? _name.text.trim() : _kind,
      month: _month,
      day: _day,
      year: int.tryParse(_year.text),
      remindDaysBefore: _early,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Text(
                widget.initial == null ? 'Add a date' : 'Edit date',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              _buildKindPicker(),
              if (_kind == _other)
                _Field(
                  label: 'What is it?',
                  child: TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: appInputDecoration(context, hintText: 'e.g. Graduation'),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Give the date a name' : null,
                  ),
                ),
              _buildDateRow(),
              _buildEarlyPicker(),
              AppPrimaryButton(label: 'Save date', onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKindPicker() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final kind in [..._presets, _other])
          AppChoiceChip(
            label: kind,
            selected: _kind == kind,
            onTap: () => setState(() => _kind = kind),
          ),
      ],
    );
  }

  /// Tighter than usual, so three fields fit on one line.
  InputDecoration _compact({String? hintText}) => appInputDecoration(context, hintText: hintText)
      .copyWith(contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16), errorMaxLines: 2);

  Widget _buildDateRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Expanded(flex: 4, child: _Field(label: 'Month', child: _buildMonth())),
        Expanded(flex: 3, child: _Field(label: 'Day', child: _buildDay())),
        Expanded(flex: 4, child: _Field(label: 'Year', child: _buildYear())),
      ],
    );
  }

  Widget _buildMonth() {
    return DropdownButtonFormField<int>(
      initialValue: _month,
      isExpanded: true,
      borderRadius: BorderRadius.circular(16),
      decoration: _compact(),
      items: [
        for (var m = 1; m <= 12; m++)
          DropdownMenuItem(value: m, child: Text(DateFormat.MMM().format(DateTime(2000, m)))),
      ],
      onChanged: (m) => _setMonth(m!),
    );
  }

  Widget _buildDay() {
    return DropdownButtonFormField<int>(
      // Rebuilt per month: the chosen day may have been moved to fit.
      key: ValueKey(_month),
      initialValue: _day,
      isExpanded: true,
      borderRadius: BorderRadius.circular(16),
      decoration: _compact(),
      items: [
        for (var d = 1; d <= _daysInMonth; d++) DropdownMenuItem(value: d, child: Text('$d')),
      ],
      onChanged: (d) => setState(() => _day = d!),
    );
  }

  Widget _buildYear() {
    return TextFormField(
      controller: _year,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(4),
      ],
      decoration: _compact(hintText: 'Optional'),
      validator: _validateYear,
    );
  }

  Widget _buildEarlyPicker() {
    // Keeps a value saved by another version selectable.
    final choices = {0, 1, 3, 7, _early}.toList()..sort();
    return _Field(
      label: 'Remind me',
      child: DropdownButtonFormField<int>(
        initialValue: _early,
        isExpanded: true,
        borderRadius: BorderRadius.circular(16),
        decoration: appInputDecoration(context),
        items: [
          for (final days in choices)
            DropdownMenuItem(
              value: days,
              child: Text(days == 0 ? earlyReminderLabel(0) : 'On the day and ${earlyReminderLabel(days)}'),
            ),
        ],
        onChanged: (d) => setState(() => _early = d!),
      ),
    );
  }
}

/// A form field under its label.
class _Field extends StatelessWidget {
  final String label;
  final Widget child;
  const _Field({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        child,
      ],
    );
  }
}
