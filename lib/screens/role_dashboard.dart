import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import 'event_list_screen.dart';
import 'exhibitor/exhibitor_main_screen.dart';
import 'organizer/organizer_main_screen.dart';
import 'admin/admin_main_screen.dart';

class RoleDashboard extends StatelessWidget {
  final UserRole role;
  final AuthService _auth = AuthService();

  RoleDashboard({super.key, required this.role});

  Future<void> _logout(BuildContext context) async {
    await _auth.signOut();
    if (context.mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => EventListScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // If exhibitor, immediately go to main screen instead of showing dashboard
    if (role == UserRole.exhibitor) {
      return const ExhibitorMainScreen();
    }
    if (role == UserRole.organizer) {
      return const OrganizerMainScreen();
    }

    if (role == UserRole.admin) {
      return const AdminMainScreen();
    }

    // For organizer/admin, keep a simple dashboard (can be extended later)
    return Scaffold(
      appBar: AppBar(
        title: Text('Dashboard - ${role.name.toUpperCase()}'),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: () => _logout(context)),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.dashboard, size: 80),
            const SizedBox(height: 24),
            Text('Welcome, ${role.name} user!', style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 16),
            if (role == UserRole.organizer) ...[
              // Placeholder for organizer features (Phase 4)
              const Text('Organizer features coming soon'),
            ] else if (role == UserRole.admin) ...[
              const Text('Admin panel coming soon'),
            ],
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () {
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => EventListScreen()));
              },
              child: const Text('Browse Events (Guest Mode)'),
            ),
          ],
        ),
      ),
    );
  }
}