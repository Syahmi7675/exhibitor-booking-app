import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../services/application_service.dart';
import '../../services/firestore_service.dart';
import '../../services/auth_service.dart';
import '../../models/booth_application.dart';
import '../../models/event.dart';

class OrganizerApplicationsScreen extends StatefulWidget {
  const OrganizerApplicationsScreen({super.key});

  @override
  State<OrganizerApplicationsScreen> createState() => _OrganizerApplicationsScreenState();
}

class _OrganizerApplicationsScreenState extends State<OrganizerApplicationsScreen> {
  final ApplicationService _appService = ApplicationService();
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _auth = AuthService();
  String _statusFilter = 'All';
  List<ExhibitionEvent> _events = [];
  Map<String, ExhibitionEvent> _eventMap = {};

  final List<String> _filterOptions = ['All', 'pending', 'approved', 'rejected', 'cancelled'];

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    final user = _auth.currentUser!;
    _firestoreService.getEventsByOrganizer(user.uid).listen((events) {
      setState(() {
        _events = events;
        _eventMap = {for (var e in events) e.id: e};
      });
    });
  }

  Future<void> _updateStatus(BoothApplication app, String newStatus, {String? reason}) async {
    final statusEnum = ApplicationStatus.values.firstWhere(
          (e) => e.name == newStatus,
      orElse: () => ApplicationStatus.pending,
    );
    await _appService.updateApplicationStatus(app.id, statusEnum, reason: reason);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Application ${newStatus.toUpperCase()}')),
      );
    }
  }

  Future<void> _showApproveDialog(BoothApplication app) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Approve Application'),
        content: Text('Approve application from ${app.companyName}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Approve')),
        ],
      ),
    );
    if (confirm == true) {
      await _updateStatus(app, 'approved');
    }
  }

  Future<void> _showRejectDialog(BoothApplication app) async {
    final reasonController = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reject Application'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Please provide a reason for rejection:'),
            const SizedBox(height: 8),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(hintText: 'Reason...'),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (reasonController.text.trim().isNotEmpty) {
                Navigator.pop(context, true);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a reason')),
                );
              }
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _updateStatus(app, 'rejected', reason: reasonController.text.trim());
    }
  }

  Future<void> _showCancelDialog(BoothApplication app) async {
    final reasonController = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancel Approved Application'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Please provide a cancellation reason:'),
            const SizedBox(height: 8),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(hintText: 'Reason...'),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (reasonController.text.trim().isNotEmpty) {
                Navigator.pop(context, true);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a reason')),
                );
              }
            },
            child: const Text('Cancel Booking'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _updateStatus(app, 'cancelled', reason: reasonController.text.trim());
    }
  }

  void _showApplicationDetails(BoothApplication app) {
    final event = _eventMap[app.eventId];
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(app.companyName),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (event != null) Text('Event: ${event.name}', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('Booths: ${app.selectedBoothIds.join(', ')}'),
              Text('Price: RM${app.boothPrice.toStringAsFixed(0)}'),
              Text('Size: ${app.boothSize}'),
              const Divider(),
              const Text('Contact Person', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('Name: ${app.contactName}'),
              Text('Email: ${app.contactEmail}'),
              Text('Phone: ${app.contactPhone}'),
              Text('Designation: ${app.contactDesignation}'),
              const Divider(),
              const Text('Company Information', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('Description: ${app.companyDescription}'),
              Text('Exhibit: ${app.exhibitProfile}'),
              if (app.selectedAddOns.isNotEmpty) ...[
                const Divider(),
                const Text('Add-ons', style: TextStyle(fontWeight: FontWeight.bold)),
                ...app.selectedAddOns.map((a) => Text('• ${a.name} - RM${a.price}')),
              ],
              if (app.rejectionReason != null) ...[
                const Divider(),
                Text('Rejection Reason: ${app.rejectionReason}', style: const TextStyle(color: Colors.red)),
              ],
              if (app.reviewedAt != null && app.status == ApplicationStatus.cancelled)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('Cancelled on: ${DateFormat('dd MMM yyyy').format(app.reviewedAt!)}'),
                ),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser!;
    return Scaffold(
      body: Column(
        children: [
          // Removed the header "VibeSpace / Review Applications"
          // Filter chips
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SizedBox(
              height: 40,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _filterOptions.length,
                itemBuilder: (context, index) {
                  final filter = _filterOptions[index];
                  final displayName = filter == 'All' ? 'All' : filter[0].toUpperCase() + filter.substring(1);
                  final isSelected = _statusFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: FilterChip(
                      label: Text(displayName),
                      selected: isSelected,
                      onSelected: (_) => setState(() => _statusFilter = filter),
                      backgroundColor: Colors.grey.shade200,
                      selectedColor: Colors.blue.shade100,
                    ),
                  );
                },
              ),
            ),
          ),
          // Applications list
          Expanded(
            child: StreamBuilder<List<BoothApplication>>(
              stream: _getFilteredApplicationsStream(user.uid),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final apps = snapshot.data!;
                if (apps.isEmpty) {
                  return const Center(child: Text('No applications'));
                }
                return ListView.builder(
                  itemCount: apps.length,
                  itemBuilder: (context, index) {
                    final app = apps[index];
                    final event = _eventMap[app.eventId];
                    return _ApplicationCard(
                      application: app,
                      event: event,
                      onApprove: () => _showApproveDialog(app),
                      onReject: () => _showRejectDialog(app),
                      onCancel: app.status == ApplicationStatus.approved ? () => _showCancelDialog(app) : null,
                      onViewDetails: () => _showApplicationDetails(app),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Stream<List<BoothApplication>> _getFilteredApplicationsStream(String organizerUid) {
    return FirebaseFirestore.instance
        .collection('events')
        .where('organizerUid', isEqualTo: organizerUid)
        .snapshots()
        .asyncMap((eventSnapshot) async {
      final eventIds = eventSnapshot.docs.map((doc) => doc.id).toList();
      if (eventIds.isEmpty) return <BoothApplication>[];
      Query query = FirebaseFirestore.instance
          .collection('booth_applications')
          .where('eventId', whereIn: eventIds);
      if (_statusFilter != 'All') {
        query = query.where('status', isEqualTo: _statusFilter);
      }
      final appsSnapshot = await query.get();
      return appsSnapshot.docs
          .map((doc) => BoothApplication.fromMap(doc.id, doc.data() as Map<String, dynamic>))
          .toList();
    });
  }
}

class _ApplicationCard extends StatelessWidget {
  final BoothApplication application;
  final ExhibitionEvent? event;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback? onCancel;
  final VoidCallback onViewDetails;

  const _ApplicationCard({
    required this.application,
    required this.event,
    required this.onApprove,
    required this.onReject,
    this.onCancel,
    required this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd MMM yyyy');
    final submittedDate = dateFormat.format(application.submittedAt);
    final boothType = application.selectedBoothIds.isNotEmpty
        ? (application.selectedBoothIds.first[0] == 'A' ? 'Premium Booth' : 'Standard Booth')
        : 'Booth';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              application.contactName,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              application.companyName,
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            if (event != null) ...[
              Text(
                event!.name,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              Text(
                '${dateFormat.format(event!.startDate)} - ${dateFormat.format(event!.endDate)}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              boothType,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            Text(
              'Applied: $submittedDate',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            if (application.status != ApplicationStatus.pending)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: application.status == ApplicationStatus.approved
                      ? Colors.green.shade100
                      : (application.status == ApplicationStatus.rejected
                      ? Colors.red.shade100
                      : Colors.grey.shade100),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  application.status.name.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: application.status == ApplicationStatus.approved
                        ? Colors.green
                        : (application.status == ApplicationStatus.rejected ? Colors.red : Colors.grey),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            // Action buttons row
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: onViewDetails,
                  child: const Text('View Details'),
                ),
                if (application.status == ApplicationStatus.pending) ...[
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: onApprove,
                    style: TextButton.styleFrom(foregroundColor: Colors.green),
                    child: const Text('Approve'),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: onReject,
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    child: const Text('Reject'),
                  ),
                ],
                if (application.status == ApplicationStatus.approved && onCancel != null) ...[
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: onCancel,
                    style: TextButton.styleFrom(foregroundColor: Colors.orange),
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