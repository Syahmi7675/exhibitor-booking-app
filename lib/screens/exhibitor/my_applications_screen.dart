import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/application_service.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../models/booth_application.dart';
import '../../models/event.dart';
import 'application_detail_screen.dart';

class MyApplicationsScreen extends StatelessWidget {
  final ApplicationService _appService = ApplicationService();
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  MyApplicationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser!;
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bookings'),
        automaticallyImplyLeading: false,
        centerTitle: false,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.blue.shade700, Colors.purple.shade500],
            ),
          ),
        ),
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<BoothApplication>>(
        stream: _appService.getApplicationsForUser(user.uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final apps = snapshot.data!;
          if (apps.isEmpty) {
            return const Center(child: Text('No bookings yet.'));
          }
          return ListView.builder(
            itemCount: apps.length,
            itemBuilder: (context, index) {
              final app = apps[index];
              return FutureBuilder<ExhibitionEvent?>(
                future: _getEventForApplication(app),
                builder: (context, eventSnapshot) {
                  final event = eventSnapshot.data;
                  final isEventActive = event?.isActive ?? true;
                  return _ApplicationCard(
                    application: app,
                    event: event,
                    isEventActive: isEventActive,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Future<ExhibitionEvent?> _getEventForApplication(BoothApplication app) async {
    try {
      return await _firestoreService.getEventById(app.eventId);
    } catch (e) {
      return null;
    }
  }
}

class _ApplicationCard extends StatelessWidget {
  final BoothApplication application;
  final ExhibitionEvent? event;
  final bool isEventActive;

  const _ApplicationCard({
    required this.application,
    required this.event,
    required this.isEventActive,
  });

  Color _getStatusColor() {
    switch (application.status) {
      case ApplicationStatus.pending:
        return Colors.amber.shade700;
      case ApplicationStatus.approved:
        return Colors.green;
      case ApplicationStatus.rejected:
        return Colors.red;
      case ApplicationStatus.cancelled:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  Future<void> _removeBooking(BuildContext context) async {
    if (application.status != ApplicationStatus.pending) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only pending applications can be cancelled')),
      );
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancel Booking'),
        content: const Text('Are you sure you want to cancel this application? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Yes')),
        ],
      ),
    );
    if (confirm == true) {
      final appService = ApplicationService();
      await appService.deleteApplication(application.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Booking cancelled')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status chip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: _getStatusColor().withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                application.status.name.toUpperCase(),
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _getStatusColor()),
              ),
            ),
            const SizedBox(height: 12),
            // Company name
            Text(
              application.companyName,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            // Submitted date
            Row(
              children: [
                const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Text(
                  'Applied: ${_formatDate(application.submittedAt)}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 4),
            // Selected booths
            Text(
              'Booths: ${application.selectedBoothIds.join(', ')}',
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
            // Event name and date if available
            if (event != null) ...[
              const SizedBox(height: 8),
              Text(
                event!.name,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              Text(
                '${DateFormat('dd MMM yyyy').format(event!.startDate)} - ${DateFormat('dd MMM yyyy').format(event!.endDate)}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
            const SizedBox(height: 12),
            // Buttons – only show if the event is active
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ApplicationDetailScreen(application: application),
                      ),
                    );
                  },
                  child: const Text('View Details'),
                ),
                if (application.status == ApplicationStatus.pending && isEventActive) ...[
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => _removeBooking(context),
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    child: const Text('Cancel'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}