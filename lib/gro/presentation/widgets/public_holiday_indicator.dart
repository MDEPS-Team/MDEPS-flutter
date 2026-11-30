import 'package:flutter/material.dart';
import 'package:mdeps_flutter/core/theme/vx_colors.dart';
import 'package:mdeps_flutter/core/ui/widgets/vx_widgets.dart';
import 'package:mdeps_flutter/gro/domain/public_holiday.dart';

class PublicHolidayIndicator extends StatelessWidget {
  const PublicHolidayIndicator({super.key, required this.holiday});

  final PublicHoliday holiday;

  @override
  Widget build(BuildContext context) {
    final palette = context.vx;
    final localName = holiday.localName.trim();
    final label = localName.isEmpty ? holiday.name : localName;
    return Tooltip(
      message: holiday.name,
      child: Pill(label, bg: palette.blueSoft, fg: Vx.blue),
    );
  }
}
