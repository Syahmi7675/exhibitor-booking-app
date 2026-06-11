import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../widgets/booth_grid.dart';
import '../models/booth.dart';
import '../models/event.dart';
import '../models/user_model.dart';
import 'exhibitor/booth_application_form_screen.dart';

class EventDetailScreen extends StatefulWidget {
  final String eventId;
  const EventDetailScreen({super.key, required this.eventId});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();

  Map<String, List<Booth>> _groupBoothsByCategory(List<Booth> booths) {
    final map = <String, List<Booth>>{};
    for (var booth in booths) {
      map.putIfAbsent(booth.category, () => []).add(booth);
    }
    return map;
  }

  double _getMinPriceForCategory(List<Booth> booths) {
    if (booths.isEmpty) return 0;
    return booths.map((b) => b.price).reduce((a, b) => a < b ? a : b);
  }

  String _getSizeForCategory(List<Booth> booths) {
    if (booths.isEmpty) return '';
    return booths.first.size;
  }

  String _getCategoryDescription(String category) {
    switch (category.toLowerCase()) {
      case 'standard': return 'Basic setup';
      case 'premium': return 'Prime location';
      case 'premium+': return 'Prime location + extra space';
      case 'corner suite': return '2-side open';
      default: return 'Standard booth';
    }
  }

  void _handleBoothTap(Booth booth, ExhibitionEvent event) async {
    if (!event.isActive) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(event.computedStatus == 'Completed' ? 'Event Completed' : 'Event Cancelled'),
          content: Text('This event is no longer accepting bookings.'),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
        ),
      );
      return;
    }
    final user = _authService.currentUser;
    if (user == null) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Login Required'),
          content: const Text('Please login to book a booth.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/login');
              },
              child: const Text('Login'),
            ),
          ],
        ),
      );
    } else {
      final role = await _authService.getUserRole(user.uid);
      if (role == UserRole.organizer || role == UserRole.admin) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Booth ${booth.label}'),
            content: Text(
              'Price: RM${booth.price}\nSize: ${booth.size}\nCategory: ${booth.category}',
            ),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
          ),
        );
      } else {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Booth ${booth.label}'),
            content: Text(
              'Price: RM${booth.price}\nSize: ${booth.size}\nCategory: ${booth.category}',
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BoothApplicationFormScreen(
                        event: event,
                        selectedBooth: booth,
                      ),
                    ),
                  );
                },
                child: const Text('Proceed to Bookings'),
              ),
            ],
          ),
        );
      }
    }
  }

  void _showFullScreenImage(String imageUrl) {
    if (imageUrl.isEmpty) return;
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 4.0,
          child: CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.contain,
            placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
            errorWidget: (context, url, error) => const Center(child: Icon(Icons.broken_image, size: 100, color: Colors.white)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Event Details'),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: FutureBuilder<ExhibitionEvent>(
        future: _firestoreService.getEventById(widget.eventId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final event = snapshot.data!;
          final boothsByCategory = _groupBoothsByCategory(event.booths);
          final dateFormat = DateFormat('MMM dd, yyyy');
          final showLoginButton = _authService.currentUser == null && event.isActive;

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Cover image
                if (event.coverImageUrl != null && event.coverImageUrl!.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: event.coverImageUrl!,
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      height: 200,
                      color: Colors.grey.shade300,
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                    errorWidget: (context, url, error) => Container(
                      height: 200,
                      color: Colors.grey.shade300,
                      child: const Icon(Icons.broken_image, size: 50),
                    ),
                  )
                else
                  Container(
                    height: 200,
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
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.name,
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(
                            '${dateFormat.format(event.startDate)} - ${dateFormat.format(event.endDate)}',
                            style: const TextStyle(fontSize: 14, color: Colors.grey),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        event.description,
                        style: const TextStyle(fontSize: 16, height: 1.4),
                      ),
                      const SizedBox(height: 24),

                      // Floor plan
                      if (event.floorPlanImageUrl != null && event.floorPlanImageUrl!.isNotEmpty) ...[
                        const Text('Floor Plan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: () => _showFullScreenImage(event.floorPlanImageUrl!),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: CachedNetworkImage(
                              imageUrl: event.floorPlanImageUrl!,
                              height: 200,
                              fit: BoxFit.contain,
                              placeholder: (context, url) => Container(
                                width: 300,
                                height: 200,
                                color: Colors.grey.shade300,
                                child: const Center(child: CircularProgressIndicator()),
                              ),
                              errorWidget: (context, url, error) => Container(
                                width: 300,
                                height: 200,
                                color: Colors.grey.shade300,
                                child: const Center(child: Icon(Icons.broken_image, size: 50)),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Booth Layout
                      const Text('Booth Layout', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Container(
                          width: event.gridColumns * 100.0,
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.all(8),
                          child: BoothGrid(
                            booths: event.booths,
                            rows: event.gridRows,
                            columns: event.gridColumns,
                            onBoothTap: (booth) => _handleBoothTap(booth, event),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 16,
                        children: [
                          _legendItem(Colors.green, 'Available'),
                          _legendItem(Colors.red, 'Sold'),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Booth Categories
                      const Text('Booth Categories', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      ...boothsByCategory.entries.map((entry) {
                        final minPrice = _getMinPriceForCategory(entry.value);
                        final size = _getSizeForCategory(entry.value);
                        final description = _getCategoryDescription(entry.key);
                        return _categoryCard(entry.key, size, minPrice, description);
                      }).toList(),
                      const SizedBox(height: 24),

                      if (showLoginButton)
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () => Navigator.pushNamed(context, '/login'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('Login to Book a Booth'),
                          ),
                        ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 16, height: 16, color: color.withOpacity(0.5)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _categoryCard(String name, String size, double price, String description) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text('$size ● $description'),
                ],
              ),
            ),
            Text('RM ${price.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
      ),
    );
  }
}