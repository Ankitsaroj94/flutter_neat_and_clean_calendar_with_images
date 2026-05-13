// ignore_for_file: deprecated_member_use_from_same_package, deprecated_member_use

library;

import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import './calendar_tile.dart';
import './date_utils.dart';
import './neat_and_clean_calendar_event.dart';
import './simple_gesture_detector.dart';
import 'date_picker_config.dart';
import 'provider_image.dart';

export './neat_and_clean_calendar_event.dart';

typedef DayBuilder = Function(BuildContext context, DateTime day);
typedef EventListBuilder = Function(
  BuildContext context,
  List<NeatCleanCalendarEvent> events,
);
typedef EventCellBuilder = Function(
  BuildContext context,
  NeatCleanCalendarEvent event,
  String start,
  String end,
);

enum DatePickerType { hidden, year, date }

class Range {
  Range(this.from, this.to);
  final DateTime from;
  final DateTime to;
}

/// [weekendDayColor]   — optional background tint for Sat/Sun tiles.
/// [todayButtonColor]  — circle fill for today when no day is user-selected.
/// [dayPadding]        — space around each day circle (default 4.0).
/// [eventIconBuilder]  — return any Flutter widget to fill the day circle for
///                       days that have events. Receives the date and its
///                       event list. Return null to fall back to dot indicators.
class Calendar extends StatefulWidget {
  const Calendar({
    super.key,
    this.onMonthChanged,
    this.onDateSelected,
    this.onRangeSelected,
    this.onExpandStateChanged,
    this.onEventSelected,
    this.onEventLongPressed,
    this.onListViewStateChanged,
    this.onEventsUpdated,
    this.onPrintLog,
    this.onTodayButtonPressed,
    this.isExpandable = false,
    this.eventsList,
    this.dayBuilder,
    this.eventListBuilder,
    this.eventCellBuilder,
    this.datePickerType = DatePickerType.hidden,
    this.hideTodayIcon = false,
    this.hideArrows = false,
    this.defaultDayColor = Colors.black87,
    this.defaultOutOfMonthDayColor,
    this.selectedColor = Colors.pink,
    this.selectedTodayColor,
    this.todayColor = Colors.blue,
    this.topRowIconColor = Colors.blue,
    this.datePickerLightTheme,
    this.datePickerDarkTheme,
    this.todayButtonText = 'Today',
    this.allDayEventText = 'All Day',
    this.multiDayEndText = 'End',
      this.eventColor,
      this.eventDoneColor,
      this.weekendDayColor,
      this.todayButtonColor,
      this.dayPadding = 4.0,
      this.eventIconBuilder,
      this.initialDate,
    this.isExpanded = false,
    this.weekDays = const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'],
    this.locale = 'us_US',
    this.startOnMonday = false,
    this.dayOfWeekStyle,
    this.bottomBarTextStyle,
    this.bottomBarArrowColor,
    this.bottomBarColor,
    this.expandableDateFormat = 'EEEE MMMM dd, yyyy',
    this.displayMonthTextStyle,
    this.datePickerConfig,
    this.eventTileHeight,
    this.forceEventListView = false,
    this.showEventListViewIcon = true,
    this.showEvents = true,
  });
  final ValueChanged<DateTime>? onDateSelected;
  final ValueChanged<DateTime>? onMonthChanged;
  final ValueChanged<bool>? onExpandStateChanged;
  final ValueChanged? onRangeSelected;
  final ValueChanged<NeatCleanCalendarEvent>? onEventSelected;
  final ValueChanged<NeatCleanCalendarEvent>? onEventLongPressed;
  final ValueChanged? onListViewStateChanged;
  final ValueChanged<Map<DateTime, List<NeatCleanCalendarEvent>>>?
      onEventsUpdated;
  final ValueChanged<String>? onPrintLog;
  final ValueChanged<DateTime>? onTodayButtonPressed;
  final bool isExpandable;
  final DayBuilder? dayBuilder;
  final EventListBuilder? eventListBuilder;
  final EventCellBuilder? eventCellBuilder;
  final DatePickerType? datePickerType;
  final bool hideArrows;
  final bool hideTodayIcon;
  final List<NeatCleanCalendarEvent>? eventsList;
  final Color? defaultDayColor;
  final Color? defaultOutOfMonthDayColor;
  final Color? selectedColor;
  final Color? selectedTodayColor;
  final Color? todayColor;
  final Color? topRowIconColor;
  final ThemeData? datePickerLightTheme;
  final ThemeData? datePickerDarkTheme;
  final String todayButtonText;
  final String allDayEventText;
  final String multiDayEndText;
  final Color? eventColor;
  final Color? eventDoneColor;
  final Color? weekendDayColor;
  final Color? todayButtonColor;
  final double dayPadding;
  final Widget? Function(DateTime, List<NeatCleanCalendarEvent>)?
      eventIconBuilder;
  final DateTime? initialDate;
  final bool isExpanded;
  final List<String> weekDays;
  final String? locale;
  final bool startOnMonday;
  final TextStyle? dayOfWeekStyle;
  final TextStyle? bottomBarTextStyle;
  final Color? bottomBarArrowColor;
  final Color? bottomBarColor;
  final String? expandableDateFormat;
  final TextStyle? displayMonthTextStyle;
  final DatePickerConfig? datePickerConfig;
  final double? eventTileHeight;
  final bool showEvents;
  final bool forceEventListView;
  final bool showEventListViewIcon;

  @override
  _CalendarState createState() => _CalendarState();
}

class _CalendarState extends State<Calendar> {
  final calendarUtils = Utils();
  late List<DateTime> selectedMonthsDays;
  late Iterable<DateTime> selectedWeekDays;
  late Map<DateTime, List<NeatCleanCalendarEvent>>? eventsMap;
  DateTime _selectedDate = DateTime.now();

  /// True only when the user explicitly tapped a day cell.
  /// Cleared on month/week navigation so the selection circle does not
  /// ghost-appear on the same day number in a different month.
  bool _hasExplicitSelection = false;

  String? currentMonth;
  late bool isExpanded;
  late bool forceEventListView;
  bool _didScroll = false;
  String displayMonth = '';
  DateTime get selectedDate => _selectedDate;
  List<NeatCleanCalendarEvent>? _selectedEvents;
  bool isDarkMode = false;
  late ScrollController _scrollController;
  late List<dynamic> itemList = [];

  @override
  void initState() {
    super.initState();

    isExpanded = widget.isExpanded;

    forceEventListView = widget.forceEventListView;

    _selectedDate = widget.initialDate ?? DateTime.now();
    if (widget.locale != null) {
      initializeDateFormatting(widget.locale).then((_) {
        if (mounted) {
          setState(() {
            var monthFormat =
                DateFormat('MMMM yyyy', widget.locale).format(_selectedDate);
            displayMonth =
                '${monthFormat[0].toUpperCase()}${monthFormat.substring(1)}';
          });
        }
      }).catchError((error) {
        widget.onPrintLog != null
            ? widget.onPrintLog!('Error initializing date formatting: $error')
            : print('Error initializing date formatting: $error');
      });
    } else {
      widget.onPrintLog != null
          ? widget.onPrintLog!('widget.locale is null')
          : print('widget.locale is null');
    }
    _updateEventsMap();
    _scrollController = ScrollController();
  }

  @override
  void didUpdateWidget(covariant Calendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateEventsMap();
  }

  void scrollToTop() {
    if (forceEventListView == false) return;
    _scrollController.animateTo(
      0.0,
      duration: Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
    _didScroll = true;
  }

  void scrollToIndex(int index) {
    if (forceEventListView == false) return;
    double position = index * 60.0;

    _scrollController.animateTo(
      position,
      duration: Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
    _didScroll = true;
  }

  int findClosestIndex(DateTime currentDate) {
    int closestIndex = -1;
    int minDifference = double.maxFinite.toInt();

    for (int i = 0; i < itemList.length; i++) {
      if (itemList[i] is DateTime) {
        DateTime eventDate = itemList[i] as DateTime;

        int difference = (eventDate.difference(currentDate).inDays).abs();

        if (difference < minDifference) {
          minDifference = difference;
          closestIndex = i;
        }

        if (eventDate.year == currentDate.year &&
            eventDate.month == currentDate.month &&
            eventDate.day == currentDate.day) {
          return i;
        }
      }
    }

    return closestIndex;
  }

  void _updateEventsMap() {
    eventsMap = {};
    if (widget.eventsList != null &&
        widget.eventsList!.isNotEmpty &&
        eventsMap != null &&
        eventsMap!.isEmpty) {
      for (var event in widget.eventsList!) {
        int range = event.endTime.difference(event.startTime).inDays;

        if (event.endTime.hour < event.startTime.hour ||
            (event.endTime.hour == event.startTime.hour &&
                event.endTime.minute < event.startTime.minute)) {
          range += 1;
        }
        if (range == 0) {
          List<NeatCleanCalendarEvent> dateList = eventsMap![DateTime(
                event.startTime.year,
                event.startTime.month,
                event.startTime.day,
              )] ??
              [];
          eventsMap![DateTime(
            event.startTime.year,
            event.startTime.month,
            event.startTime.day,
          )] = dateList..add(event);
        } else {
          for (var i = 0; i <= range; i++) {
            List<NeatCleanCalendarEvent> dateList = eventsMap![DateTime(
                  event.startTime.year,
                  event.startTime.month,
                  event.startTime.day + i,
                )] ??
                [];
            NeatCleanCalendarEvent newEvent = NeatCleanCalendarEvent(
              event.summary,
              description: event.description,
              location: event.location,
              color: event.color,
              isAllDay: event.isAllDay,
              isDone: event.isDone,
              icon: event.icon,
              isMultiDay: event.isAllDay ? false : true,
              multiDaySegement: MultiDaySegement.first,
              startTime: DateTime(
                event.startTime.year,
                event.startTime.month,
                event.startTime.day + i,
                event.startTime.hour,
                event.startTime.minute,
              ),
              endTime: DateTime(
                event.startTime.year,
                event.startTime.month,
                event.startTime.day + i,
                event.endTime.hour,
                event.endTime.minute,
              ),
              metadata: event.metadata,
              id: event.id,
              wide: event.wide,
            );

            if (i == 0) {
              newEvent.multiDaySegement = MultiDaySegement.first;
            } else if (i == range) {
              newEvent.multiDaySegement = MultiDaySegement.last;
            } else {
              newEvent.multiDaySegement = MultiDaySegement.middle;
            }
            eventsMap![DateTime(
              event.startTime.year,
              event.startTime.month,
              event.startTime.day + i,
            )] = dateList..add(newEvent);
          }
        }
      }
    }
    selectedMonthsDays = _daysInMonth(_selectedDate);
    selectedWeekDays = Utils.daysInRange(
      _firstDayOfWeek(_selectedDate),
      _lastDayOfWeek(_selectedDate),
    ).toList();

    _selectedEvents = eventsMap?[DateTime(
          _selectedDate.year,
          _selectedDate.month,
          _selectedDate.day,
        )] ??
        [];

    widget.onPrintLog != null
        ? widget.onPrintLog!('eventsMap has ${eventsMap?.length} entries')
        : print('eventsMap has ${eventsMap?.length} entries');

    if (widget.onEventsUpdated != null && eventsMap != null) {
      widget.onEventsUpdated!(eventsMap!);
    }
  }

  Widget get nameAndIconRow {
    StatelessWidget todayIcon;
    StatelessWidget leftArrow;
    StatelessWidget rightArrow;
    StatelessWidget jumpDateIcon;

    if (!widget.hideArrows) {
      leftArrow = PlatformIconButton(
        onPressed: isExpanded ? () => previousMonth(true) : previousWeek,
        icon: Icon(
          Icons.chevron_left,
          color: widget.topRowIconColor,
        ),
      );
      rightArrow = PlatformIconButton(
        onPressed: isExpanded ? () => nextMonth(true) : nextWeek,
        icon: Icon(
          Icons.chevron_right,
          color: widget.topRowIconColor,
        ),
      );
    } else {
      leftArrow = Container();
      rightArrow = Container();
    }

    if (!widget.hideTodayIcon) {
      todayIcon = Text(
        widget.todayButtonText,
        style: widget.displayMonthTextStyle,
      );
    } else {
      todayIcon = Container();
    }

    jumpDateIcon = Container();

    if (widget.datePickerType != null &&
        widget.datePickerType != DatePickerType.hidden) {
      jumpDateIcon = PlatformIconButton(
        onPressed: () {
          showDatePicker(
            builder: (BuildContext context, Widget? child) {
              ThemeData lightTheme = widget.datePickerLightTheme ??
                  ThemeData.light().copyWith(
                    colorScheme: ColorScheme.light(
                      primary: Colors.blue,
                    ),
                    textButtonTheme: TextButtonThemeData(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.red,
                      ),
                    ),
                  );

              ThemeData darkTheme = widget.datePickerDarkTheme ??
                  ThemeData.dark().copyWith(
                    colorScheme: ColorScheme.dark(
                      primary: Colors.blue,
                      onPrimary: Colors.white,
                      surface: Colors.grey,
                    ),
                    textButtonTheme: TextButtonThemeData(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.yellow,
                      ),
                    ),
                  );

              return Theme(
                data: isDarkMode ? darkTheme : lightTheme,
                child: child!,
              );
            },
            context: context,
            initialDate: DateTime.now(),
            firstDate: DateTime(1900),
            lastDate: DateTime(2100),
            initialDatePickerMode: widget.datePickerType == DatePickerType.date
                ? DatePickerMode.day
                : DatePickerMode.year,
          ).then((date) {
            if (date != null) {
              widget.onPrintLog != null
                  ? widget.onPrintLog!(
                      'Date chosen: ${_selectedDate.toIso8601String()}',
                    )
                  : print('Date chosen: ${_selectedDate.toIso8601String()}');
              onJumpToDateSelected(date);
              setState(() {
                _selectedDate = date;
                selectedMonthsDays = _daysInMonth(_selectedDate);
                selectedWeekDays = Utils.daysInRange(
                  _firstDayOfWeek(_selectedDate),
                  _lastDayOfWeek(_selectedDate),
                ).toList();
                var monthFormat = DateFormat('MMMM yyyy', widget.locale)
                    .format(_selectedDate);
                displayMonth =
                    '${monthFormat[0].toUpperCase()}${monthFormat.substring(1)}';
                _selectedEvents = eventsMap?[DateTime(
                      _selectedDate.year,
                      _selectedDate.month,
                      _selectedDate.day,
                    )] ??
                    [];
              });
            }
          });
        },
        icon: Icon(
          Icons.date_range_outlined,
          color: widget.topRowIconColor,
        ),
      );
    } else {
      jumpDateIcon = Container();
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            forceEventListView ? Container() : leftArrow ?? Container(),
            widget.showEventListViewIcon
                ? PlatformIconButton(
                    onPressed: () {
                      setState(() {
                        forceEventListView = !forceEventListView;
                        if (widget.onListViewStateChanged != null) {
                          _didScroll = false;
                          widget.onListViewStateChanged!(forceEventListView);
                        }
                      });
                    },
                    icon: Icon(
                      Icons.list,
                      color: widget.topRowIconColor,
                    ),
                  )
                : Container(),
            Expanded(child: Container()),
            forceEventListView ? Container() : jumpDateIcon ?? Container(),
            forceEventListView ? Container() : rightArrow ?? Container(),
          ],
        ),
        GestureDetector(
          child: Column(
            children: [
              todayIcon,
              Text(
                displayMonth,
                style: widget.displayMonthTextStyle ??
                    TextStyle(
                      fontSize: 20.0,
                    ),
              ),
            ],
          ),
          onTap: () {
            if (widget.onTodayButtonPressed != null) {
              widget.onTodayButtonPressed!(_selectedDate);
            }
            if (!forceEventListView ||
                (forceEventListView && _scrollController.hasClients)) {
              resetToToday();
            }
          },
        ),
      ],
    );
  }

  Widget get calendarGridView {
    return Container(
      child: SimpleGestureDetector(
        onSwipeUp: _onSwipeUp,
        onSwipeDown: _onSwipeDown,
        onSwipeLeft: _onSwipeLeft,
        onSwipeRight: _onSwipeRight,
        swipeConfig: SimpleSwipeConfig(
          verticalThreshold: 10.0,
          horizontalThreshold: 40.0,
          swipeDetectionMoment: SwipeDetectionMoment.onUpdate,
        ),
        child: Column(
          children: <Widget>[
            GridView.count(
              childAspectRatio: 1.5,
              primary: false,
              shrinkWrap: true,
              crossAxisCount: 7,
              mainAxisSpacing: 4.0,
              padding: EdgeInsets.zero,
              children: calendarBuilder(),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> calendarBuilder() {
    List<Widget> dayWidgets = [];
    List<DateTime> calendarDays =
        isExpanded ? selectedMonthsDays : selectedWeekDays as List<DateTime>;
    for (var day in widget.weekDays) {
      dayWidgets.add(
        NeatCleanCalendarTile(
          defaultDayColor: widget.defaultDayColor,
          defaultOutOfMonthDayColor: widget.defaultOutOfMonthDayColor,
          selectedColor: widget.selectedColor,
          selectedTodayColor: widget.selectedTodayColor,
          todayColor: widget.todayColor,
          eventColor: widget.eventColor,
          eventDoneColor: widget.eventDoneColor,
          events: eventsMap![day],
          isDayOfWeek: true,
          dayOfWeek: day,
          dayOfWeekStyle: widget.dayOfWeekStyle ??
              TextStyle(
                color: widget.selectedColor,
                fontWeight: FontWeight.w500,
                fontSize: 11,
              ),
        ),
      );
    }

    bool monthStarted = false;
    bool monthEnded = false;

    for (var day in calendarDays) {
      if (day.hour > 0) {
        day = DateFormat('yyyy-MM-dd HH:mm:ssZZZ')
            .parse(day.toString())
            .toLocal();
        day = day.subtract(Duration(hours: day.hour));
      }

      if (monthStarted && day.day == 01) {
        monthEnded = true;
      }

      if (Utils.isFirstDayOfMonth(day)) {
        monthStarted = true;
      }

      final List<NeatCleanCalendarEvent> dayEvents = eventsMap![day] ?? [];
      final Widget? dayIconWidget =
          widget.eventIconBuilder != null && dayEvents.isNotEmpty
              ? widget.eventIconBuilder!(day, dayEvents)
              : null;

      if (widget.dayBuilder != null) {
        dayWidgets.add(
          NeatCleanCalendarTile(
            defaultDayColor: widget.defaultDayColor,
            defaultOutOfMonthDayColor: widget.defaultOutOfMonthDayColor,
            selectedColor: widget.selectedColor,
            selectedTodayColor: widget.selectedTodayColor,
            todayColor: widget.todayColor,
            todayButtonColor: widget.todayButtonColor,
            eventColor: widget.eventColor,
            eventDoneColor: widget.eventDoneColor,
            weekendDayColor: widget.weekendDayColor,
            dayPadding: widget.dayPadding,
            iconWidget: dayIconWidget,
            events: dayEvents,
            child: widget.dayBuilder!(context, day),
            date: day,
            onDateSelected: () => handleSelectedDateAndUserCallback(day),
          ),
        );
      } else {
        dayWidgets.add(
          NeatCleanCalendarTile(
            defaultDayColor: widget.defaultDayColor,
            defaultOutOfMonthDayColor: widget.defaultOutOfMonthDayColor,
            selectedColor: widget.selectedColor,
            selectedTodayColor: widget.selectedTodayColor,
            todayColor: widget.todayColor,
            todayButtonColor: widget.todayButtonColor,
            eventColor: widget.eventColor,
            eventDoneColor: widget.eventDoneColor,
            weekendDayColor: widget.weekendDayColor,
            dayPadding: widget.dayPadding,
            iconWidget: dayIconWidget,
            events: dayEvents,
            onDateSelected: () => handleSelectedDateAndUserCallback(day),
            date: day,
            dateStyles: configureDateStyle(monthStarted, monthEnded),
            // Only highlight as selected when the user explicitly tapped a day.
            // Cleared on navigation so the circle does not ghost on another month.
            isSelected:
                _hasExplicitSelection && Utils.isSameDay(selectedDate, day),
            inMonth: day.month == selectedDate.month,
          ),
        );
      }
    }
    return dayWidgets;
  }

  TextStyle? configureDateStyle(monthStarted, monthEnded) {
    TextStyle? dateStyles;
    final TextStyle? body1Style = Theme.of(context).textTheme.bodyMedium;

    if (isExpanded) {
      final TextStyle body1StyleDisabled = body1Style!.copyWith(
        color: Color.fromARGB(
          100,
          body1Style.color!.red,
          body1Style.color!.green,
          body1Style.color!.blue,
        ),
      );

      dateStyles =
          monthStarted && !monthEnded ? body1Style : body1StyleDisabled;
    } else {
      dateStyles = body1Style;
    }
    return dateStyles;
  }

  Widget get expansionButtonRow {
    if (widget.isExpandable) {
      return GestureDetector(
        onTap: toggleExpanded,
        child: Container(
          color: widget.bottomBarColor ?? Color.fromRGBO(200, 200, 200, 0.2),
          height: 40,
          margin: EdgeInsets.only(top: 8.0),
          padding: EdgeInsets.all(0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              SizedBox(width: 40.0),
              Text(
                DateFormat(widget.expandableDateFormat, widget.locale)
                    .format(_selectedDate),
                style: widget.bottomBarTextStyle ?? TextStyle(fontSize: 13),
              ),
              PlatformIconButton(
                onPressed: toggleExpanded,
                padding: EdgeInsets.symmetric(vertical: 5.0, horizontal: 10.0),
                icon: isExpanded
                    ? Icon(
                        Icons.arrow_drop_up,
                        size: 25.0,
                        color: widget.bottomBarArrowColor ?? Colors.black,
                      )
                    : Icon(
                        Icons.arrow_drop_down,
                        size: 25.0,
                        color: widget.bottomBarArrowColor ?? Colors.black,
                      ),
              ),
            ],
          ),
        ),
      );
    } else {
      return Container();
    }
  }

  Column singleDayTimeWidget(String start, String end) {
    widget.onPrintLog != null
        ? widget.onPrintLog!('SingleDayEvent')
        : print('SingleDayEvent');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(start, style: Theme.of(context).textTheme.bodyLarge),
        Text(end, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }

  Column allOrMultiDayDayTimeWidget(NeatCleanCalendarEvent event) {
    widget.onPrintLog != null
        ? widget.onPrintLog!('=== Summary: ${event.summary}')
        : print('=== Summary: ${event.summary}');
    String start = DateFormat('HH:mm').format(event.startTime).toString();
    String end = DateFormat('HH:mm').format(event.endTime).toString();
    if (event.isAllDay) {
      widget.onPrintLog != null
          ? widget.onPrintLog!('AllDayEvent - ${event.summary}')
          : print('AllDayEvent - ${event.summary}');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            widget.allDayEventText,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      );
    }
    if (event.multiDaySegement == MultiDaySegement.first) {
      widget.onPrintLog != null
          ? widget.onPrintLog!('MultiDayEvent: start - ${event.summary}')
          : print('MultiDayEvent: start - ${event.summary}');
      end = '';
    } else if (event.multiDaySegement == MultiDaySegement.last) {
      widget.onPrintLog != null
          ? widget.onPrintLog!('MultiDayEvent: end - ${event.summary}')
          : print('MultiDayEvent: end - ${event.summary}');
      start = widget.multiDayEndText;
    } else {
      widget.onPrintLog != null
          ? widget.onPrintLog!('MultiDayEvent: middle - ${event.summary}')
          : print('MultiDayEvent: middle - ${event.summary}');
      start = widget.allDayEventText;
      end = '';
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(start, style: Theme.of(context).textTheme.bodyLarge),
        Text(end, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    isDarkMode = Theme.of(context).brightness == Brightness.dark;

    if (_selectedEvents?.isNotEmpty == true) {
      _selectedEvents!.sort((a, b) {
        if (a.isAllDay == b.isAllDay) {
          return 0;
        }
        if (a.isAllDay) {
          return -1;
        }
        return 1;
      });
    }
    return Container(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          nameAndIconRow,
          if (forceEventListView) ...[
            eventlistView,
            if (!_didScroll) ...[
              Builder(
                builder: (context) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    Future.delayed(Duration(milliseconds: 100), () {
                      if (_scrollController.hasClients) {
                        resetToToday();
                      }
                    });
                  });
                  return Container();
                },
              ),
            ],
          ] else ...[
            ExpansionCrossFade(
              collapsed: calendarGridView,
              expanded: calendarGridView,
              isExpanded: isExpanded,
            ),
            expansionButtonRow,
            if (widget.showEvents) eventlistView,
          ],
        ],
      ),
    );
  }

  Widget get eventlistView {
    List<NeatCleanCalendarEvent>? listEvents =
        forceEventListView ? widget.eventsList : _selectedEvents;

    if (widget.eventListBuilder == null) {
      if (forceEventListView == true) {
        itemList = [];

        eventsMap!.forEach((date, events) {
          itemList.add(date);
          itemList.addAll(events);
        });

        return Expanded(
          child: ListView.builder(
            controller: _scrollController,
            itemCount: itemList.length,
            itemBuilder: (BuildContext context, int index) {
              final item = itemList[index];

              if (item is DateTime) {
                return Container(
                  color: Color.fromRGBO(200, 200, 200, 0.2),
                  height: 40,
                  margin: EdgeInsets.only(top: 8.0),
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    DateFormat.yMMMMEEEEd(widget.locale).format(item),
                    style: TextStyle(fontSize: 13),
                  ),
                );
              } else if (item is NeatCleanCalendarEvent) {
                final NeatCleanCalendarEvent event = item;
                final String start =
                    DateFormat('HH:mm').format(event.startTime).toString();
                final String end =
                    DateFormat('HH:mm').format(event.endTime).toString();
                if (widget.eventCellBuilder == null) {
                  return eventCell(event, start, end);
                } else {
                  return widget.eventCellBuilder!(context, event, start, end);
                }
              }
              return Container();
            },
          ),
        );
      } else {
        return Expanded(
          child: listEvents != null && listEvents.isNotEmpty
              ? ListView.builder(
                  padding: EdgeInsets.all(0.0),
                  itemBuilder: (BuildContext context, int index) {
                    final NeatCleanCalendarEvent event = listEvents[index];
                    final String start =
                        DateFormat('HH:mm').format(event.startTime).toString();
                    final String end =
                        DateFormat('HH:mm').format(event.endTime).toString();
                    return widget.eventCellBuilder == null
                        ? eventCell(event, start, end)
                        : widget.eventCellBuilder!(context, event, start, end);
                  },
                  itemCount: listEvents.length,
                )
              : Container(),
        );
      }
    } else {
      return widget.eventListBuilder!(context, _selectedEvents!);
    }
  }

  Widget eventCell(NeatCleanCalendarEvent event, String start, String end) {
    return SizedBox(
      height:
          widget.eventTileHeight ?? MediaQuery.of(context).size.height * 0.08,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (widget.onEventSelected != null) {
            widget.onEventSelected!(event);
          }
        },
        onLongPress: () {
          if (widget.onEventLongPressed != null) {
            widget.onEventLongPressed!(event);
          }
        },
        child: Row(
          children: <Widget>[
            Expanded(
              flex: event.wide != null && event.wide! == true ? 25 : 5,
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: event.isDone
                        ? widget.eventDoneColor ??
                            Theme.of(context).primaryColor
                        : event.color,
                    borderRadius: BorderRadius.circular(10),
                    image: event.icon != '' && event.icon != null
                        ? DecorationImage(
                            fit: BoxFit.cover,
                            image: providerImage(event.icon!),
                          )
                        : null,
                  ),
                ),
              ),
            ),
            SizedBox(height: 5.0),
            Expanded(
              flex: 60,
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      event.summary,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    SizedBox(
                      height: 10.0,
                    ),
                    Text(
                      event.description,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 30,
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: event.isAllDay || event.isMultiDay
                    ? allOrMultiDayDayTimeWidget(event)
                    : singleDayTimeWidget(start, end),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void resetToToday() {
    if (widget.eventListBuilder != null) {
      int index = findClosestIndex(DateTime.now());
      if (index != -1) {
        scrollToIndex(index);
      } else {
        scrollToTop();
      }
      onJumpToDateSelected(DateTime.now());
    }
  }

  void nextMonth(bool launchCallback) {
    DateTime newDate = Utils.nextMonth(_selectedDate);
    if (launchCallback) {
      _launchDateSelectionCallback(newDate);
    }
    setState(() {
      _hasExplicitSelection = false;
      _selectedDate = newDate;
      var firstDateOfNewMonth = Utils.firstDayOfMonth(_selectedDate);
      var lastDateOfNewMonth = Utils.lastDayOfMonth(_selectedDate);
      updateSelectedRange(firstDateOfNewMonth, lastDateOfNewMonth);
      selectedMonthsDays = _daysInMonth(_selectedDate);
      var monthFormat =
          DateFormat('MMMM yyyy', widget.locale).format(_selectedDate);
      displayMonth =
          '${monthFormat[0].toUpperCase()}${monthFormat.substring(1)}';
      _selectedEvents = eventsMap?[DateTime(
            _selectedDate.year,
            _selectedDate.month,
            _selectedDate.day,
          )] ??
          [];
    });
  }

  void previousMonth(bool launchCallback) {
    DateTime newDate = Utils.previousMonth(_selectedDate);
    if (launchCallback) {
      _launchDateSelectionCallback(newDate);
    }
    setState(() {
      _hasExplicitSelection = false;
      _selectedDate = newDate;
      var firstDateOfNewMonth = Utils.firstDayOfMonth(_selectedDate);
      var lastDateOfNewMonth = Utils.lastDayOfMonth(_selectedDate);
      updateSelectedRange(firstDateOfNewMonth, lastDateOfNewMonth);
      selectedMonthsDays = _daysInMonth(_selectedDate);
      var monthFormat =
          DateFormat('MMMM yyyy', widget.locale).format(_selectedDate);
      displayMonth =
          '${monthFormat[0].toUpperCase()}${monthFormat.substring(1)}';
      _selectedEvents = eventsMap?[DateTime(
            _selectedDate.year,
            _selectedDate.month,
            _selectedDate.day,
          )] ??
          [];
    });
  }

  void nextWeek() {
    DateTime newDate = Utils.nextWeek(_selectedDate);
    _launchDateSelectionCallback(newDate);
    setState(() {
      _hasExplicitSelection = false;
      _selectedDate = newDate;
      var firstDayOfCurrentWeek = _firstDayOfWeek(_selectedDate);
      var lastDayOfCurrentWeek = _lastDayOfWeek(_selectedDate);
      updateSelectedRange(firstDayOfCurrentWeek, lastDayOfCurrentWeek);
      selectedWeekDays =
          Utils.daysInRange(firstDayOfCurrentWeek, lastDayOfCurrentWeek)
              .toList();
      var monthFormat =
          DateFormat('MMMM yyyy', widget.locale).format(_selectedDate);
      displayMonth =
          '${monthFormat[0].toUpperCase()}${monthFormat.substring(1)}';
      _selectedEvents = eventsMap?[DateTime(
            _selectedDate.year,
            _selectedDate.month,
            _selectedDate.day,
          )] ??
          [];
    });
  }

  void previousWeek() {
    DateTime newDate = Utils.previousWeek(_selectedDate);
    _launchDateSelectionCallback(newDate);
    setState(() {
      _hasExplicitSelection = false;
      _selectedDate = newDate;
      var firstDayOfCurrentWeek = _firstDayOfWeek(_selectedDate);
      var lastDayOfCurrentWeek = _lastDayOfWeek(_selectedDate);
      updateSelectedRange(firstDayOfCurrentWeek, lastDayOfCurrentWeek);
      selectedWeekDays =
          Utils.daysInRange(firstDayOfCurrentWeek, lastDayOfCurrentWeek)
              .toList();
      var monthFormat =
          DateFormat('MMMM yyyy', widget.locale).format(_selectedDate);
      displayMonth =
          '${monthFormat[0].toUpperCase()}${monthFormat.substring(1)}';
      _selectedEvents = eventsMap?[DateTime(
            _selectedDate.year,
            _selectedDate.month,
            _selectedDate.day,
          )] ??
          [];
    });
  }

  void updateSelectedRange(DateTime start, DateTime end) {
    Range rangeSelected = Range(start, end);
    if (widget.onRangeSelected != null) {
      widget.onRangeSelected!(rangeSelected);
    }
  }

  void onJumpToDateSelected(DateTime day) {
    _launchDateSelectionCallback(day);

    _selectedDate = day;
    var firstDayOfCurrentWeek = _firstDayOfWeek(_selectedDate);
    var lastDayOfCurrentWeek = _lastDayOfWeek(_selectedDate);

    setState(() {
      selectedWeekDays =
          Utils.daysInRange(firstDayOfCurrentWeek, lastDayOfCurrentWeek)
              .toList();
      selectedMonthsDays = _daysInMonth(_selectedDate);
      var monthFormat =
          DateFormat('MMMM yyyy', widget.locale).format(_selectedDate);
      displayMonth =
          '${monthFormat[0].toUpperCase()}${monthFormat.substring(1)}';
      _selectedEvents = eventsMap?[DateTime(
            _selectedDate.year,
            _selectedDate.month,
            _selectedDate.day,
          )] ??
          [];
    });
  }

  void _onSwipeUp() {
    if (isExpanded) toggleExpanded();
  }

  void _onSwipeDown() {
    if (!isExpanded) toggleExpanded();
  }

  void _onSwipeRight() {
    if (isExpanded) {
      previousMonth(true);
    } else {
      previousWeek();
    }
  }

  void _onSwipeLeft() {
    if (isExpanded) {
      nextMonth(true);
    } else {
      nextWeek();
    }
  }

  void toggleExpanded() {
    if (widget.isExpandable) {
      setState(() => isExpanded = !isExpanded);
      if (widget.onExpandStateChanged != null) {
        widget.onExpandStateChanged!(isExpanded);
      }
    }
  }

  void handleSelectedDateAndUserCallback(DateTime day) {
    widget.onPrintLog != null
        ? widget.onPrintLog!('daySelected: $day')
        : print('daySelected: $day');
    _launchDateSelectionCallback(day);

    var firstDayOfCurrentWeek = _firstDayOfWeek(day);
    var lastDayOfCurrentWeek = _lastDayOfWeek(day);
    if (_selectedDate.month > day.month) {
      if (_selectedDate.year < day.year) {
        nextMonth(false);
      } else {
        previousMonth(false);
      }
    }
    if (_selectedDate.month < day.month) {
      if (_selectedDate.year > day.year) {
        previousMonth(false);
      } else {
        nextMonth(false);
      }
    }
    setState(() {
      _hasExplicitSelection = true;
      _selectedDate = day;
      selectedWeekDays =
          Utils.daysInRange(firstDayOfCurrentWeek, lastDayOfCurrentWeek)
              .toList();
      selectedMonthsDays = _daysInMonth(day);
      _selectedEvents = eventsMap?[_selectedDate] ?? [];
    });
  }

  void _launchDateSelectionCallback(DateTime day) {
    if (widget.onDateSelected != null) {
      widget.onDateSelected!(day);
    }
    if (widget.onMonthChanged != null &&
        (day.month != _selectedDate.month || day.year != _selectedDate.year)) {
      widget.onMonthChanged!(day);
    }
  }

  _firstDayOfWeek(DateTime date) {
    var day = DateTime.utc(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      12,
    );
    if (widget.startOnMonday == true) {
      day = day.subtract(Duration(days: day.weekday - 1));
    } else {
      day = day.weekday == 7 ? day : day.subtract(Duration(days: day.weekday));
    }
    return day;
  }

  _lastDayOfWeek(DateTime date) {
    return _firstDayOfWeek(date).add(Duration(days: 7));
  }

  List<DateTime> _daysInMonth(DateTime month) {
    var first = Utils.firstDayOfMonth(month);
    var daysBefore = first.weekday;
    var firstToDisplay = first.subtract(
      Duration(days: daysBefore - (widget.startOnMonday ? 1 : 0)),
    );
    var last = Utils.lastDayOfMonth(month);

    var daysAfter = 7 - last.weekday;

    if (daysAfter == 0) {
      daysAfter = 7;
    }

    var lastToDisplay =
        last.add(Duration(days: daysAfter + (widget.startOnMonday ? 1 : 0)));
    return Utils.daysInRange(firstToDisplay, lastToDisplay).toList();
  }
}

class ExpansionCrossFade extends StatelessWidget {
  const ExpansionCrossFade({
    super.key,
    required this.collapsed,
    required this.expanded,
    required this.isExpanded,
  });
  final Widget collapsed;
  final Widget expanded;
  final bool isExpanded;

  @override
  Widget build(BuildContext context) {
    return AnimatedCrossFade(
      firstChild: collapsed,
      secondChild: expanded,
      firstCurve: const Interval(0.0, 1.0, curve: Curves.fastOutSlowIn),
      secondCurve: const Interval(0.0, 1.0, curve: Curves.fastOutSlowIn),
      sizeCurve: Curves.decelerate,
      crossFadeState:
          isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
      duration: const Duration(milliseconds: 300),
    );
  }
}
