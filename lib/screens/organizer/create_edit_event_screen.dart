import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/event.dart';
import '../../models/booth.dart';
import '../../services/firestore_service.dart';
import '../../services/auth_service.dart';
import '../../services/cloudinary_service.dart';
import '../../models/user_model.dart';

class CreateEditEventScreen extends StatefulWidget {
  final ExhibitionEvent? event;
  const CreateEditEventScreen({super.key, this.event});

  @override
  State<CreateEditEventScreen> createState() => _CreateEditEventScreenState();
}

class _CreateEditEventScreenState extends State<CreateEditEventScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _locationController = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;
  String _category = 'General';
  String? _coverImageUrl;
  String? _floorPlanImageUrl;
  bool _isSaving = false;
  bool _isApproved = false;
  bool _hasChanges = false;
  UserRole? _currentUserRole; // to check if admin

  // Booth management
  List<List<Booth?>> _grid = [];
  int _gridRows = 0;
  int _gridColumns = 0;
  bool _boothsGenerated = false;
  bool _preventAdjacent = true;
  bool _isPublished = false;

  final FirestoreService _firestore = FirestoreService();
  final AuthService _auth = AuthService();
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadUserRole();
    _isApproved = widget.event?.approvalStatus == 'approved';
    if (widget.event != null) {
      _nameController.text = widget.event!.name;
      _descController.text = widget.event!.description;
      _locationController.text = widget.event!.location;
      _startDate = widget.event!.startDate;
      _endDate = widget.event!.endDate;
      _category = widget.event!.category;
      _coverImageUrl = widget.event!.coverImageUrl;
      _floorPlanImageUrl = widget.event!.floorPlanImageUrl;
      _isPublished = widget.event!.isPublished;
      if (_isApproved) {
        _gridRows = widget.event!.gridRows;
        _gridColumns = widget.event!.gridColumns;
        _preventAdjacent = widget.event!.preventAdjacentBooths;
        _buildGridFromBooths(widget.event!.booths);
        _boothsGenerated = true;
      }
    }
    _nameController.addListener(() => _markChanged());
    _descController.addListener(() => _markChanged());
    _locationController.addListener(() => _markChanged());
  }

  Future<void> _loadUserRole() async {
    final user = _auth.currentUser;
    if (user != null) {
      final role = await _auth.getUserRole(user.uid);
      setState(() => _currentUserRole = role);
    }
  }

  void _markChanged() {
    if (!_hasChanges) setState(() => _hasChanges = true);
  }

  void _buildGridFromBooths(List<Booth> booths) {
    _grid = List.generate(_gridRows, (_) => List.filled(_gridColumns, null));
    for (var booth in booths) {
      if (booth.row < _gridRows && booth.col < _gridColumns) {
        _grid[booth.row][booth.col] = booth;
      }
    }
  }

  List<Booth> _getBoothsFromGrid() {
    List<Booth> booths = [];
    for (int r = 0; r < _gridRows; r++) {
      for (int c = 0; c < _gridColumns; c++) {
        final booth = _grid[r][c];
        if (booth != null) booths.add(booth);
      }
    }
    return booths;
  }

  // Cover image upload (Cloudinary)
  Future<void> _pickCoverImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final url = await CloudinaryService.uploadImage(image);
      if (url != null) {
        setState(() => _coverImageUrl = url);
        _markChanged();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cover image uploaded')),
        );
      } else {
        throw Exception('Upload failed');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload error: $e')),
      );
    } finally {
      if (mounted) Navigator.pop(context);
    }
  }

  // Floor plan upload (only for admin)
  Future<void> _pickFloorPlanImage() async {
    if (_currentUserRole != UserRole.admin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only admin can change floor plan')),
      );
      return;
    }
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final url = await CloudinaryService.uploadImage(image);
      if (url != null) {
        setState(() => _floorPlanImageUrl = url);
        _markChanged();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Floor plan uploaded')),
        );
      } else {
        throw Exception('Upload failed');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload error: $e')),
      );
    } finally {
      if (mounted) Navigator.pop(context);
    }
  }

  // Booth management methods (fully functional)
  void _addBooth(int row, int col) async {
    final formKey = GlobalKey<FormState>();
    String label = String.fromCharCode(65 + row) + (col + 1).toString();
    String price = '1000';
    String size = '15 sqm';
    String category = 'Standard';
    String status = 'available';
    final bool isEditing = _isApproved;

    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add Booth'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                TextFormField(
                  initialValue: label,
                  decoration: const InputDecoration(labelText: 'Booth Label'),
                  onChanged: (v) => label = v,
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                TextFormField(
                  initialValue: price,
                  decoration: const InputDecoration(labelText: 'Price (RM)'),
                  keyboardType: TextInputType.number,
                  onChanged: (v) => price = v,
                ),
                TextFormField(
                  initialValue: size,
                  decoration: const InputDecoration(labelText: 'Size (e.g., 15 sqm)'),
                  onChanged: (v) => size = v,
                ),
                TextFormField(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  onChanged: (v) => category = v,
                ),
                if (isEditing) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: status,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(value: 'available', child: Text('Available')),
                      DropdownMenuItem(value: 'sold', child: Text('Sold')),
                    ],
                    onChanged: (v) => status = v!,
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Add')),
        ],
      ),
    );

    if (result == true) {
      final newBooth = Booth(
        row: row,
        col: col,
        label: label,
        price: double.tryParse(price) ?? 1000,
        size: size,
        category: category,
        status: status,
      );
      setState(() => _grid[row][col] = newBooth);
      _markChanged();
    }
  }

  void _editBooth(int row, int col) async {
    final booth = _grid[row][col];
    if (booth == null) return;
    final formKey = GlobalKey<FormState>();
    String label = booth.label;
    String price = booth.price.toString();
    String size = booth.size;
    String category = booth.category;
    String status = booth.status;

    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit Booth'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                TextFormField(
                  initialValue: label,
                  decoration: const InputDecoration(labelText: 'Booth Label'),
                  onChanged: (v) => label = v,
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                TextFormField(
                  initialValue: price,
                  decoration: const InputDecoration(labelText: 'Price (RM)'),
                  keyboardType: TextInputType.number,
                  onChanged: (v) => price = v,
                ),
                TextFormField(
                  initialValue: size,
                  decoration: const InputDecoration(labelText: 'Size (e.g., 15 sqm)'),
                  onChanged: (v) => size = v,
                ),
                TextFormField(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  onChanged: (v) => category = v,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(value: 'available', child: Text('Available')),
                    DropdownMenuItem(value: 'sold', child: Text('Sold')),
                  ],
                  onChanged: (v) => status = v!,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('Remove Booth'),
                        content: const Text('Are you sure you want to remove this booth?'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove')),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      Navigator.pop(context, false);
                      setState(() => _grid[row][col] = null);
                      _markChanged();
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                  child: const Text('Delete Booth'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () {
            if (formKey.currentState!.validate()) {
              Navigator.pop(context, true);
            }
          }, child: const Text('Save')),
        ],
      ),
    );

    if (result == true) {
      setState(() {
        _grid[row][col] = Booth(
          row: row,
          col: col,
          label: label,
          price: double.tryParse(price) ?? booth.price,
          size: size,
          category: category,
          status: status,
        );
      });
      _markChanged();
    }
  }

  Future<void> _saveEvent() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Save Changes'),
        content: const Text('Are you sure you want to save the changes?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (confirm != true) return;

    if (!_formKey.currentState!.validate()) return;
    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Select dates')));
      return;
    }
    setState(() => _isSaving = true);
    final user = _auth.currentUser!;
    final organizerUid = widget.event?.organizerUid ?? user.uid;

    ExhibitionEvent event;
    if (_isApproved) {
      final booths = _getBoothsFromGrid();
      if (booths.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add at least one booth')));
        setState(() => _isSaving = false);
        return;
      }
      event = ExhibitionEvent(
        id: widget.event!.id,
        organizerUid: organizerUid,
        name: _nameController.text.trim(),
        description: _descController.text.trim(),
        startDate: _startDate!,
        endDate: _endDate!,
        location: _locationController.text.trim(),
        status: widget.event!.status,
        gridRows: _gridRows,
        gridColumns: _gridColumns,
        booths: booths,
        preventAdjacentBooths: _preventAdjacent,
        isPublished: _isPublished,
        floorPlanImageUrl: _floorPlanImageUrl,
        category: _category,
        coverImageUrl: _coverImageUrl,
        approvalStatus: widget.event!.approvalStatus,
      );
    } else {
      event = ExhibitionEvent(
        id: widget.event?.id ?? '',
        organizerUid: organizerUid,
        name: _nameController.text.trim(),
        description: _descController.text.trim(),
        startDate: _startDate!,
        endDate: _endDate!,
        location: _locationController.text.trim(),
        status: widget.event?.status ?? 'Upcoming',
        gridRows: 0,
        gridColumns: 0,
        booths: [],
        preventAdjacentBooths: false,
        isPublished: false,
        floorPlanImageUrl: null,
        category: _category,
        coverImageUrl: _coverImageUrl,
        approvalStatus: widget.event?.approvalStatus ?? 'pending',
      );
    }
    await _firestore.saveEvent(event);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Changes saved')));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isAdmin = _currentUserRole == UserRole.admin;
    return WillPopScope(
      onWillPop: () async {
        if (_hasChanges) {
          final confirm = await showDialog<bool>(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('Unsaved Changes'),
              content: const Text('You have unsaved changes. Do you want to discard them?'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Discard')),
              ],
            ),
          );
          return confirm == true;
        }
        return true;
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.event == null
              ? 'Create Event'
              : (widget.event!.approvalStatus == 'pending' ? 'Edit Proposal' : 'Edit Event')),
        ),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Cover image picker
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
                        : const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [Icon(Icons.add_photo_alternate), Text('Cover Image')],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Event Name'),
                  onChanged: (_) => _markChanged(),
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descController,
                  decoration: const InputDecoration(labelText: 'Description'),
                  maxLines: 3,
                  onChanged: (_) => _markChanged(),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _locationController,
                  decoration: const InputDecoration(labelText: 'Location'),
                  onChanged: (_) => _markChanged(),
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                ListTile(
                  title: Text(_startDate == null ? 'Start Date' : DateFormat.yMMMd().format(_startDate!)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
                    );
                    if (date != null) {
                      setState(() => _startDate = date);
                      _markChanged();
                    }
                  },
                ),
                ListTile(
                  title: Text(_endDate == null ? 'End Date' : DateFormat.yMMMd().format(_endDate!)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      firstDate: _startDate ?? DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
                    );
                    if (date != null) {
                      setState(() => _endDate = date);
                      _markChanged();
                    }
                  },
                ),
                DropdownButtonFormField<String>(
                  value: _category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const ['General', 'Tech', 'Automotive', 'Art', 'Science']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    setState(() => _category = v!);
                    _markChanged();
                  },
                ),
                if (_isApproved) ...[
                  const SizedBox(height: 24),
                  // Floor plan image – display always, editable only by admin
                  const Text('Floor Plan', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: isAdmin ? _pickFloorPlanImage : null,
                    child: Container(
                      height: 150,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: _floorPlanImageUrl != null
                          ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(_floorPlanImageUrl!, fit: BoxFit.cover),
                      )
                          : Center(
                        child: isAdmin
                            ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [Icon(Icons.add_photo_alternate), Text('Upload Floor Plan')],
                        )
                            : const Text('No floor plan uploaded', style: TextStyle(color: Colors.grey)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Publicly visible:', style: TextStyle(fontSize: 16)),
                      Switch(
                        value: _isPublished,
                        onChanged: (val) {
                          setState(() => _isPublished = val);
                          _markChanged();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('Booth Management', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_boothsGenerated && _gridColumns > 0)
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: _gridColumns,
                        childAspectRatio: 1.2,
                        crossAxisSpacing: 4,
                        mainAxisSpacing: 4,
                      ),
                      itemCount: _gridRows * _gridColumns,
                      itemBuilder: (context, index) {
                        final row = index ~/ _gridColumns;
                        final col = index % _gridColumns;
                        final booth = _grid[row][col];
                        if (booth != null) {
                          return GestureDetector(
                            onTap: () => _editBooth(row, col),
                            child: Container(
                              decoration: BoxDecoration(
                                border: Border.all(color: booth.status == 'available' ? Colors.green : Colors.red),
                                borderRadius: BorderRadius.circular(4),
                                color: booth.status == 'available' ? Colors.green.shade50 : Colors.red.shade50,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(booth.label, style: const TextStyle(fontWeight: FontWeight.bold)),
                                  Text('RM${booth.price.toStringAsFixed(0)}'),
                                  Text(booth.size, style: const TextStyle(fontSize: 10)),
                                ],
                              ),
                            ),
                          );
                        } else {
                          return GestureDetector(
                            onTap: () => _addBooth(row, col),
                            child: Container(
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey),
                                borderRadius: BorderRadius.circular(4),
                                color: Colors.grey.shade100,
                              ),
                              child: const Center(child: Icon(Icons.add, color: Colors.grey)),
                            ),
                          );
                        }
                      },
                    )
                  else
                    const Text('No booths defined. Contact admin to set up the floor plan.',
                        style: TextStyle(color: Colors.grey)),
                ],
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _isSaving ? null : _saveEvent,
                  style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                  child: _isSaving ? const CircularProgressIndicator() : const Text('Save Changes'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}