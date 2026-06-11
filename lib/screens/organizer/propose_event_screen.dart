import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import '../../services/firestore_service.dart';
import '../../services/auth_service.dart';
import '../../models/event.dart';

class ProposeEventScreen extends StatefulWidget {
  const ProposeEventScreen({super.key});

  @override
  State<ProposeEventScreen> createState() => _ProposeEventScreenState();
}

class _ProposeEventScreenState extends State<ProposeEventScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  // Location field removed
  DateTime? _startDate;
  DateTime? _endDate;
  String _category = 'General';
  String? _coverImageUrl;
  bool _isSubmitting = false;

  final FirestoreService _firestore = FirestoreService();
  final AuthService _auth = AuthService();
  final ImagePicker _picker = ImagePicker();

  // Manual Cloudinary upload (unsigned)
  Future<String?> _uploadToCloudinary(File imageFile) async {
    const cloudName = 'YOUR_CLOUD_NAME';
    const uploadPreset = 'YOUR_UPLOAD_PRESET';
    final url = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');
    final request = http.MultipartRequest('POST', url);
    request.fields['upload_preset'] = uploadPreset;
    request.files.add(await http.MultipartFile.fromPath('file', imageFile.path));
    final response = await request.send();
    final responseData = await response.stream.bytesToString();
    final json = jsonDecode(responseData);
    if (response.statusCode == 200 && json['secure_url'] != null) {
      return json['secure_url'];
    }
    return null;
  }

  Future<void> _pickCoverImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final url = await _uploadToCloudinary(File(image.path));
      if (url != null) setState(() => _coverImageUrl = url);
      else throw Exception('Upload failed');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload error: $e')));
    } finally {
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _submitProposal() async {
    if (!_formKey.currentState!.validate()) return;
    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Select dates')));
      return;
    }
    setState(() => _isSubmitting = true);
    final user = _auth.currentUser!;
    final event = ExhibitionEvent(
      id: '',
      organizerUid: user.uid,
      name: _nameController.text.trim(),
      description: _descController.text.trim(),
      startDate: _startDate!,
      endDate: _endDate!,
      location: '',   // empty – will be set by admin later
      status: 'Upcoming',
      gridRows: 0,
      gridColumns: 0,
      booths: [],
      preventAdjacentBooths: false,
      isPublished: false,
      category: _category,
      coverImageUrl: _coverImageUrl,
      approvalStatus: 'pending',
    );
    await _firestore.saveEvent(event);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Event proposal submitted for admin approval')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Propose New Event')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              GestureDetector(
                onTap: _pickCoverImage,
                child: Container(
                  height: 150,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: _coverImageUrl != null
                      ? ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(_coverImageUrl!, fit: BoxFit.cover),
                  )
                      : const Center(child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [Icon(Icons.add_photo_alternate), Text('Cover Image')],
                  )),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(controller: _nameController, decoration: const InputDecoration(labelText: 'Event Name'), validator: (v) => v!.isEmpty ? 'Required' : null),
              const SizedBox(height: 12),
              TextFormField(controller: _descController, decoration: const InputDecoration(labelText: 'Description'), maxLines: 3, validator: (v) => v!.isEmpty ? 'Required' : null),
              // Location field removed
              const SizedBox(height: 12),
              ListTile(
                title: Text(_startDate == null ? 'Start Date' : DateFormat.yMMMd().format(_startDate!)),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final date = await showDatePicker(context: context, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365 * 2)));
                  if (date != null) setState(() => _startDate = date);
                },
              ),
              ListTile(
                title: Text(_endDate == null ? 'End Date' : DateFormat.yMMMd().format(_endDate!)),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final date = await showDatePicker(context: context, firstDate: _startDate ?? DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365 * 2)));
                  if (date != null) setState(() => _endDate = date);
                },
              ),
              DropdownButtonFormField<String>(
                value: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: const ['General', 'Tech', 'Automotive', 'Art', 'Science'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setState(() => _category = v!),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submitProposal,
                style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                child: _isSubmitting ? const CircularProgressIndicator() : const Text('Submit for Approval'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}