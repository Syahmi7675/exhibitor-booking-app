import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/booth_application.dart';
import '../../models/add_on_item.dart';
import '../../services/application_service.dart';
import '../../services/firestore_service.dart';
import 'edit_application_screen.dart';

class ApplicationDetailScreen extends StatefulWidget {
  final BoothApplication application;
  const ApplicationDetailScreen({super.key, required this.application});

  @override
  State<ApplicationDetailScreen> createState() => _ApplicationDetailScreenState();
}

class _ApplicationDetailScreenState extends State<ApplicationDetailScreen> {
  final ApplicationService _appService = ApplicationService();
  final FirestoreService _firestoreService = FirestoreService();
  bool _isDeleting = false;
  bool _isEventActive = true;

  @override
  void initState() {
    super.initState();
    _checkEventActive();
  }

  Future<void> _checkEventActive() async {
    try {
      final event = await _firestoreService.getEventById(widget.application.eventId);
      if (mounted) {
        setState(() {
          _isEventActive = event.isActive;
        });
      }
    } catch (e) {
      // If event not found, assume inactive
      setState(() {
        _isEventActive = false;
      });
    }
  }

  Future<void> _deleteApplication() async {
    if (widget.application.status != ApplicationStatus.pending) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only pending applications can be cancelled')),
      );
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancel Application'),
        content: const Text('Are you sure you want to cancel this application? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Yes')),
        ],
      ),
    );
    if (confirm == true) {
      setState(() => _isDeleting = true);
      await _appService.deleteApplication(widget.application.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Application cancelled')),
        );
        Navigator.pop(context);
      }
    }
  }

  void _editApplication() {
    if (widget.application.status != ApplicationStatus.pending) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only pending applications can be edited')),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditApplicationScreen(application: widget.application),
      ),
    ).then((_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final isPending = widget.application.status == ApplicationStatus.pending;
    final showActions = isPending && _isEventActive;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Booth Application Details'),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        actions: [
          if (showActions)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: _editApplication,
              tooltip: 'Edit',
            ),
          if (showActions)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: _deleteApplication,
              tooltip: 'Cancel',
            ),
        ],
      ),
      body: _isDeleting
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Booth Details
            const Text('Booth Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Divider(thickness: 1),
            const SizedBox(height: 8),
            Text('Booth: ${widget.application.selectedBoothIds.join(', ')}'),
            const SizedBox(height: 4),
            Text('Price: RM ${widget.application.boothPrice.toStringAsFixed(0)}'),
            const SizedBox(height: 4),
            Text('Size: ${widget.application.boothSize}'),
            const SizedBox(height: 24),

            // Contact Person
            const Text('Contact Person', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Divider(thickness: 1),
            const SizedBox(height: 8),
            Text('Name: ${widget.application.contactName}'),
            const SizedBox(height: 4),
            Text('Email: ${widget.application.contactEmail}'),
            const SizedBox(height: 4),
            Text('Phone: ${widget.application.contactPhone}'),
            const SizedBox(height: 4),
            Text('Designation: ${widget.application.contactDesignation}'),
            const SizedBox(height: 24),

            // Company Information
            const Text('Company Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Divider(thickness: 1),
            const SizedBox(height: 8),
            Text('Company: ${widget.application.companyName}'),
            const SizedBox(height: 4),
            Text('Description: ${widget.application.companyDescription}'),
            const SizedBox(height: 4),
            Text('Exhibit: ${widget.application.exhibitProfile}'),
            const SizedBox(height: 24),

            // Add-ons
            if (widget.application.selectedAddOns.isNotEmpty) ...[
              const Text('Add-ons', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const Divider(thickness: 1),
              const SizedBox(height: 8),
              ...widget.application.selectedAddOns.map((addon) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text('${addon.name} - RM${addon.price}'),
                );
              }),
              const SizedBox(height: 24),
            ],

            // Rejection Reason
            if (widget.application.rejectionReason != null) ...[
              const Text('Rejection Reason', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red)),
              const Divider(thickness: 1, color: Colors.red),
              const SizedBox(height: 8),
              Text(widget.application.rejectionReason!),
            ],

            if (!_isEventActive && isPending)
              Container(
                margin: const EdgeInsets.only(top: 16),
                padding: const EdgeInsets.all(12),
                color: Colors.grey.shade200,
                child: const Text(
                  'This event is no longer active. You cannot edit or cancel this application.',
                  style: TextStyle(color: Colors.red),
                ),
              ),
          ],
        ),
      ),
    );
  }
}