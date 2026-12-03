import 'package:flutter/material.dart';

class SideNavigationBar extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onItemSelected;

  const SideNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200, // Standard width for a side nav bar
      color: const Color(0xFFF8F9FA), // A light grey, similar to Bootstrap's default
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header or Logo
          // Padding(
          //   padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 25),
          //   child: Text(
          //     'Odontobit',
          //     style: Theme.of(context).textTheme.headlineSmall?.copyWith(
          //       fontWeight: FontWeight.bold,
          //     ),
          //   ),
          // ),
          // const Divider(height: 1),
          // Navigation Items
          _buildNavItem(context, icon: Icons.people, title: 'Users', index: 0),
          _buildNavItem(context, icon: Icons.person, title: 'Profile', index: 1),
          _buildNavItem(context, icon: Icons.settings, title: 'Settings', index: 2),
          _buildNavItem(context, icon: Icons.login, title: 'Login', index: 3),
          _buildNavItem(context, icon: Icons.dashboard, title: 'Dashboard', index: 4),
          _buildNavItem(context, icon: Icons.people, title: 'Patients', index: 5),
          _buildNavItem(context, icon: Icons.settings, title: 'Settings', index: 6),
          const Spacer(), // Pushes logout to the bottom
          const Divider(height: 1),
          _buildNavItem(context, icon: Icons.logout, title: 'Logout', index: 7),
        ],
      ),
    );
  }

  Widget _buildNavItem(BuildContext context, {required IconData icon, required String title, required int index}) {
    final bool isSelected = selectedIndex == index;
    final Color color = isSelected ? Theme.of(context).primaryColor : Colors.grey[700]!;

    return InkWell(
      onTap: () => onItemSelected(index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        decoration: BoxDecoration(
          color: isSelected ? Theme.of(context).primaryColor.withOpacity(0.1) : Colors.transparent,
          border: Border(
            left: BorderSide(
              width: 5,
              color: isSelected ? Theme.of(context).primaryColor : Colors.transparent,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 15),
            Text(
              title,
              style: TextStyle(
                color: color,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}