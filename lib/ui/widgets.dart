import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_language.dart';
import '../core/bs_date.dart';
import '../core/nepali_text.dart';
import '../models/loan.dart';
import 'localized_text.dart';
import 'theme.dart';

export 'localized_text.dart';

class PageBody extends StatelessWidget {
  const PageBody({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 28),
    this.maxWidth = 760,
  });

  final Widget child;
  final EdgeInsets padding;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class Emblem extends StatelessWidget {
  const Emblem({super.key, this.size = 46});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.maroon,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDarkAppearance ? 0 : 0.14),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: LText(
        'स',
        style: TextStyle(
          color: AppColors.onAccent,
          fontSize: size * 0.56,
          height: 1,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// iOS-style flat toolbar glyph: a bare symbol, no ripple or filled circle.
class IosGlyphButton extends StatelessWidget {
  const IosGlyphButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 23,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(38, 38),
        pressedOpacity: 0.35,
        onPressed: onPressed,
        child: Icon(icon, size: size, color: AppColors.ink),
      ),
    );
  }
}

class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    this.title,
    this.subtitle,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.borderColor,
  });

  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: borderColor ?? AppColors.line, width: 0.5),
      ),
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null || trailing != null)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (title != null)
                          LText(
                            title!,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          LText(
                            subtitle!,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                  ?trailing,
                ],
              ),
            if (title != null || trailing != null) const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    required this.foreground,
    required this.background,
    this.icon,
    this.dense = false,
  });

  final String label;
  final Color foreground;
  final Color background;
  final IconData? icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 8 : 10,
        vertical: dense ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: dense ? 13 : 15, color: foreground),
            const SizedBox(width: 4),
          ],
          LText(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: dense ? 12 : 13,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key, this.dense = false});

  final LoanStatus status;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final (foreground, background, icon) = switch (status) {
      LoanStatus.active => (
        AppColors.green,
        AppColors.greenSoft,
        Icons.check_circle_outline_rounded,
      ),
      LoanStatus.overdue => (
        AppColors.red,
        AppColors.redSoft,
        Icons.error_outline_rounded,
      ),
      LoanStatus.settled => (
        AppColors.muted,
        AppColors.elevated,
        Icons.done_all_rounded,
      ),
    };
    return Pill(
      label: status.label,
      foreground: foreground,
      background: background,
      icon: icon,
      dense: dense,
    );
  }
}

class DirectionPill extends StatelessWidget {
  const DirectionPill(this.direction, {super.key, this.dense = false});

  final LoanDirection direction;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final given = direction == LoanDirection.given;
    return Pill(
      label: direction.shortLabel,
      foreground: given ? AppColors.maroon : AppColors.green,
      background: given ? AppColors.goldSoft : AppColors.greenSoft,
      icon: given
          ? Icons.north_east_rounded
          : Icons.south_west_rounded,
      dense: dense,
    );
  }
}

enum NoteTone { info, warning, legal, success }

class InfoNote extends StatelessWidget {
  const InfoNote({
    super.key,
    required this.text,
    this.title,
    this.tone = NoteTone.info,
    this.icon,
  });

  final String text;
  final String? title;
  final NoteTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (foreground, background, defaultIcon) = switch (tone) {
      NoteTone.info => (
        AppColors.maroon,
        AppColors.goldSoft,
        Icons.lightbulb_outline_rounded,
      ),
      NoteTone.warning => (
        AppColors.red,
        AppColors.redSoft,
        Icons.warning_amber_rounded,
      ),
      NoteTone.legal => (
        AppColors.legal,
        AppColors.legalSoft,
        Icons.gavel_rounded,
      ),
      NoteTone.success => (
        AppColors.green,
        AppColors.greenSoft,
        Icons.verified_outlined,
      ),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? defaultIcon, color: foreground, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  LText(
                    title!,
                    style: TextStyle(
                      color: foreground,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                LText(
                  text,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class LabelValueRow extends StatelessWidget {
  const LabelValueRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.valueStyle,
    this.showDivider = false,
    this.labelStyle,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final TextStyle? valueStyle;
  final bool showDivider;
  final TextStyle? labelStyle;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: LText(
              label,
              style:
                  labelStyle ??
                  TextStyle(
                    fontSize: 14.5,
                    color: AppColors.muted,
                    height: 1.45,
                  ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 6,
            child: LText(
              value,
              textAlign: TextAlign.right,
              style:
                  valueStyle ??
                  TextStyle(
                    fontSize: 15.5,
                    color: valueColor ?? AppColors.ink,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                  ),
            ),
          ),
        ],
      ),
    );
    if (!showDivider) return row;
    return Column(children: [row, const Divider()]);
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.menu_book_rounded,
    this.action,
  });

  final String title;
  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 86,
            height: 86,
            decoration: BoxDecoration(
              color: AppColors.goldSoft,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.gold, width: 1.2),
            ),
            child: Icon(icon, size: 40, color: AppColors.maroon),
          ),
          const SizedBox(height: 18),
          LText(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          LText(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.muted,
            ),
          ),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}

/// iOS-style back chevron used by pushed screens.
class IosBackButton extends StatelessWidget {
  const IosBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      icon: const Icon(CupertinoIcons.back, size: 24),
      color: AppColors.ink,
      onPressed: () => Navigator.of(context).maybePop(),
    );
  }
}

class StickyBottomBar extends StatelessWidget {
  const StickyBottomBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.paper,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        12 + MediaQuery.paddingOf(context).bottom,
      ),
      // Center's default heightFactor lets the bar expand to the full height
      // offered by Scaffold, leaving the page body with zero height. Keeping
      // the height shrink-wrapped makes the form/ledger visible again.
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: child,
        ),
      ),
    );
  }
}

/// Accepts Devanagari or ASCII digits and keeps only digits plus one dot.
class DecimalTextInputFormatter extends TextInputFormatter {
  DecimalTextInputFormatter({this.decimal = true});

  final bool decimal;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var text = toAsciiDigits(newValue.text);
    final pattern = decimal ? RegExp(r'[^0-9.]') : RegExp(r'[^0-9]');
    text = text.replaceAll(pattern, '');
    if (decimal) {
      final firstDot = text.indexOf('.');
      if (firstDot != -1) {
        text =
            text.substring(0, firstDot + 1) +
            text.substring(firstDot + 1).replaceAll('.', '');
      }
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class BsDateField extends StatelessWidget {
  const BsDateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.allowClear = false,
    this.helper,
    this.firstYear = 2060,
    this.lastYear = 2090,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final bool allowClear;
  final String? helper;
  final int firstYear;
  final int lastYear;

  @override
  Widget build(BuildContext context) {
    final bs = value == null ? null : BsDate.tryFromDateTime(value!);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () async {
        final picked = await showBsDatePicker(
          context,
          initial: value ?? DateTime.now(),
          firstYear: firstYear,
          lastYear: lastYear,
        );
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        isEmpty: value == null,
        decoration: InputDecoration(
          labelText: AppStrings.translate(label),
          helperText: helper == null ? null : AppStrings.translate(helper!),
          helperMaxLines: 2,
          suffixIcon: allowClear && value != null
              ? IconButton(
                  tooltip: AppStrings.translate('मिति हटाउने'),
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => onChanged(null),
                )
              : const Icon(Icons.calendar_month_rounded),
        ),
        child: LText(
          bs == null
              ? 'मिति छान्नुहोस्'
              : bs.format(withWeekday: true),
          style: TextStyle(
            fontSize: 16,
            color: value == null ? AppColors.muted : AppColors.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

Future<DateTime?> showBsDatePicker(
  BuildContext context, {
  DateTime? initial,
  int firstYear = 2060,
  int lastYear = 2090,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _BsPickerSheet(
      initial: initial ?? DateTime.now(),
      firstYear: firstYear,
      lastYear: lastYear,
    ),
  );
}

class _BsPickerSheet extends StatefulWidget {
  const _BsPickerSheet({
    required this.initial,
    required this.firstYear,
    required this.lastYear,
  });

  final DateTime initial;
  final int firstYear;
  final int lastYear;

  @override
  State<_BsPickerSheet> createState() => _BsPickerSheetState();
}

class _BsPickerSheetState extends State<_BsPickerSheet> {
  late int year;
  late int month;
  late BsDate selected;

  @override
  void initState() {
    super.initState();
    final initial =
        BsDate.tryFromDateTime(widget.initial) ?? BsDate.today();
    year = initial.year.clamp(widget.firstYear, widget.lastYear);
    month = initial.month;
    selected = initial;
  }

  void _changeMonth(int delta) {
    var newMonth = month + delta;
    var newYear = year;
    if (newMonth > 12) {
      newMonth = 1;
      newYear++;
    } else if (newMonth < 1) {
      newMonth = 12;
      newYear--;
    }
    if (newYear < widget.firstYear || newYear > widget.lastYear) return;
    setState(() {
      year = newYear;
      month = newMonth;
    });
  }

  @override
  Widget build(BuildContext context) {
    final days = BsDate.daysInMonth(year, month);
    final leading = BsDate(year, month, 1).weekday;
    final today = BsDate.today();
    final cells = <Widget>[
      for (var i = 0; i < leading; i++) const SizedBox.shrink(),
      for (var day = 1; day <= days; day++)
        _DayCell(
          day: day,
          selected: selected.year == year &&
              selected.month == month &&
              selected.day == day,
          today: today.year == year &&
              today.month == month &&
              today.day == day,
          onTap: () => setState(() => selected = BsDate(year, month, day)),
        ),
    ];

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 14,
        bottom: 14 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Emblem(size: 38),
                const SizedBox(width: 10),
                Expanded(
                  child: LText(
                    'मिति छान्नुहोस्',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: AppStrings.translate('बन्द गर्ने'),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton.filledTonal(
                  onPressed: () => _changeMonth(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                  tooltip: AppStrings.translate('अघिल्लो महिना'),
                ),
                Expanded(
                  child: Column(
                    children: [
                      LText(
                        '${BsDate(year, month, 1).monthName} '
                        '${localizeDigits(year)}',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontSize: 19),
                      ),
                      const SizedBox(height: 2),
                      LText(
                        '${AppStrings.tr('वि.सं.', 'BS')} '
                        '${localizeDigits(year)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: () => _changeMonth(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                  tooltip: AppStrings.translate('अर्को महिना'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    key: ValueKey('year-$year'),
                    initialValue: year,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: AppStrings.translate('वर्ष'),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    items: [
                      for (var y = widget.firstYear; y <= widget.lastYear; y++)
                        DropdownMenuItem(
                          value: y,
                          child: LText(localizeDigits(y)),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          year = value;
                          final maxDay = BsDate.daysInMonth(year, month);
                          if (selected.day > maxDay) {
                            selected = BsDate(year, month, maxDay);
                          }
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    key: ValueKey('month-$month'),
                    initialValue: month,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: AppStrings.translate('महिना'),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    items: [
                      for (var m = 1; m <= 12; m++)
                        DropdownMenuItem(
                          value: m,
                          child: LText(BsDate(year, m, 1).monthName),
                        ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        month = value;
                        final maxDay = BsDate.daysInMonth(year, month);
                        if (selected.day > maxDay) {
                          selected = BsDate(year, month, maxDay);
                        }
                      });
                    },
                  ),
                ),
              ],
            ),
            SizedBox(height: 14),
            Row(
              children: [
                for (final label in (isEnglish
                    ? const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
                    : const ['आइत', 'सोम', 'मंगल', 'बुध', 'बिही', 'शुक्र', 'शनि']))
                  Expanded(
                    child: Center(
                      child: LText(
                        label,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.12,
              children: cells,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      final now = BsDate.today();
                      setState(() {
                        selected = now;
                        year = now.year;
                        month = now.month;
                      });
                    },
                    icon: const Icon(Icons.today_rounded, size: 20),
                    label: const LText('आज'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () =>
                        Navigator.of(context).pop(selected.toDateTime()),
                    child: LText(
                      '${AppStrings.tr('ठीक छ', 'OK')} · '
                      '${selected.format()}',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.selected,
    required this.today,
    required this.onTap,
  });

  final int day;
  final bool selected;
  final bool today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          decoration: BoxDecoration(
            color: selected ? AppColors.maroon : Colors.transparent,
            shape: BoxShape.circle,
            border: today && !selected
                ? Border.all(color: AppColors.gold, width: 1.4)
                : null,
          ),
          alignment: Alignment.center,
          child: LText(
            localizeDigits(day),
            style: TextStyle(
              fontSize: 15,
              fontWeight: selected || today
                  ? FontWeight.w700
                  : FontWeight.w500,
              color: selected ? Colors.white : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}
