import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import './date_utils.dart';
import './neat_and_clean_calendar_event.dart';
import 'provider_image.dart';

/// [NeatCleanCalendarTile] renders one calendar day cell.
///
/// New parameters vs. upstream:
/// • [weekendDayColor]   — background tint for Sat/Sun when not selected/today
/// • [todayButtonColor]  — circle fill for today even when not user-selected
/// • [dayPadding]        — space around the inner circle (default 4.0)
/// • [iconWidget]        — Flutter widget that fills the day circle when the
///                         day has events (use for SVG or any custom icon)
class NeatCleanCalendarTile extends StatelessWidget {
  const NeatCleanCalendarTile({
    super.key,
    this.onDateSelected,
    this.date,
    this.child,
    this.dateStyles,
    this.dayOfWeek,
    this.dayOfWeekStyle,
    this.isDayOfWeek = false,
    this.isSelected = false,
    this.inMonth = true,
    this.events,
    this.defaultDayColor,
    this.defaultOutOfMonthDayColor,
    this.selectedColor,
    this.selectedTodayColor,
    this.todayColor,
    this.todayButtonColor,
    this.eventColor,
    this.eventDoneColor,
    this.weekendDayColor,
    this.dayPadding = 4.0,
    this.iconWidget,
  });

  final VoidCallback? onDateSelected;
  final DateTime? date;
  final String? dayOfWeek;
  final bool isDayOfWeek;
  final bool isSelected;
  final bool inMonth;
  final List<NeatCleanCalendarEvent>? events;
  final TextStyle? dayOfWeekStyle;
  final TextStyle? dateStyles;
  final Widget? child;
  final Color? defaultDayColor;
  final Color? defaultOutOfMonthDayColor;
  final Color? selectedColor;
  final Color? selectedTodayColor;
  final Color? todayColor;

  /// Circle background for today when the day is NOT user-selected.
  final Color? todayButtonColor;

  final Color? eventColor;
  final Color? eventDoneColor;
  final Color? weekendDayColor;

  /// Spacing around the inner circle. Larger = smaller circle, more breathing
  /// room between adjacent dates.
  final double dayPadding;

  /// When provided AND the day has events, this widget is clipped to a circle
  /// and fills the entire day tile — replacing the date number. Ideal for SVG
  /// or any Flutter-widget event icon.
  final Widget? iconWidget;

  Widget renderDateOrDayOfWeek(BuildContext context) {
    if (isDayOfWeek) {
      return GestureDetector(
        child: Container(
          alignment: Alignment.center,
          child: Text(dayOfWeek ?? '', style: dayOfWeekStyle),
        ),
      );
    }

    int eventCount = 0;
    final bool isCurrentDay =
        date != null && Utils.isSameDay(date!, DateTime.now());
    final bool hasEvents = events != null && events!.isNotEmpty;
    final bool hasIconWidget = hasEvents && iconWidget != null;
    final bool hasImageIcon =
        hasEvents && icon != null && icon!.isNotEmpty && !hasIconWidget;

    // ── Circle decoration ────────────────────────────────────────────────────
    BoxDecoration circleDeco;
    if (isSelected && date != null) {
      // User explicitly selected this day.
      circleDeco = BoxDecoration(
        shape: BoxShape.circle,
        color: selectedColor != null
            ? isCurrentDay
                ? selectedTodayColor ?? Colors.red
                : selectedColor
            : Theme.of(context).primaryColor,
        image: !hasIconWidget && hasImageIcon
            ? DecorationImage(fit: BoxFit.cover, image: providerImage(icon!))
            : null,
      );
    } else if (isCurrentDay && todayButtonColor != null) {
      // Today, not selected — still show a circle.
      circleDeco = BoxDecoration(
        shape: BoxShape.circle,
        color: todayButtonColor,
      );
    } else if (hasImageIcon) {
      // Day has an image-based event icon (PNG/JPG/network URL).
      circleDeco = BoxDecoration(
        shape: BoxShape.circle,
        image: DecorationImage(fit: BoxFit.cover, image: providerImage(icon!)),
      );
    } else {
      circleDeco = const BoxDecoration();
    }

    // ── Text colour ──────────────────────────────────────────────────────────
    final bool circleIsActive = (isSelected && date != null) ||
        (isCurrentDay && todayButtonColor != null);

    final Color textColor = circleIsActive
        ? Colors.white
        : isCurrentDay
            ? (todayColor ?? Colors.black)
            : inMonth
                ? (defaultDayColor ??
                    (hasImageIcon ? Colors.white : Colors.black))
                : (defaultOutOfMonthDayColor ?? Colors.grey);

    return GestureDetector(
      onTap: onDateSelected,
      child: Padding(
        padding: EdgeInsets.all(dayPadding),
        child: Container(
          decoration: circleDeco,
          alignment: Alignment.center,
          // ── Icon widget sits inside the circle — contained, not clipped ───
          child: hasIconWidget
              ? Padding(
                  padding: const EdgeInsets.all(4),
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: iconWidget!,
                  ),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      date != null ? DateFormat('d').format(date!) : '',
                      style: TextStyle(
                        fontSize: 14.0,
                        fontWeight: FontWeight.w400,
                        color: textColor,
                      ),
                      textScaler: TextScaler.noScaling,
                    ),
                    // ── Event dots (shown when there is no icon widget) ──────
                    if (hasEvents)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: events!.map((event) {
                          eventCount++;
                          if (eventCount > 3) return const SizedBox.shrink();
                          return Container(
                            margin: const EdgeInsets.only(
                              left: 2.0,
                              right: 2.0,
                              top: 1.0,
                            ),
                            width: 5.0,
                            height: 5.0,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: () {
                                if (isSelected) return Colors.white;
                                if (event.isDone) {
                                  return eventDoneColor ??
                                      Theme.of(context).primaryColor;
                                }
                                return eventColor ??
                                    event.color ??
                                    Theme.of(context).colorScheme.secondary;
                              }(),
                            ),
                          );
                        }).toList(),
                      )
                    else
                      const SizedBox.shrink(),
                  ],
                ),
        ),
      ),
    );
  }

  String? get icon => events!
      .firstWhere(
        (e) => Utils.isSameDay(date!, e.startTime),
        orElse: () => NeatCleanCalendarEvent(
          '',
          startTime: date!,
          endTime: date!,
        ),
      )
      .icon;

  @override
  Widget build(BuildContext context) {
    if (child != null) {
      return GestureDetector(onTap: onDateSelected, child: child);
    }

    final bool isCurrentDay =
        date != null && Utils.isSameDay(date!, DateTime.now());

    final bool isWeekendDay = !isDayOfWeek &&
        date != null &&
        weekendDayColor != null &&
        !isSelected &&
        !isCurrentDay &&
        inMonth &&
        (date!.weekday == DateTime.saturday ||
            date!.weekday == DateTime.sunday);

    return Container(
      margin: isWeekendDay
          ? const EdgeInsets.symmetric(horizontal: 2.0, vertical: 2.0)
          : null,
      decoration: isWeekendDay
          ? BoxDecoration(
              color: weekendDayColor,
              borderRadius: BorderRadius.circular(8),
            )
          : null,
      child: renderDateOrDayOfWeek(context),
    );
  }
}
