import 'package:flutter/material.dart';
import 'package:mdeps_flutter/core/l10n/l10n.dart';
import 'package:mdeps_flutter/gro/domain/public_holiday.dart';
import 'package:mdeps_flutter/gro/presentation/widgets/public_holiday_indicator.dart';

/// "Register risk" dialog. Pops with (title, description).
class AddRiskDialog extends StatefulWidget {
  const AddRiskDialog({super.key});

  @override
  State<AddRiskDialog> createState() => _AddRiskDialogState();
}

class _AddRiskDialogState extends State<AddRiskDialog> {
  final _title = TextEditingController();
  final _description = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.tr('gro_add_risk_title')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(context.tr('gro_add_risk_hint')),
            ),
            TextField(
              controller: _title,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: context.tr('gro_add_risk_field_title'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _description,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: context.tr('gro_add_risk_field_desc'),
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('gro_add_cancel'))),
        TextButton(
          onPressed: _title.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, (_title.text.trim(), _description.text.trim())),
          child: Text(context.tr('gro_add_confirm')),
        ),
      ],
    );
  }
}

/// "Schedule gate" dialog. Pops with the entered title and validated date.
class AddMilestoneDialog extends StatefulWidget {
  const AddMilestoneDialog({
    super.key,
    required this.holidayLookup,
  });

  final Future<PublicHoliday?> Function(DateTime date) holidayLookup;

  @override
  State<AddMilestoneDialog> createState() => _AddMilestoneDialogState();
}

class _AddMilestoneDialogState extends State<AddMilestoneDialog> {
  final _title = TextEditingController();
  DateTime _date = DateTime.now().add(const Duration(days: 7));
  PublicHoliday? _holiday;
  bool _checkingHoliday = false;

  @override
  void initState() {
    super.initState();
    _checkHoliday(_date);
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      confirmText: context.tr('gro_add_confirm'),
      cancelText: context.tr('gro_add_cancel'),
    );
    if (picked == null || !mounted) return;
    setState(() => _date = picked);
    await _checkHoliday(picked);
  }

  Future<void> _checkHoliday(DateTime date) async {
    if (mounted) {
      setState(() {
      _checkingHoliday = true;
      _holiday = null;
      });
    }
    final holiday = await widget.holidayLookup(date);
    if (mounted) {
      setState(() {
        _holiday = holiday;
        _checkingHoliday = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.tr('gro_add_milestone_title')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(context.tr('gro_add_milestone_hint')),
          ),
          TextField(
            controller: _title,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: context.tr('gro_add_milestone_field_title'),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_today),
            title: Text(MaterialLocalizations.of(context).formatMediumDate(_date)),
            onTap: _pickDate,
          ),
          if (_checkingHoliday) const LinearProgressIndicator(),
          if (_holiday != null) ...[
            const SizedBox(height: 6),
            PublicHolidayIndicator(holiday: _holiday!),
            const SizedBox(height: 4),
            Text(context.tr('gro_holiday_choose_another_date')),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('gro_add_cancel'))),
        TextButton(
          onPressed: _title.text.trim().isEmpty || _checkingHoliday || _holiday != null
              ? null
              : () => Navigator.pop(context, (_title.text.trim(), _date)),
          child: Text(context.tr('gro_add_confirm')),
        ),
      ],
    );
  }
}
