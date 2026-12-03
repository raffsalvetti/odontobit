import 'dart:collection';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:odontobit/widgets/dashboard_card_widget.dart'; // Assuming you have this
import 'package:odontobit/models/office_event.dart';

// Helper to get a date-only version of a DateTime
DateTime _getDateOnly(DateTime date) {
  return DateTime(date.year, date.month, date.day);
}

class CalendarDashboardCard extends StatefulWidget {
  const CalendarDashboardCard({super.key});

  @override
  State<CalendarDashboardCard> createState() => _CalendarDashboardCardState();
}

class _CalendarDashboardCardState extends State<CalendarDashboardCard> {
  late final LinkedHashMap<DateTime, List<OfficeEvent>> _events;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();

    // --- Mock Data ---
    // In a real app, you would fetch this from your database or API.
    final today = _getDateOnly(DateTime.now());
    _events = LinkedHashMap<DateTime, List<OfficeEvent>>(
      equals: isSameDay,
      hashCode: (key) => key.day * 1000000 + key.month * 10000 + key.year,
    )
      ..addAll({
        // Single user on a day
        today.add(const Duration(days: 2)): [
          const OfficeEvent(
              userName: 'Ana',
              profileImageUrl: 'https://i.pravatar.cc/150?img=1'),
        ],
        // Multiple users on the same day
        today.add(const Duration(days: 5)): [
          const OfficeEvent(
              userName: 'Carlos',
              profileImageUrl: 'https://i.pravatar.cc/150?img=3'),
          const OfficeEvent(
              userName: 'Beatriz',
              profileImageUrl: 'https://i.pravatar.cc/150?img=5'),
          const OfficeEvent(
              userName: 'Daniel',
              profileImageUrl: 'https://i.pravatar.cc/150?img=7'),
        ],
        // More users than can be displayed (shows a +N indicator)
        today.add(const Duration(days: 10)): [
          const OfficeEvent(userName: 'Eva',
              profileImageUrl: 'https://i.pravatar.cc/150?img=8'),
          const OfficeEvent(userName: 'Felipe',
              profileImageUrl: 'https://i.pravatar.cc/150?img=9'),
          const OfficeEvent(userName: 'Gabriela',
              profileImageUrl: 'https://i.pravatar.cc/150?img=10'),
          const OfficeEvent(userName: 'Hugo',
              profileImageUrl: 'https://i.pravatar.cc/150?img=11'),
          const OfficeEvent(userName: 'Isabela',
              profileImageUrl: 'https://i.pravatar.cc/150?img=12'),
        ],
      });

    _selectedDay = _focusedDay;
  }

  List<OfficeEvent> _getEventsForDay(DateTime day) {
    return _events[_getDateOnly(day)] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    // Wrap the calendar in your standard DashboardCard
    return DashboardCard(
      title: 'Office Schedule',
      action: IconButton(
        icon: const Icon(Icons.add_circle_outline),
        tooltip: 'Add Booking',
        onPressed: () {
          // TODO: Implement 'add new event' logic
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Add booking functionality goes here.')),
          );
        },
      ),
      child: TableCalendar<OfficeEvent>(
        firstDay: DateTime.utc(2020, 1, 1),
        lastDay: DateTime.utc(2030, 12, 31),
        focusedDay: _focusedDay,
        calendarFormat: CalendarFormat.month,
        eventLoader: _getEventsForDay,
        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
        onDaySelected: (selectedDay, focusedDay) {
          if (!isSameDay(_selectedDay, selectedDay)) {
            setState(() {
              _selectedDay = selectedDay;
              _focusedDay = focusedDay;
            });
          }
        },
        onPageChanged: (focusedDay) {
          _focusedDay = focusedDay;
        },
        // --- This is where the custom UI magic happens ---
        calendarBuilders: CalendarBuilders(
          markerBuilder: (context, day, events) {
            if (events.isEmpty) return null;

            return Positioned(
              bottom: 4,
              child: _buildEventsMarker(day, events),
            );
          },
        ),
        // --- Styling the Calendar ---
        calendarStyle: CalendarStyle(
          todayDecoration: BoxDecoration(
            color: Theme
                .of(context)
                .primaryColor
                .withOpacity(0.3),
            shape: BoxShape.circle,
          ),
          selectedDecoration: BoxDecoration(
            color: Theme
                .of(context)
                .primaryColor,
            shape: BoxShape.circle,
          ),
          outsideDaysVisible: false,
        ),
        headerStyle: const HeaderStyle(
          titleCentered: true,
          formatButtonVisible: false, // Hides the "2 weeks" / "month" button
        ),
      ),
    );
  }

  /// Builds the stack of profile pictures for a given day.
  Widget _buildEventsMarker(DateTime day, List<OfficeEvent> events) {
    const double avatarSize = 20.0;
    const double overlap = 10.0;
    final maxVisibleAvatars = 3; // Show max 3 avatars before showing "+N"

    List<Widget> avatarWidgets = [];

    for (int i = 0; i < events.length && i < maxVisibleAvatars; i++) {
      avatarWidgets.add(
        Positioned(
          left: i * (avatarSize - overlap),
          child: CircleAvatar(
            radius: avatarSize / 2,
            backgroundImage: NetworkImage(events[i].profileImageUrl),
            // Add a border for better visibility on the calendar
            backgroundColor: Colors.white,
          ),
        ),
      );
    }

    // Add a "+N" indicator if there are more events than visible avatars
    if (events.length > maxVisibleAvatars) {
      avatarWidgets.add(
        Positioned(
          left: maxVisibleAvatars * (avatarSize - overlap),
          child: Container(
            width: avatarSize,
            height: avatarSize,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '+${events.length - maxVisibleAvatars}',
                style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 9,
                    fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: (events.length.clamp(0, maxVisibleAvatars + 1)) *
          (avatarSize - overlap) + overlap,
      height: avatarSize,
      child: Stack(
        children: avatarWidgets,
      ),
    );
  }
}
