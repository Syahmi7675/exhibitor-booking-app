import 'package:flutter/material.dart';
import '../../models/event.dart';
import '../../models/booth.dart';
import '../../services/firestore_service.dart';

class BoothManagementScreen extends StatefulWidget {
  final ExhibitionEvent event;
  const BoothManagementScreen({super.key, required this.event});

  @override
  State<BoothManagementScreen> createState() => _BoothManagementScreenState();
}

class _BoothManagementScreenState extends State<BoothManagementScreen> {
  late List<Booth> _booths;
  final FirestoreService _firestore = FirestoreService();

  @override
  void initState() {
    super.initState();
    _booths = List.from(widget.event.booths);
  }

  Future<void> _saveChanges() async {
    final updatedEvent = ExhibitionEvent(
      id: widget.event.id,
      organizerUid: widget.event.organizerUid,
      name: widget.event.name,
      description: widget.event.description,
      startDate: widget.event.startDate,
      endDate: widget.event.endDate,
      location: widget.event.location,
      status: widget.event.status,
      gridRows: widget.event.gridRows,
      gridColumns: widget.event.gridColumns,
      booths: _booths,
      preventAdjacentBooths: widget.event.preventAdjacentBooths,
      isPublished: widget.event.isPublished,
      floorPlanImageUrl: widget.event.floorPlanImageUrl,
    );
    await _firestore.saveEvent(updatedEvent);
    if (mounted) Navigator.pop(context);
  }

  void _updateBooth(Booth booth) async {
    final priceController = TextEditingController(text: booth.price.toString());
    final sizeController = TextEditingController(text: booth.size);
    final categoryController = TextEditingController(text: booth.category);
    String? selectedStatus = booth.status;

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Edit ${booth.label}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: priceController,
              decoration: const InputDecoration(labelText: 'Price'),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: sizeController,
              decoration: const InputDecoration(labelText: 'Size'),
            ),
            TextField(
              controller: categoryController,
              decoration: const InputDecoration(labelText: 'Category'),
            ),
            DropdownButtonFormField<String>(
              value: selectedStatus,
              items: const [
                DropdownMenuItem(value: 'available', child: Text('Available')),
                DropdownMenuItem(value: 'booked', child: Text('Booked')),
              ],
              onChanged: (v) => selectedStatus = v,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );

    if (saved == true) {
      setState(() {
        booth.price = double.tryParse(priceController.text) ?? booth.price;
        booth.size = sizeController.text;
        booth.category = categoryController.text;
        booth.status = selectedStatus ?? booth.status;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Manage Booths - ${widget.event.name}')),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: widget.event.gridColumns,
          childAspectRatio: 1.2,
        ),
        itemCount: _booths.length,
        itemBuilder: (context, index) {
          final booth = _booths[index];
          return Card(
            color: booth.status == 'available' ? Colors.green.shade50 : Colors.red.shade50,
            child: InkWell(
              onTap: () => _updateBooth(booth),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(booth.label, style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('\$${booth.price.toStringAsFixed(0)}'),
                    Text(booth.size),
                    Text(booth.status),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: ElevatedButton(onPressed: _saveChanges, child: const Text('Save All Changes')),
      ),
    );
  }
}