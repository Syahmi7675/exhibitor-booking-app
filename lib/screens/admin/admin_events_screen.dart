import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/firestore_service.dart';
import '../../models/event.dart';
import 'admin_event_detail_screen.dart';
import '../organizer/create_edit_event_screen.dart';

class AdminEventsScreen extends StatefulWidget {
  const AdminEventsScreen({super.key});

  @override
  State<AdminEventsScreen> createState() => _AdminEventsScreenState();
}

class _AdminEventsScreenState extends State<AdminEventsScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _searchController = TextEditingController();
  String _searchKeyword = '';
  String _statusFilter = 'all';

  final List<String> _filterOptions = ['all', 'pending', 'approved', 'rejected', 'cancelled'];

  Stream<List<ExhibitionEvent>> get _filteredEvents {
    return _firestoreService.getAllEvents().map((events) {
      return events.where((e) {
        if (_statusFilter != 'all' && e.approvalStatus != _statusFilter) return false;
        if (_searchKeyword.isNotEmpty) {
          final nameMatch = e.name.toLowerCase().contains(_searchKeyword.toLowerCase());
          final locationMatch = e.location.toLowerCase().contains(_searchKeyword.toLowerCase());
          if (!nameMatch && !locationMatch) return false;
        }
        return true;
      }).toList();
    });
  }

  Future<void> _createEventWithOrganizer() async {
    final organizersSnapshot = await FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'organizer').get();
    final organizers = organizersSnapshot.docs.map((doc) => {'uid': doc.id, 'email': doc.data()['email'] ?? ''}).toList();
    if (organizers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No organizers found.')));
      return;
    }
    final selectedOrganizer = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Select Organizer'),
        content: SizedBox(width: double.maxFinite, child: ListView.builder(
          shrinkWrap: true, itemCount: organizers.length,
          itemBuilder: (context, index) => ListTile(
            title: Text(organizers[index]['email']),
            onTap: () => Navigator.pop(context, organizers[index]),
          ),
        )),
      ),
    );
    if (selectedOrganizer != null) {
      final dummyEvent = ExhibitionEvent(
        id: '', organizerUid: selectedOrganizer['uid'], name: '', description: '', startDate: DateTime.now(), endDate: DateTime.now(),
        location: '', status: 'Upcoming', gridRows: 0, gridColumns: 0, booths: [], preventAdjacentBooths: false, isPublished: false,
        category: 'General', approvalStatus: 'pending',
      );
      Navigator.push(context, MaterialPageRoute(builder: (_) => CreateEditEventScreen(event: dummyEvent)));
    }
  }

  void _editEvent(ExhibitionEvent event) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => CreateEditEventScreen(event: event)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Events'), automaticallyImplyLeading: false, elevation: 0),
      body: Column(
        children: [
          // Search bar (unchanged)
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search events...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchKeyword.isNotEmpty ? IconButton(icon: const Icon(Icons.clear), onPressed: () { _searchController.clear(); setState(() => _searchKeyword = ''); }) : null,
              ),
              onChanged: (value) => setState(() => _searchKeyword = value),
            ),
          ),
          // Filter chips (unchanged)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              height: 40,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _filterOptions.length,
                itemBuilder: (context, index) {
                  final filter = _filterOptions[index];
                  final displayName = filter == 'all' ? 'All' : filter[0].toUpperCase() + filter.substring(1);
                  final isSelected = _statusFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: FilterChip(
                      label: Text(displayName), selected: isSelected,
                      onSelected: (_) => setState(() => _statusFilter = filter),
                      backgroundColor: Colors.grey.shade200, selectedColor: Colors.blue.shade100,
                    ),
                  );
                },
              ),
            ),
          ),
          // Event list
          Expanded(
            child: StreamBuilder<List<ExhibitionEvent>>(
              stream: _filteredEvents,
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final events = snapshot.data!;
                if (events.isEmpty) return const Center(child: Text('No events match your filters'));
                return ListView.builder(
                  itemCount: events.length,
                  itemBuilder: (context, index) {
                    final event = events[index];
                    return _AdminEventCard(
                      event: event,
                      onViewDetails: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AdminEventDetailScreen(event: event))),
                      onEdit: () => _editEvent(event),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(onPressed: _createEventWithOrganizer, child: const Icon(Icons.add)),
    );
  }
}

class _AdminEventCard extends StatelessWidget {
  final ExhibitionEvent event;
  final VoidCallback onViewDetails;
  final VoidCallback onEdit;
  const _AdminEventCard({required this.event, required this.onViewDetails, required this.onEdit});

  Color getStatusColor() {
    switch (event.approvalStatus) {
      case 'pending': return Colors.orange;
      case 'approved': return Colors.green;
      case 'rejected': return Colors.red;
      case 'cancelled': return Colors.grey;
      default: return Colors.blue;
    }
  }
  String getStatusText() {
    switch (event.approvalStatus) {
      case 'pending': return 'Pending';
      case 'approved': return 'Approved';
      case 'rejected': return 'Rejected';
      case 'cancelled': return 'Cancelled';
      default: return event.approvalStatus;
    }
  }

  @override
  Widget build(BuildContext context) {
    final showEdit = event.approvalStatus == 'approved';
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: getStatusColor().withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
              child: Text(getStatusText(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: getStatusColor())),
            ),
            const SizedBox(height: 12),
            Text(event.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(children: [const Icon(Icons.calendar_today, size: 14), const SizedBox(width: 4), Text('${_formatDate(event.startDate)} - ${_formatDate(event.endDate)}')]),
            const SizedBox(height: 4),
            Row(children: [const Icon(Icons.location_on, size: 14), const SizedBox(width: 4), Expanded(child: Text(event.location))]),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(onPressed: onViewDetails, child: const Text('View Details')),
                if (showEdit) ...[
                  const SizedBox(width: 8),
                  ElevatedButton.icon(onPressed: onEdit, icon: const Icon(Icons.edit, size: 18), label: const Text('Edit')),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
  String _formatDate(DateTime date) => '${date.month}/${date.day}/${date.year}';
}