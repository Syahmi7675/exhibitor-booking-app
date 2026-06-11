import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/firestore_service.dart';
import '../../services/cloudinary_service.dart';
import '../../widgets/booth_grid.dart';
import '../../models/booth.dart';
import '../../models/event.dart';
import '../organizer/create_edit_event_screen.dart';

class AdminEventDetailScreen extends StatefulWidget {
  final ExhibitionEvent event;
  const AdminEventDetailScreen({super.key, required this.event});

  @override
  State<AdminEventDetailScreen> createState() => _AdminEventDetailScreenState();
}

class _AdminEventDetailScreenState extends State<AdminEventDetailScreen> {
  late ExhibitionEvent _event;
  final FirestoreService _firestore = FirestoreService();
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _event = widget.event;
  }

  void _handleBoothTap(BuildContext context, Booth booth) {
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

  // Approve dialog (unchanged) – includes location, rows, cols, floor plan upload
  Future<void> _setupAndApproveEvent() async {
    final locationController = TextEditingController(text: _event.location);
    final rowsController = TextEditingController(text: _event.gridRows.toString());
    final colsController = TextEditingController(text: _event.gridColumns.toString());
    String? floorPlanUrl = _event.floorPlanImageUrl;

    Future<void> uploadFloorPlan() async {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image == null) return;
      final url = await CloudinaryService.uploadImage(image);
      if (url != null) {
        floorPlanUrl = url;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Floor plan uploaded')));
      }
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Approve Event'),
        content: StatefulBuilder(
          builder: (context, setStateDialog) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: locationController,
                decoration: const InputDecoration(labelText: 'Location'),
                validator: (v) => v!.isEmpty ? 'Location required' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: rowsController,
                decoration: const InputDecoration(labelText: 'Grid Rows'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: colsController,
                decoration: const InputDecoration(labelText: 'Grid Columns'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () async {
                  await uploadFloorPlan();
                  setStateDialog(() {});
                },
                child: const Text('Upload Floor Plan Image'),
              ),
              if (floorPlanUrl != null)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('Floor plan uploaded', style: TextStyle(color: Colors.green)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Approve')),
        ],
      ),
    );

    if (result == true) {
      final rows = int.tryParse(rowsController.text) ?? 4;
      final cols = int.tryParse(colsController.text) ?? 5;
      List<Booth> booths = [];
      for (int r = 0; r < rows; r++) {
        for (int c = 0; c < cols; c++) {
          final label = String.fromCharCode(65 + r) + (c + 1).toString();
          booths.add(Booth(
            row: r,
            col: c,
            label: label,
            price: 0.0,
            size: '',
            category: '',
            status: 'available',
          ));
        }
      }
      final updatedEvent = ExhibitionEvent(
        id: _event.id,
        organizerUid: _event.organizerUid,
        name: _event.name,
        description: _event.description,
        startDate: _event.startDate,
        endDate: _event.endDate,
        location: locationController.text.trim(),
        status: _event.status,
        gridRows: rows,
        gridColumns: cols,
        booths: booths,
        preventAdjacentBooths: true,
        isPublished: false,
        floorPlanImageUrl: floorPlanUrl,
        category: _event.category,
        coverImageUrl: _event.coverImageUrl,
        approvalStatus: 'approved',
      );
      await _firestore.saveEvent(updatedEvent);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Event approved')));
        setState(() => _event = updatedEvent);
      }
    }
  }

  Future<void> _rejectEvent() async {
    final reasonController = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reject Event'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Provide rejection reason:'),
            TextField(controller: reasonController, decoration: const InputDecoration(hintText: 'Reason...'), maxLines: 3),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Reject')),
        ],
      ),
    );
    if (confirm == true) {
      final updatedEvent = ExhibitionEvent(
        id: _event.id,
        organizerUid: _event.organizerUid,
        name: _event.name,
        description: _event.description,
        startDate: _event.startDate,
        endDate: _event.endDate,
        location: _event.location,
        status: _event.status,
        gridRows: _event.gridRows,
        gridColumns: _event.gridColumns,
        booths: _event.booths,
        preventAdjacentBooths: _event.preventAdjacentBooths,
        isPublished: false,
        floorPlanImageUrl: _event.floorPlanImageUrl,
        category: _event.category,
        coverImageUrl: _event.coverImageUrl,
        approvalStatus: 'rejected',
        rejectionReason: reasonController.text.trim(),
      );
      await _firestore.saveEvent(updatedEvent);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Event rejected')));
        Navigator.pop(context);
      }
    }
  }

  Future<void> _cancelEvent() async {
    final reasonController = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancel Event'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Provide cancellation reason:'),
            TextField(controller: reasonController, decoration: const InputDecoration(hintText: 'Reason...'), maxLines: 3),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Cancel Event')),
        ],
      ),
    );
    if (confirm == true) {
      final updatedEvent = ExhibitionEvent(
        id: _event.id,
        organizerUid: _event.organizerUid,
        name: _event.name,
        description: _event.description,
        startDate: _event.startDate,
        endDate: _event.endDate,
        location: _event.location,
        status: _event.status,
        gridRows: _event.gridRows,
        gridColumns: _event.gridColumns,
        booths: _event.booths,
        preventAdjacentBooths: _event.preventAdjacentBooths,
        isPublished: false,
        floorPlanImageUrl: _event.floorPlanImageUrl,
        category: _event.category,
        coverImageUrl: _event.coverImageUrl,
        approvalStatus: 'cancelled',
        rejectionReason: reasonController.text.trim(),
      );
      await _firestore.saveEvent(updatedEvent);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Event cancelled')));
        Navigator.pop(context);
      }
    }
  }

  Future<void> _deleteEvent() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Event'),
        content: const Text('Are you sure? This will delete all booths and applications permanently.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirm == true) {
      await _firestore.deleteEvent(_event.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Event deleted')));
        Navigator.pop(context);
      }
    }
  }

  // Admin-only floor plan change button
  Future<void> _changeFloorPlan() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final url = await CloudinaryService.uploadImage(image);
      if (url != null && url.isNotEmpty) {
        final updatedEvent = ExhibitionEvent(
          id: _event.id,
          organizerUid: _event.organizerUid,
          name: _event.name,
          description: _event.description,
          startDate: _event.startDate,
          endDate: _event.endDate,
          location: _event.location,
          status: _event.status,
          gridRows: _event.gridRows,
          gridColumns: _event.gridColumns,
          booths: _event.booths,
          preventAdjacentBooths: _event.preventAdjacentBooths,
          isPublished: _event.isPublished,
          floorPlanImageUrl: url,
          category: _event.category,
          coverImageUrl: _event.coverImageUrl,
          approvalStatus: _event.approvalStatus,
        );
        await _firestore.saveEvent(updatedEvent);
        if (mounted) {
          setState(() => _event = updatedEvent);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Floor plan updated successfully')),
          );
        }
      } else {
        throw Exception('Cloudinary returned null URL');
      }
    } catch (e) {
      print('FLOOR PLAN UPLOAD ERROR: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e')),
        );
      }
    } finally {
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM dd, yyyy');
    final isActive = _event.isActive;

    Map<String, List<Booth>> boothsByCategory = {};
    for (var booth in _event.booths) {
      boothsByCategory.putIfAbsent(booth.category, () => []).add(booth);
    }

    double getMinPriceForCategory(List<Booth> booths) {
      if (booths.isEmpty) return 0;
      return booths.map((b) => b.price).reduce((a, b) => a < b ? a : b);
    }

    String getSizeForCategory(List<Booth> booths) {
      if (booths.isEmpty) return '';
      return booths.first.size;
    }

    String getCategoryDescription(String category) {
      switch (category.toLowerCase()) {
        case 'standard': return 'Basic setup';
        case 'premium': return 'Prime location';
        case 'premium+': return 'Prime location + extra space';
        case 'corner suite': return '2-side open';
        default: return 'Standard booth';
      }
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Event Details'),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        actions: [
          if (_event.approvalStatus == 'approved')
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => CreateEditEventScreen(event: _event)));
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover image (same as before)
            if (_event.coverImageUrl != null && _event.coverImageUrl!.isNotEmpty)
              CachedNetworkImage(
                imageUrl: _event.coverImageUrl!,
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
                  Text(_event.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        '${dateFormat.format(_event.startDate)} - ${dateFormat.format(_event.endDate)}',
                        style: const TextStyle(fontSize: 14, color: Colors.grey),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(_event.description, style: const TextStyle(fontSize: 16, height: 1.4)),
                  const SizedBox(height: 24),

                  // Floor plan image (if exists, with change button below)
                  if (_event.floorPlanImageUrl != null && _event.floorPlanImageUrl!.isNotEmpty) ...[
                    const Text('Floor Plan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => _showFullScreenImage(_event.floorPlanImageUrl!),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: CachedNetworkImage(
                          imageUrl: _event.floorPlanImageUrl!,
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

                  const Text('Booth Layout', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Container(
                      width: _event.gridColumns * 100.0,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: BoothGrid(
                        booths: _event.booths,
                        rows: _event.gridRows,
                        columns: _event.gridColumns,
                        onBoothTap: (booth) => _handleBoothTap(context, booth),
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
                  const Text('Booth Categories', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  ...boothsByCategory.entries.map((entry) {
                    final minPrice = getMinPriceForCategory(entry.value);
                    final size = getSizeForCategory(entry.value);
                    final description = getCategoryDescription(entry.key);
                    return _categoryCard(entry.key, size, minPrice, description);
                  }).toList(),
                  const SizedBox(height: 24),

                  const Text('Status:', style: TextStyle(fontWeight: FontWeight.bold)),
                  Text(_event.approvalStatus),
                  if (_event.rejectionReason != null) ...[
                    const SizedBox(height: 8),
                    const Text('Rejection Reason:', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(_event.rejectionReason!),
                  ],
                  const SizedBox(height: 16),

                  if (_event.approvalStatus == 'pending') ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ElevatedButton.icon(
                          onPressed: _setupAndApproveEvent,
                          icon: const Icon(Icons.check),
                          label: const Text('Approve'),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                        ),
                        ElevatedButton.icon(
                          onPressed: _rejectEvent,
                          icon: const Icon(Icons.close),
                          label: const Text('Reject'),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        ),
                      ],
                    ),
                  ],

                  if (_event.approvalStatus == 'approved' && isActive) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Publicly visible:', style: TextStyle(fontSize: 16)),
                        Switch(
                          value: _event.isPublished,
                          onChanged: (newValue) async {
                            final updated = ExhibitionEvent(
                              id: _event.id,
                              organizerUid: _event.organizerUid,
                              name: _event.name,
                              description: _event.description,
                              startDate: _event.startDate,
                              endDate: _event.endDate,
                              location: _event.location,
                              status: _event.status,
                              gridRows: _event.gridRows,
                              gridColumns: _event.gridColumns,
                              booths: _event.booths,
                              preventAdjacentBooths: _event.preventAdjacentBooths,
                              isPublished: newValue,
                              floorPlanImageUrl: _event.floorPlanImageUrl,
                              category: _event.category,
                              coverImageUrl: _event.coverImageUrl,
                              approvalStatus: _event.approvalStatus,
                            );
                            await _firestore.saveEvent(updated);
                            setState(() => _event = updated);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Admin floor plan change button
                    ElevatedButton.icon(
                      onPressed: _changeFloorPlan,
                      icon: const Icon(Icons.upload),
                      label: const Text('Change Floor Plan'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 45),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ElevatedButton.icon(
                          onPressed: _cancelEvent,
                          icon: const Icon(Icons.cancel),
                          label: const Text('Cancel Event'),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                        ),
                        ElevatedButton.icon(
                          onPressed: _deleteEvent,
                          icon: const Icon(Icons.delete),
                          label: const Text('Delete Event'),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        ),
                      ],
                    ),
                  ],

                  if (!isActive && _event.approvalStatus != 'pending')
                    Container(
                      padding: const EdgeInsets.all(12),
                      color: Colors.grey.shade200,
                      child: Text(
                        _event.computedStatus == 'Completed'
                            ? 'This event has ended. It is view‑only.'
                            : 'This event has been cancelled.',
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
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