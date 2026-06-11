import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import 'create_user_screen.dart';
import 'user_detail_screen.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchKeyword = '';
  String _roleFilter = 'all';
  final AuthService _auth = AuthService();

  final List<String> _roleOptions = ['all', 'exhibitor', 'organizer', 'admin'];

  Future<void> _deleteUser(BuildContext context, String userId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete User'),
        content: const Text('Are you sure you want to delete this user? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirm == true) {
      await _auth.deleteUserFirestore(userId);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('User deleted')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by email...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchKeyword.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchKeyword = '');
                  },
                )
                    : null,
              ),
              onChanged: (value) => setState(() => _searchKeyword = value.toLowerCase()),
            ),
          ),
          // Role filter chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              height: 40,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _roleOptions.length,
                itemBuilder: (context, index) {
                  final role = _roleOptions[index];
                  final displayName = role == 'all' ? 'All' : role[0].toUpperCase() + role.substring(1);
                  final isSelected = _roleFilter == role;
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: FilterChip(
                      label: Text(displayName),
                      selected: isSelected,
                      onSelected: (_) => setState(() => _roleFilter = role),
                      backgroundColor: Colors.grey.shade200,
                      selectedColor: Colors.blue.shade100,
                    ),
                  );
                },
              ),
            ),
          ),
          // Users list
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                var users = snapshot.data!.docs;
                if (_roleFilter != 'all') {
                  users = users.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final role = data['role'] ?? 'exhibitor';
                    return role == _roleFilter;
                  }).toList();
                }
                if (_searchKeyword.isNotEmpty) {
                  users = users.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final email = (data['email'] ?? '').toLowerCase();
                    return email.contains(_searchKeyword);
                  }).toList();
                }
                if (users.isEmpty) {
                  return const Center(child: Text('No users found'));
                }
                return ListView.builder(
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final doc = users[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final uid = doc.id;
                    final email = data['email'] ?? '';
                    final roleStr = data['role'] ?? 'exhibitor';
                    final role = UserRole.values.firstWhere((e) => e.name == roleStr);
                    final name = data['name'] ?? '';
                    return Card(
                      margin: const EdgeInsets.all(8),
                      child: ListTile(
                        leading: CircleAvatar(child: Text(name.isNotEmpty ? name[0].toUpperCase() : email[0].toUpperCase())),
                        title: Text(name.isNotEmpty ? name : email),
                        subtitle: Text('Role: ${role.name}'),
                        trailing: PopupMenuButton<UserRole>(
                          initialValue: role,
                          onSelected: (newRole) async {
                            await _auth.updateUserProfile(uid, {'role': newRole.name});
                            setState(() {});
                          },
                          itemBuilder: (_) => UserRole.values.map((r) => PopupMenuItem(value: r, child: Text(r.name))).toList(),
                        ),
                        onTap: () async {
                          final userData = await _auth.getUserData(uid);
                          if (userData != null) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => UserDetailScreen(user: userData)),
                            );
                          }
                        },
                        onLongPress: () => _deleteUser(context, uid),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateUserScreen()),
          );
        },
        child: const Icon(Icons.add),
        tooltip: 'Create User',
      ),
    );
  }
}