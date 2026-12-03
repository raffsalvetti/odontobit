import 'package:flutter/material.dart';
import 'package:odontobit/models/notification_item.dart';
import 'package:odontobit/pages/user_page.dart';
import 'package:odontobit/pages/profile_page.dart';
import 'package:odontobit/pages/settings_page.dart';
import 'package:odontobit/screens/dashboard_screen.dart';
import 'package:odontobit/screens/login_screen.dart';
import 'package:odontobit/screens/patient_list_screen.dart';
import 'package:odontobit/screens/settings_screen.dart';
import 'package:odontobit/widgets/side_navigation_bar.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // --- Mock Notification Data ---
  final List<NotificationItem> _notifications = [
    NotificationItem(
        title: 'New Patient Added',
        subtitle: 'Jane Doe has been added to the patient list.',
        time: DateTime.now().subtract(const Duration(minutes: 5))),
    NotificationItem(
        title: 'Appointment Reminder',
        subtitle: 'Your appointment with John Smith is tomorrow at 10:00 AM.',
        time: DateTime.now().subtract(const Duration(hours: 2)),
        isRead: true),
    NotificationItem(
        title: 'Payment Received',
        subtitle: 'Payment of \$150 from Raffaello Nelson has been confirmed.',
        time: DateTime.now().subtract(const Duration(days: 1))),
  ];


  // A list of the widgets to be displayed for each nav item.
  static const List<Widget> _pages = <Widget>[
    UserListScreen(),
    ProfilePage(),
    SettingsPage(),
    LoginScreen(),
    DashboardScreen(),
    PatientListScreen(),
    SettingsScreen(),
  ];

  // A threshold to decide when to show the side navigation.
  // Common breakpoint for small tablets/large phones.
  static const double _desktopBreakpoint = 768.0;

  void _onItemTapped(int index) {
    if (index == 7) { // Corresponds to the 'Logout' button
      // Implement your logout logic here
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Logout functionality goes here!')),
      );
      return;
    }
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _notifications.where((n) => !n.isRead).length;

    return Scaffold(
      // The AppBar can be used for mobile view or to show a hamburger icon
      appBar:
      AppBar(
        title: const Text("OdontoBit"),
        // Conditionally show hamburger icon on smaller screens
        leading: Builder(
          builder: (context) {
            // Check if we are not showing the permanent side nav bar
            if (MediaQuery.of(context).size.width < _desktopBreakpoint) {
              return IconButton(
                icon: const Icon(Icons.menu),
                onPressed: () {
                  Scaffold.of(context).openDrawer(); // Open the drawer
                },
              );
            } else {
              // On desktop, the side nav is permanent, so no leading icon is needed.
              return const SizedBox.shrink();
            }
          },
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_none, size: 28),
                tooltip: 'Notifications',
                onPressed: () {
                  _scaffoldKey.currentState?.openEndDrawer(); // Open the right-side drawer
                },
              ),
              if (unreadCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$unreadCount',
                      style: const TextStyle(color: Colors.white, fontSize: 10),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 16), // Add some spacing
        ],
      ),

      // Use a Drawer for the navigation menu on mobile
      drawer: MediaQuery.of(context).size.width < _desktopBreakpoint
          ? Drawer(
        child: SideNavigationBar(
          selectedIndex: _selectedIndex,
          onItemSelected: (index) {
            _onItemTapped(index);
            Navigator.pop(context); // Close the drawer after selection
          },
        ),
      )
          : null,
      endDrawer: Drawer(
        width: 350, // Set a suitable width for the notification list
        child: Column(
          children: [
            // Drawer Header
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 60, 16, 20),
              child: Text(
                'Notifications',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(),
            // Notification List
            Expanded(
              child: ListView.separated(
                itemCount: _notifications.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final notification = _notifications[index];
                  return ListTile(
                    leading: Icon(
                      Icons.circle,
                      color: notification.isRead ? Colors.transparent : Theme.of(context).primaryColor,
                      size: 12,
                    ),
                    title: Text(notification.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(notification.subtitle),
                    onTap: () {
                      // TODO: Mark as read and navigate to the relevant content
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Desktop View
          if (constraints.maxWidth >= _desktopBreakpoint) {
            return Row(
              children: [
                // The permanent side navigation bar
                SideNavigationBar(
                  selectedIndex: _selectedIndex,
                  onItemSelected: _onItemTapped,
                ),
                // The main content area, which expands to fill the remaining space
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    color: Colors.white,
                    child: _pages[_selectedIndex],
                  ),
                ),
              ],
            );
          }
          // Mobile View
          else {
            // Just show the selected page. Navigation is handled by the AppBar's hamburger menu + Drawer.
            return Container(
              padding: const EdgeInsets.all(16),
              child: _pages[_selectedIndex],
            );
          }
        },
      ),
    );
  }
}