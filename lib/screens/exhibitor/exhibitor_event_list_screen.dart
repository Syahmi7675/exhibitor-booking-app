import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/event.dart';
import '../../services/firestore_service.dart';
import '../../services/auth_service.dart';
import '../event_detail_screen.dart';

class ExhibitorEventListScreen extends StatefulWidget {
  const ExhibitorEventListScreen({super.key});

  @override
  State<ExhibitorEventListScreen> createState() => _ExhibitorEventListScreenState();
}

class _ExhibitorEventListScreenState extends State<ExhibitorEventListScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();
  final TextEditingController _searchController = TextEditingController();
  String _searchKeyword = '';
  String? _statusFilter = 'All';
  late SharedPreferences _prefs;

  final List<String> _statusOptions = ['All', 'Upcoming', 'Ongoing', 'Completed'];

  @override
  void initState() {
    super.initState();
    _loadPreferences();
    _searchController.addListener(() {
      setState(() => _searchKeyword = _searchController.text);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPreferences() async {
    _prefs = await SharedPreferences.getInstance();
    setState(() {
      _searchKeyword = _prefs.getString('exhibitorSearchKeyword') ?? '';
      _searchController.text = _searchKeyword;
      _statusFilter = _prefs.getString('exhibitorStatusFilter') ?? 'All';
    });
  }

  void _saveFilter() {
    _prefs.setString('exhibitorSearchKeyword', _searchKeyword);
    if (_statusFilter != null) {
      _prefs.setString('exhibitorStatusFilter', _statusFilter!);
    }
  }

  Stream<List<ExhibitionEvent>> get _filteredEvents {
    return _firestoreService.getPublishedEvents().map((events) {
      return events.where((e) {
        if (_statusFilter != 'All' && e.computedStatus != _statusFilter) return false;
        if (_searchKeyword.isNotEmpty) {
          final nameMatch = e.name.toLowerCase().contains(_searchKeyword.toLowerCase());
          final locationMatch = e.location.toLowerCase().contains(_searchKeyword.toLowerCase());
          if (!nameMatch && !locationMatch) return false;
        }
        return true;
      }).toList();
    });
  }

  Future<void> _logout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _authService.signOut();
      if (context.mounted) {
        Navigator.pushReplacementNamed(context, '/');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Logged out successfully')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    final userName = user?.email?.split('@').first ?? 'Exhibitor';
    return Scaffold(
      appBar: AppBar(
        title: Text('Welcome, $userName', style: const TextStyle(fontWeight: FontWeight.w500)),
        automaticallyImplyLeading: false,  // no back button
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context), // ✅ correct – lambda passes context
            tooltip: 'Logout',
          ),
        ],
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
        foregroundColor: Colors.white, // ensures text/icons are white
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search exhibitions...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
                filled: true,
                fillColor: Colors.grey.shade100,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchKeyword.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchKeyword = '');
                    _saveFilter();
                  },
                )
                    : null,
              ),
              onChanged: (_) {
                setState(() {});
                _saveFilter();
              },
            ),
          ),
          // Status filter chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              height: 50,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _statusOptions.length,
                itemBuilder: (context, index) {
                  final status = _statusOptions[index];
                  final isSelected = _statusFilter == status;
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: FilterChip(
                      label: Text(status),
                      selected: isSelected,
                      onSelected: (_) {
                        setState(() => _statusFilter = status);
                        _saveFilter();
                      },
                      backgroundColor: Colors.grey.shade200,
                      selectedColor: Colors.blue.shade100,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.blue.shade900 : Colors.black87,
                        fontWeight: isSelected ? FontWeight.bold : null,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          // Event list (no heading)
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                setState(() {});
                await Future.delayed(const Duration(seconds: 1));
              },
              child: StreamBuilder<List<ExhibitionEvent>>(
                stream: _filteredEvents,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final events = snapshot.data!;
                  if (events.isEmpty) {
                    return const Center(child: Text('No events match your filters'));
                  }
                  return ListView.builder(
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      final event = events[index];
                      return _ExhibitorEventCard(event: event);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Event card for exhibitor (same as guest but without login button inside)
class _ExhibitorEventCard extends StatelessWidget {
  final ExhibitionEvent event;
  const _ExhibitorEventCard({required this.event});

  Color _statusColor() {
    switch (event.computedStatus) {
      case 'Upcoming':
        return Colors.orange;
      case 'Ongoing':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.pushNamed(context, '/eventDetail', arguments: event.id);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Event image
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
                child: const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.image, size: 50, color: Colors.grey),
                      SizedBox(height: 8),
                      Text('No image', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status chip
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: _statusColor().withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      event.computedStatus,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: _statusColor(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    event.name,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    event.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        '${_formatDate(event.startDate)} – ${_formatDate(event.endDate)}',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          event.location,
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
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

  String _formatDate(DateTime date) => '${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}/${date.year}';
}