// import 'dart:math';
// import 'package:flutter/material.dart';
// import 'package:odontobit/models/user.dart';
// import 'package:odontobit/screens/user_profile_screen.dart';
//
// class UserListScreen extends StatefulWidget {const UserListScreen({super.key});
//
// @override
// State<UserListScreen> createState() => _UserListScreenState();
// }
//
// class _UserListScreenState extends State<UserListScreen> {
//   late List<User> _allUsers;
//   late List<User> _filteredUsers;
//   final TextEditingController _searchController = TextEditingController();
//
//   // --- STATE FOR MANUAL PAGINATION ---
//   int _rowsPerPage = 10;
//   int _currentPage = 0;
//   final List<int> _availableRowsPerPage = [5, 10, 20, 50];
//
//   static const double _desktopBreakpoint = 768.0;
//
//   // ... (initState, dispose, _filterUsers, _showUserProfile, and other helper methods remain unchanged)
//   @override
//   void initState() {
//     super.initState();
//     // --- Mock Data ---
//     _allUsers = [
//       User(id: 1, name: 'Raffaello Nelson', phoneNumber: '(11) 98765-4321', email: 'raffaello@email.com'),
//       User(id: 2, name: 'Jane Doe', phoneNumber: '(22) 12345-6789', email: 'jane.d@email.com', status: 'Inactive'),
//       User(id: 3, name: 'John Smith', phoneNumber: '(33) 55555-8888', email: 'john.smith@email.com'),
//       User(id: 4, name: 'Maria Garcia', phoneNumber: '(44) 99999-1111', email: 'maria.g@email.com'),
//       User(id: 5, name: 'Carlos Oliveira', phoneNumber: '(55) 88888-2222', email: 'carlos.o@email.com'),
//       User(id: 6, name: 'Beatriz Souza', phoneNumber: '(66) 11111-3333', email: 'bia@email.com'),
//       User(id: 7, name: 'Lucas Ferreira', phoneNumber: '(77) 22222-4444', email: 'lucas@email.com'),
//       User(id: 8, name: 'Julia Martins', phoneNumber: '(88) 33333-5555', email: 'julia@email.com'),
//       User(id: 9, name: 'Pedro Alves', phoneNumber: '(99) 44444-6666', email: 'pedro@email.com'),
//       User(id: 10, name: 'Fernanda Lima', phoneNumber: '(10) 55555-7777', email: 'fe.lima@email.com'),
//       User(id: 11, name: 'Ricardo Pereira', phoneNumber: '(12) 66666-8888', email: 'ricardo@email.com'),
//     ];
//     _filteredUsers = _allUsers;
//     _searchController.addListener(_filterUsers);
//   }
//
//   @override
//   void dispose() {
//     _searchController.dispose();
//     super.dispose();
//   }
//
//   void _filterUsers() {
//     final query = _searchController.text.toLowerCase();
//     setState(() {
//       _currentPage = 0; // Reset to first page on a new search
//       _filteredUsers = _allUsers.where((user) {
//         return user.name.toLowerCase().contains(query) ||
//             user.email.toLowerCase().contains(query) ||
//             user.phoneNumber.toLowerCase().contains(query);
//       }).toList();
//     });
//   }
//
//   // _showUserProfile, _addUser, _editUser, and _deleteUser remain unchanged...
//   Future<void> _showUserProfile({User? user}) async {
//     final screenWidth = MediaQuery.of(context).size.width;
//     final isDesktop = screenWidth >= _desktopBreakpoint;
//
//     final User? result = isDesktop
//         ? await showDialog<User>(
//       context: context,
//       builder: (context) => Dialog(
//         child: SizedBox(width: 800, height: 650, child: UserProfileScreen(user: user)),
//       ),
//     )
//         : await Navigator.of(context).push<User>(
//       MaterialPageRoute(builder: (context) => UserProfileScreen(user: user)),
//     );
//
//     if (result != null) {
//       setState(() {
//         if (user == null) {
//           _allUsers.add(result);
//         } else {
//           final index = _allUsers.indexWhere((p) => p.id == result.id);
//           if (index != -1) {
//             _allUsers[index] = result;
//           }
//         }
//         _filterUsers(); // Refresh the list
//       });
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('${result.name} ${user == null ? "added" : "updated"} successfully!')),
//       );
//     }
//   }
//
//   void _addUser() => _showUserProfile();
//   void _editUser(User user) => _showUserProfile(user: user);
//
//   void _deleteUser(User user) {
//     showDialog(
//       context: context,
//       builder: (BuildContext context) {
//         return AlertDialog(
//           title: const Text('Confirm Deletion'),
//           content: Text('Are you sure you want to delete ${user.name}?'),
//           actions: <Widget>[
//             TextButton(child: const Text('Cancel'), onPressed: () => Navigator.of(context).pop()),
//             TextButton(
//               style: TextButton.styleFrom(foregroundColor: Colors.red),
//               child: const Text('Delete'),
//               onPressed: () {
//                 setState(() {
//                   _allUsers.removeWhere((p) => p.id == user.id);
//                   _filterUsers();
//                 });
//                 Navigator.of(context).pop();
//                 ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${user.name} deleted')));
//               },
//             ),
//           ],
//         );
//       },
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     // --- MANUAL PAGINATION LOGIC ---
//     final int totalRows = _filteredUsers.length;
//     final int firstRow = _currentPage * _rowsPerPage;
//     // Ensure lastRow doesn't exceed totalRows
//     final int lastRow = min(firstRow + _rowsPerPage, totalRows);
//     final List<User> usersOnPage = _filteredUsers.isEmpty ? [] : _filteredUsers.sublist(firstRow, lastRow);
//     final int totalPages = totalRows > 0 ? (totalRows / _rowsPerPage).ceil() : 1;
//
//     // --- DEFINE SHARED COLUMN WIDTHS FOR THE TABLE WIDGET ---
//     // FlexColumnWidth allows columns to take a proportion of the available space.
//     final Map<int, TableColumnWidth> columnWidths = {
//       0: const FlexColumnWidth(2.5), // Name
//       1: const FlexColumnWidth(2.0), // Phone Number
//       2: const FlexColumnWidth(2.5), // Email
//       3: const FlexColumnWidth(1.5), // Status
//       4: const FlexColumnWidth(1.5), // Actions
//     };
//
//     return Padding(
//       padding: const EdgeInsets.all(24.0),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           _buildHeader(),
//           const SizedBox(height: 24),
//           Expanded(
//             child: Container(
//               decoration: BoxDecoration(
//                 border: Border.all(color: Colors.grey.shade300),
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               child: Column(
//                 children: [
//                   // --- FIXED TABLE HEADER using the Table widget ---
//                   Table(
//                     columnWidths: columnWidths, // Apply shared widths
//                     children: [
//                       _buildHeaderRow(), // A new method to build just the header
//                     ],
//                   ),
//                   const Divider(height: 1, thickness: 1),
//
//                   // --- SCROLLABLE TABLE BODY using the Table widget ---
//                   Expanded(
//                     child: SingleChildScrollView(
//                       child: Table(
//                         columnWidths: columnWidths, // Apply the exact same widths
//                         children: _buildDataRows(usersOnPage), // A new method for data rows
//                         // Add borders between rows for better separation
//                         border: TableBorder.symmetric(
//                           inside: BorderSide(width: 1, color: Colors.grey.shade200),
//                         ),
//                       ),
//                     ),
//                   ),
//
//                   // --- FIXED PAGINATION FOOTER ---
//                   const Divider(height: 1, thickness: 1),
//                   _buildPaginationControls(totalRows, firstRow, lastRow, totalPages),
//                 ],
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   // --- NEW METHOD TO BUILD THE HEADER ROW FOR THE `Table` WIDGET ---
//   TableRow _buildHeaderRow() {
//     return TableRow(
//       decoration: BoxDecoration(color: Colors.grey.shade100),
//       children: [
//         _buildHeaderCell('Name'),
//         _buildHeaderCell('Phone Number'),
//         _buildHeaderCell('Email'),
//         _buildHeaderCell('Status'),
//         _buildHeaderCell('Actions'),
//       ],
//     );
//   }
//
//   Widget _buildHeaderCell(String text) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
//       child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
//     );
//   }
//
// // --- NEW METHOD TO BUILD THE DATA ROWS FOR THE `Table` WIDGET ---
//   List<TableRow> _buildDataRows(List<User> usersOnPage) {
//     return usersOnPage.map((user) {
//       return TableRow(
//         // Use decoration to create a hover effect if desired
//         decoration: BoxDecoration(
//           color: Colors.transparent,
//         ),
//         children: [
//           _buildDataCell(Text(user.name)),
//           _buildDataCell(Text(user.phoneNumber)),
//           _buildDataCell(Text(user.email)),
//           _buildDataCell(
//             Chip(
//               label: Text(user.status),
//               backgroundColor: user.status == 'Active' ? Colors.green.shade100 : Colors.grey.shade300,
//               labelStyle: TextStyle(color: user.status == 'Active' ? Colors.green.shade800 : Colors.grey.shade800),
//               visualDensity: VisualDensity.compact,
//             ),
//           ),
//           _buildDataCell(
//             Row(
//               mainAxisAlignment: MainAxisAlignment.start,
//               children: [
//                 IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _editUser(user)),
//                 IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _deleteUser(user)),
//               ],
//             ),
//           ),
//         ],
//       );
//     }).toList();
//   }
//
//   Widget _buildDataCell(Widget child) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
//       child: Align(
//         alignment: Alignment.centerLeft,
//         child: child,
//       ),
//     );
//   }
//
//   // --- WIDGET FOR PAGINATION CONTROLS ---
//   Widget _buildPaginationControls(int totalRows, int firstRow, int lastRow, int totalPages) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.end,
//         children: [
//           const Text('Rows per page:'),
//           const SizedBox(width: 16),
//           // --- DROPDOWN FOR PAGE SIZE SELECTION ---
//           DropdownButton<int>(
//             value: _rowsPerPage,
//             items: _availableRowsPerPage.map((int value) {
//               return DropdownMenuItem<int>(
//                 value: value,
//                 child: Text(value.toString()),
//               );
//             }).toList(),
//             onChanged: (int? newValue) {
//               if (newValue != null) {
//                 setState(() {
//                   _rowsPerPage = newValue;
//                   _currentPage = 0; // Reset to first page when size changes
//                 });
//               }
//             },
//           ),
//           const SizedBox(width: 32),
//           Text('${firstRow + 1} - $lastRow of $totalRows'),
//           const SizedBox(width: 24),
//           IconButton(
//             icon: const Icon(Icons.chevron_left),
//             onPressed: _currentPage > 0
//                 ? () => setState(() => _currentPage--)
//                 : null, // Disable if on the first page
//             tooltip: 'Previous Page',
//           ),
//           const SizedBox(width: 16),
//           IconButton(
//             icon: const Icon(Icons.chevron_right),
//             onPressed: (_currentPage + 1) < totalPages
//                 ? () => setState(() => _currentPage++)
//                 : null, // Disable if on the last page
//             tooltip: 'Next Page',
//           ),
//         ],
//       ),
//     );
//   }
//
//   // --- METHOD to build rows for the current page ---
//   List<DataRow> _buildTableRows(List<User> usersOnPage) {
//     return usersOnPage.map((user) {
//       return DataRow(
//         cells: [
//           DataCell(Text(user.name)),
//           DataCell(Text(user.phoneNumber)),
//           DataCell(Text(user.email)),
//           DataCell(
//             Chip(
//               label: Text(user.status),
//               backgroundColor: user.status == 'Active' ? Colors.green.shade100 : Colors.grey.shade300,
//               labelStyle: TextStyle(color: user.status == 'Active' ? Colors.green.shade800 : Colors.grey.shade800),
//             ),
//           ),
//           DataCell(
//             Row(
//               children: [
//                 IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _editUser(user)),
//                 IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _deleteUser(user)),
//               ],
//             ),
//           ),
//         ],
//       );
//     }).toList();
//   }
//
//   // --- Unchanged helper methods ---
//   Widget _buildHeader() {
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       children: [
//         Text('Users', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
//         Row(
//           children: [
//             SizedBox(
//               width: 250,
//               child: TextField(
//                 controller: _searchController,
//                 decoration: const InputDecoration(
//                   labelText: 'Search Users',
//                   prefixIcon: Icon(Icons.search),
//                   border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(8))),
//                 ),
//               ),
//             ),
//             const SizedBox(width: 16),
//             ElevatedButton.icon(
//               onPressed: _addUser,
//               icon: const Icon(Icons.add),
//               label: const Text('Add User'),
//               style: ElevatedButton.styleFrom(
//                 padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
//                 shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
//               ),
//             ),
//           ],
//         ),
//       ],
//     );
//   }
//
//   List<DataColumn> _buildTableColumns() {
//     return const [
//       DataColumn(label: Text('Name')),
//       DataColumn(label: Text('Phone Number')),
//       DataColumn(label: Text('Email')),
//       DataColumn(label: Text('Status')),
//       DataColumn(label: Text('Actions')),
//     ];
//   }
// }
