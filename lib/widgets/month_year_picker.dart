import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../core/theme.dart';

/// Dialog that lets the user choose a month and year.
Future<DateTime?> showMonthYearPicker(BuildContext context, DateTime initial) {
  return showDialog<DateTime>(
    context: context,
    builder: (_) => _MonthYearDialog(initial: initial),
  );
}

class _MonthYearDialog extends StatefulWidget {
  final DateTime initial;
  const _MonthYearDialog({required this.initial});

  @override
  State<_MonthYearDialog> createState() => _MonthYearDialogState();
}

class _MonthYearDialogState extends State<_MonthYearDialog> {
  late int _year = widget.initial.year;
  late int _month = widget.initial.month;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return AlertDialog(
      title: Row(
        children: [
          IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => setState(() => _year--)),
          Expanded(child: Text('$_year', textAlign: TextAlign.center)),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: _year >= now.year ? null : () => setState(() => _year++),
          ),
        ],
      ),
      content: SizedBox(
        width: 300,
        child: GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          childAspectRatio: 2,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: List.generate(12, (i) {
            final m = i + 1;
            final future = _year == now.year && m > now.month;
            final selected = m == _month;
            return Material(
              color: selected ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(kRadius),
              child: InkWell(
                borderRadius: BorderRadius.circular(kRadius),
                onTap: future ? null : () => setState(() => _month = m),
                child: Center(
                  child: Text(
                    DateFormat('MMM').format(DateTime(2000, m)),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : (future ? AppColors.border : AppColors.text),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(
          onPressed: () {
            final picked = DateTime(_year, _month);
            final current = DateTime(now.year, now.month);
            Navigator.pop(context, picked.isAfter(current) ? current : picked);
          },
          child: const Text('OK'),
        ),
      ],
    );
  }
}
