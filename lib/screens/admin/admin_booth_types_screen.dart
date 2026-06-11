import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminBoothTypesScreen extends StatefulWidget {
  const AdminBoothTypesScreen({super.key});

  @override
  State<AdminBoothTypesScreen> createState() => _AdminBoothTypesScreenState();
}

class _AdminBoothTypesScreenState extends State<AdminBoothTypesScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _sizeController = TextEditingController();
  final _descriptionController = TextEditingController();

  Future<void> _addBoothType() async {
    if (_nameController.text.isEmpty || _priceController.text.isEmpty) return;
    final newType = {
      'name': _nameController.text.trim(),
      'price': double.parse(_priceController.text),
      'size': _sizeController.text.trim(),
      'description': _descriptionController.text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    };
    await _firestore.collection('boothTypes').add(newType);
    _clearForm();
  }

  void _clearForm() {
    _nameController.clear();
    _priceController.clear();
    _sizeController.clear();
    _descriptionController.clear();
  }

  Future<void> _deleteType(String docId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Booth Type'),
        content: const Text('Are you sure?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirm == true) {
      await _firestore.collection('boothTypes').doc(docId).delete();
    }
  }

  Future<void> _editType(String docId, Map<String, dynamic> data) async {
    final nameController = TextEditingController(text: data['name']);
    final priceController = TextEditingController(text: data['price'].toString());
    final sizeController = TextEditingController(text: data['size'] ?? '');
    final descController = TextEditingController(text: data['description'] ?? '');
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit Booth Type'),
        content: Column(
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Name')),
            TextField(controller: priceController, decoration: const InputDecoration(labelText: 'Price (RM)'), keyboardType: TextInputType.number),
            TextField(controller: sizeController, decoration: const InputDecoration(labelText: 'Size (e.g., 15 sqm)')),
            TextField(controller: descController, decoration: const InputDecoration(labelText: 'Description')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (result == true) {
      await _firestore.collection('boothTypes').doc(docId).update({
        'name': nameController.text.trim(),
        'price': double.tryParse(priceController.text) ?? 0,
        'size': sizeController.text.trim(),
        'description': descController.text.trim(),
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(controller: _nameController, decoration: const InputDecoration(labelText: 'Booth Type Name')),
                TextField(controller: _priceController, decoration: const InputDecoration(labelText: 'Price (RM)'), keyboardType: TextInputType.number),
                TextField(controller: _sizeController, decoration: const InputDecoration(labelText: 'Size (e.g., 15 sqm)')),
                TextField(controller: _descriptionController, decoration: const InputDecoration(labelText: 'Description')),
                const SizedBox(height: 12),
                ElevatedButton(onPressed: _addBoothType, child: const Text('Add Booth Type')),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore.collection('boothTypes').orderBy('price').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final docs = snapshot.data!.docs;
                if (docs.isEmpty) return const Center(child: Text('No booth types defined'));
                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: ListTile(
                        title: Text(data['name']),
                        subtitle: Text('RM${data['price']} | ${data['size']}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(icon: const Icon(Icons.edit), onPressed: () => _editType(doc.id, data)),
                            IconButton(icon: const Icon(Icons.delete), onPressed: () => _deleteType(doc.id)),
                          ],
                        ),
                      ),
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
}