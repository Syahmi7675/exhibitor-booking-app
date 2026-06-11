import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../services/firestore_service.dart';
import '../../services/auth_service.dart';
import '../../models/event.dart';
import '../event_detail_screen.dart';
import 'create_edit_event_screen.dart';

class OrganizerEventsScreen extends StatelessWidget {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();

  OrganizerEventsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser!;
    return RefreshIndicator(
      onRefresh: () async => Future.delayed(const Duration(seconds: 1)),
      child: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'My Events',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          StreamBuilder<List<ExhibitionEvent>>(
            stream: _firestoreService.getEventsByOrganizer(user.uid),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return SliverFillRemaining(
                  child: Center(child: Text('Error: ${snapshot.error}')),
                );
              }
              if (!snapshot.hasData) {
                return const SliverFillRemaining(child: Center(child: CircularProgressIndicator()));
              }
              final events = snapshot.data!;
              if (events.isEmpty) {
                return SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Text('No events yet'),
                        SizedBox(height: 16),
                        Text('Tap + to propose a new event'),
                      ],
                    ),
                  ),
                );
              }
              return SliverList(
                delegate: SliverChildBuilderDelegate(
                      (context, index) {
                    final event = events[index];
                    return _OrganizerEventCard(event: event);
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

class _OrganizerEventCard extends StatelessWidget {
  final ExhibitionEvent event;
  const _OrganizerEventCard({required this.event});

  String getStatusText() {
    if (event.approvalStatus == 'pending') return 'Pending Approval';
    if (event.approvalStatus == 'rejected') return 'Rejected: ${event.rejectionReason ?? ''}';
    if (!event.isActive) return event.computedStatus == 'Completed' ? 'Completed' : 'Cancelled';
    return 'Approved';
  }

  Color getStatusColor() {
    if (event.approvalStatus == 'pending') return Colors.orange;
    if (event.approvalStatus == 'rejected') return Colors.red;
    if (!event.isActive) return Colors.grey;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    final isEditable = event.isActive;
    final buttonText = event.approvalStatus == 'pending' ? 'Edit Proposal' : 'Edit Booth';
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => EventDetailScreen(eventId: event.id)),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover image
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
                      Text('${_formatDate(event.startDate)} - ${_formatDate(event.endDate)}', style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Expanded(child: Text(event.location, style: const TextStyle(fontSize: 12))),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (isEditable)
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => CreateEditEventScreen(event: event)),
                          );
                        },
                        icon: const Icon(Icons.edit),
                        label: Text(buttonText),
                      ),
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