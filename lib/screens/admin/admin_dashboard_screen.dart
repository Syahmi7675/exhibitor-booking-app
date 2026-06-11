import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../services/firestore_service.dart';
import '../../services/auth_service.dart';
import '../../models/event.dart';
import 'admin_event_detail_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _auth = AuthService();

  Stream<int> _getTotalEventsCount() {
    return _firestoreService.getAllEvents().map((events) => events.length);
  }

  Stream<int> _getPendingApprovalCount() {
    return FirebaseFirestore.instance
        .collection('events')
        .where('approvalStatus', isEqualTo: 'pending')
        .snapshots()
        .map((snap) => snap.docs.length);
  }

  Stream<int> _getApprovedCount() {
    return FirebaseFirestore.instance
        .collection('events')
        .where('approvalStatus', isEqualTo: 'approved')
        .snapshots()
        .map((snap) => snap.docs.length);
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser!;
    final userName = user.email?.split('@').first ?? 'Admin';
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Text(
                'Welcome, $userName',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          // Summary cards (unchanged)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(child: _SummaryCard(title: 'Total Events', stream: _getTotalEventsCount(), icon: Icons.event, color: Colors.blue)),
                  const SizedBox(width: 16),
                  Expanded(child: _SummaryCard(title: 'Pending Approval', stream: _getPendingApprovalCount(), icon: Icons.pending, color: Colors.orange)),
                  const SizedBox(width: 16),
                  Expanded(child: _SummaryCard(title: 'Approved', stream: _getApprovedCount(), icon: Icons.check_circle, color: Colors.green)),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text('All Events', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ),
          ),
          // Event list (all events, tappable, no edit button in card)
          StreamBuilder<List<ExhibitionEvent>>(
            stream: _firestoreService.getAllEvents(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return SliverFillRemaining(child: Center(child: Text('Error: ${snapshot.error}')));
              }
              if (!snapshot.hasData) {
                return const SliverFillRemaining(child: Center(child: CircularProgressIndicator()));
              }
              final events = snapshot.data!;
              if (events.isEmpty) {
                return const SliverFillRemaining(child: Center(child: Text('No events')));
              }
              return SliverList(
                delegate: SliverChildBuilderDelegate(
                      (context, index) {
                    final event = events[index];
                    return _AdminEventCard(
                      event: event,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AdminEventDetailScreen(event: event),
                          ),
                        );
                      },
                    );
                  },
                  childCount: events.length,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final Stream<int> stream;
  final IconData icon;
  final Color color;
  const _SummaryCard({required this.title, required this.stream, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            StreamBuilder<int>(
              stream: stream,
              builder: (context, snapshot) => Text(
                snapshot.data?.toString() ?? '0',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color),
              ),
            ),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}

class _AdminEventCard extends StatelessWidget {
  final ExhibitionEvent event;
  final VoidCallback onTap;
  const _AdminEventCard({required this.event, required this.onTap});

  Color getStatusColor() {
    if (event.approvalStatus == 'pending') return Colors.orange;
    if (event.approvalStatus == 'rejected') return Colors.red;
    return Colors.green;
  }

  String getStatusText() {
    if (event.approvalStatus == 'pending') return 'Pending';
    if (event.approvalStatus == 'rejected') return 'Rejected';
    return 'Approved';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              child: event.coverImageUrl != null && event.coverImageUrl!.isNotEmpty
                  ? CachedNetworkImage(
                imageUrl: event.coverImageUrl!,
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  height: 150,
                  color: Colors.grey.shade300,
                  child: const Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (context, url, error) => Container(
                  height: 150,
                  color: Colors.grey.shade300,
                  child: const Center(child: Icon(Icons.broken_image, size: 50)),
                ),
              )
                  : Container(
                height: 150,
                color: Colors.grey.shade300,
                child: const Center(child: Icon(Icons.image, size: 50, color: Colors.grey)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: getStatusColor().withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      getStatusText(),
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: getStatusColor()),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(event.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(event.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text('${_formatDate(event.startDate)} - ${_formatDate(event.endDate)}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Expanded(child: Text(event.location, style: const TextStyle(fontSize: 12, color: Colors.grey))),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) => '${date.month}/${date.day}/${date.year}';
}