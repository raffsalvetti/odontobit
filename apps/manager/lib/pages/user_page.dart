import 'dart:math';
import 'package:flutter/material.dart';
import 'package:odontobit/models/user.dart';
import 'package:odontobit/screens/user_profile_screen.dart';
import 'package:odontobit/services/user_service.dart'; // Import the new service

class UserListScreen extends StatefulWidget {
  const UserListScreen({super.key});

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

// DataTableSource is no longer needed with this manual approach
// class _UserDataSource extends DataTableSource { ... }

class _UserListScreenState extends State<UserListScreen> {
  // --- STATE MANAGEMENT ---
  final UserService _userService = MockUserService(); // Inject the service
  final TextEditingController _searchController = TextEditingController();
  late Future<List<User>> _usersFuture; // Future to drive the FutureBuilder
  String _searchQuery = '';

  // --- STATE FOR MANUAL PAGINATION ---
  int _rowsPerPage = 10;
  int _currentPage = 0;
  final List<int> _availableRowsPerPage = [5, 10, 20, 50];

  static const double _desktopBreakpoint = 768.0;

  @override
  void initState() {
    super.initState();
    _usersFuture = _userService.getModels();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    if (_searchController.text != _searchQuery) {
      setState(() {
        _searchQuery = _searchController.text;
        _currentPage = 0;
        _usersFuture = _userService.getModels(searchQuery: _searchQuery);
      });
    }
  }

  // This function now just re-triggers the future
  void _refreshData() {
    setState(() {
      // Corrected from getModels() to getUsers()
      _usersFuture = _userService.getModels(searchQuery: _searchQuery);
    });
  }

  Future<void> _showUserProfile({User? user}) async {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= _desktopBreakpoint;

    final User? result = isDesktop
        ? await showDialog<User>(
      context: context,
      builder: (context) => Dialog(
        child: SizedBox(
            width: 800, height: 650, child: UserProfileScreen(user: user)),
      ),
    )
        : await Navigator.of(context).push<User>(
      MaterialPageRoute(builder: (context) => UserProfileScreen(user: user)),
    );

    if (result != null) {
      // Instead of modifying a local list, we call the service
      if (user == null) {
        // Corrected from addModel() to addUser()
        await _userService.addModel(result);
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${result.name} added successfully!')));
      } else {
        // Corrected from updateModel() to updateUser()
        await _userService.updateModel(result);
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${result.name} updated successfully!')));
      }
      _refreshData(); // Refresh the list from the "database"
    }
  }

  void _addUser() => _showUserProfile();
  void _editUser(User user) => _showUserProfile(user: user);

  void _deleteUser(User user) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirm Deletion'),
          content: Text('Are you sure you want to delete ${user.name}?'),
          actions: <Widget>[
            TextButton(
                child: const Text('Cancel'),
                onPressed: () => Navigator.of(context).pop()),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
              onPressed: () async {
                Navigator.of(context).pop();
                // Corrected from deleteModel() to deleteUser()
                await _userService.deleteModel(user.id);
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${user.name} deleted')));
                _refreshData(); // Refresh the list
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 24),
          Expanded(
            child: FutureBuilder<List<User>>(
              future: _usersFuture,
              builder: (context, snapshot) {
                // Handle different states of the Future
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text('No users found.'));
                }

                final allUsers = snapshot.data!;
                // --- Manual Pagination Logic ---
                final int totalRows = allUsers.length;
                final int firstRow = _currentPage * _rowsPerPage;
                final int lastRow = min(firstRow + _rowsPerPage, totalRows);
                final List<User> usersOnPage =
                allUsers.isEmpty ? [] : allUsers.sublist(firstRow, lastRow);
                final int totalPages =
                totalRows > 0 ? (totalRows / _rowsPerPage).ceil() : 1;

                // --- Define Shared Column Widths ---
                final Map<int, TableColumnWidth> columnWidths = {
                  0: const FlexColumnWidth(2.5), // Name
                  1: const FlexColumnWidth(2.0), // Phone Number
                  2: const FlexColumnWidth(2.5), // Email
                  3: const FlexColumnWidth(1.5), // Status
                  4: const FlexColumnWidth(1.5), // Actions
                };

                return Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      // --- FIXED TABLE HEADER ---
                      Table(
                        columnWidths: columnWidths,
                        children: [_buildHeaderRow()],
                      ),
                      const Divider(height: 1, thickness: 1),

                      // --- SCROLLABLE TABLE BODY ---
                      Expanded(
                        child: SingleChildScrollView(
                          child: Table(
                            columnWidths: columnWidths,
                            children: _buildDataRows(usersOnPage),
                            border: TableBorder.symmetric(
                              inside: BorderSide(
                                  width: 1, color: Colors.grey.shade200),
                            ),
                          ),
                        ),
                      ),

                      // --- FIXED PAGINATION FOOTER ---
                      const Divider(height: 1, thickness: 1),
                      _buildPaginationControls(
                          totalRows, firstRow, lastRow, totalPages),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- WIDGET FOR PAGINATION CONTROLS ---
  Widget _buildPaginationControls(
      int totalRows, int firstRow, int lastRow, int totalPages) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          const Text('Rows per page:'),
          const SizedBox(width: 16),
          DropdownButton<int>(
            value: _rowsPerPage,
            items: _availableRowsPerPage.map((int value) {
              return DropdownMenuItem<int>(
                value: value,
                child: Text(value.toString()),
              );
            }).toList(),
            onChanged: (int? newValue) {
              if (newValue != null) {
                setState(() {
                  _rowsPerPage = newValue;
                  _currentPage = 0; // Reset to first page
                });
              }
            },
          ),
          const SizedBox(width: 32),
          Text('${firstRow + 1} - $lastRow of $totalRows'),
          const SizedBox(width: 24),
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: _currentPage > 0 ? () => setState(() => _currentPage--) : null,
            tooltip: 'Previous Page',
          ),
          const SizedBox(width: 16),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed:
            (_currentPage + 1) < totalPages ? () => setState(() => _currentPage++) : null,
            tooltip: 'Next Page',
          ),
        ],
      ),
    );
  }

  // --- METHOD TO BUILD THE HEADER ROW for the `Table` widget ---
  TableRow _buildHeaderRow() {
    return TableRow(
      decoration: BoxDecoration(color: Colors.grey.shade100),
      children: [
        _buildHeaderCell('Name'),
        _buildHeaderCell('Phone Number'),
        _buildHeaderCell('Email'),
        _buildHeaderCell('Status'),
        _buildHeaderCell('Actions'),
      ],
    );
  }

  Widget _buildHeaderCell(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }

  // --- METHOD TO BUILD THE DATA ROWS for the `Table` widget ---
  List<TableRow> _buildDataRows(List<User> usersOnPage) {
    return usersOnPage.map((user) {
      return TableRow(
        children: [
          _buildDataCell(Text(user.name)),
          _buildDataCell(Text(user.phoneNumber)),
          _buildDataCell(Text(user.email)),
          _buildDataCell(
            Chip(
              label: Text(user.status),
              backgroundColor: user.status == 'Active'
                  ? Colors.green.shade100
                  : Colors.grey.shade300,
              labelStyle: TextStyle(
                  color: user.status == 'Active'
                      ? Colors.green.shade800
                      : Colors.grey.shade800),
              visualDensity: VisualDensity.compact,
            ),
          ),
          _buildDataCell(
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                IconButton(
                    icon: const Icon(Icons.edit, color: Colors.blue),
                    onPressed: () => _editUser(user)),
                IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _deleteUser(user)),
              ],
            ),
          ),
        ],
      );
    }).toList();
  }

  Widget _buildDataCell(Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: child,
      ),
    );
  }

  // Unchanged helper methods
  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('Users',
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(fontWeight: FontWeight.bold)),
        Row(
          children: [
            SizedBox(
              width: 250,
              child: TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  labelText: 'Search Users',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8))),
                ),
              ),
            ),
            const SizedBox(width: 16),
            ElevatedButton.icon(
              onPressed: _addUser,
              icon: const Icon(Icons.add),
              label: const Text('Add User'),
              style: ElevatedButton.styleFrom(
                padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
