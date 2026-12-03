// lib/screens/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:odontobit/widgets/dashboard_card_widget.dart';
import 'package:odontobit/widgets/calendar_dashboard_card.dart';

// --- Placeholder Widgets for Card Content ---
// You would replace these with your actual chart, list, and counter widgets.

class PlaceholderCounter extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const PlaceholderCounter({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 40, color: color),
          const SizedBox(height: 10),
          Text(
            value,
            style: Theme
                .of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: Theme
              .of(context)
              .textTheme
              .bodyMedium),
        ],
      ),
    );
  }
}

class PlaceholderChart extends StatelessWidget {
  const PlaceholderChart({super.key});

  @override
  Widget build(BuildContext context) {
    // In a real app, this would be a charts_flutter or fl_chart widget
    return Container(
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Center(
        child: Text('Chart Widget Goes Here',
            style: TextStyle(color: Colors.blue)),
      ),
    );
  }
}

class PlaceholderList extends StatelessWidget {
  const PlaceholderList({super.key});

  @override
  Widget build(BuildContext context) {
    // A simple list view for demonstration
    return ListView.builder(
      itemCount: 4,
      itemBuilder: (context, index) =>
          ListTile(
            leading: Icon(Icons.person_pin_circle_outlined),
            title: Text('Upcoming Appointment ${index + 1}'),
            subtitle: Text('1${index + 1}:00 PM'),
          ),
    );
  }
}

// --- The Main Dashboard Screen ---
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // The list of widgets to display on the dashboard.
    // This could be fetched from a server or defined by the user.
    final List<Widget> dashboardItems = [
      const CalendarDashboardCard(),
      DashboardCard(
        title: 'New Patients',
        child: const PlaceholderCounter(
          label: 'This Month',
          value: '12',
          icon: Icons.people_alt,
          color: Colors.green,
        ),
        action: IconButton(icon: Icon(Icons.more_vert), onPressed: () {}),
      ),
      DashboardCard(
        title: 'Pending Payments',
        child: const PlaceholderCounter(
          label: 'Total Value',
          value: '\$1,450',
          icon: Icons.monetization_on,
          color: Colors.orange,
        ),
        action: IconButton(icon: Icon(Icons.more_vert), onPressed: () {}),
      ),
      DashboardCard(
        title: 'Monthly Revenue',
        child: const PlaceholderChart(),
        action: IconButton(icon: Icon(Icons.more_vert), onPressed: () {}),
      ),
      DashboardCard(
        title: 'Upcoming Appointments',
        child: const PlaceholderList(),
        action: IconButton(icon: Icon(Icons.more_vert), onPressed: () {}),
      ),
    ];

    // Use a LayoutBuilder to make the grid responsive
    return LayoutBuilder(
      builder: (context, constraints) {
        // Determine the number of columns based on screen width
        int crossAxisCount;
        if (constraints.maxWidth > 1200) {
          crossAxisCount = 4; // Large desktop
        } else if (constraints.maxWidth > 800) {
          crossAxisCount = 3; // Medium desktop/tablet
        } else if (constraints.maxWidth > 500) {
          crossAxisCount = 2; // Small tablet/large phone
        } else {
          crossAxisCount = 1; // Mobile phone
        }

        return GridView.builder(
          padding: const EdgeInsets.all(16.0),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 16.0,
            mainAxisSpacing: 16.0,
            childAspectRatio: 1.2, // Adjust this ratio to make cards taller/shorter
          ),
          itemCount: dashboardItems.length,
          itemBuilder: (context, index) {
            return dashboardItems[index];
          },
        );
      },
    );
  }
}
