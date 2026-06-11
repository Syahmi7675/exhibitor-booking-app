import 'package:flutter/material.dart';
import '../../models/booth_application.dart';
import '../../models/add_on_item.dart';
import '../../services/application_service.dart';

class EditApplicationScreen extends StatefulWidget {
  final BoothApplication application;
  const EditApplicationScreen({super.key, required this.application});

  @override
  State<EditApplicationScreen> createState() => _EditApplicationScreenState();
}

class _EditApplicationScreenState extends State<EditApplicationScreen> {
  final ApplicationService _appService = ApplicationService();
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;

  late TextEditingController _contactNameController;
  late TextEditingController _contactEmailController;
  late TextEditingController _contactPhoneController;
  late TextEditingController _contactDesignationController;
  late TextEditingController _companyNameController;
  late TextEditingController _companyDescController;
  late TextEditingController _exhibitProfileController;
  List<AddOnItem> _selectedAddOns = [];

  @override
  void initState() {
    super.initState();
    _contactNameController = TextEditingController(text: widget.application.contactName);
    _contactEmailController = TextEditingController(text: widget.application.contactEmail);
    _contactPhoneController = TextEditingController(text: widget.application.contactPhone);
    _contactDesignationController = TextEditingController(text: widget.application.contactDesignation);
    _companyNameController = TextEditingController(text: widget.application.companyName);
    _companyDescController = TextEditingController(text: widget.application.companyDescription);
    _exhibitProfileController = TextEditingController(text: widget.application.exhibitProfile);
    _selectedAddOns = List.from(widget.application.selectedAddOns);
  }

  @override
  void dispose() {
    _contactNameController.dispose();
    _contactEmailController.dispose();
    _contactPhoneController.dispose();
    _contactDesignationController.dispose();
    _companyNameController.dispose();
    _companyDescController.dispose();
    _exhibitProfileController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final updatedApp = BoothApplication(
      id: widget.application.id,
      eventId: widget.application.eventId,
      exhibitorUid: widget.application.exhibitorUid,
      companyName: _companyNameController.text.trim(),
      companyDescription: _companyDescController.text.trim(),
      exhibitProfile: _exhibitProfileController.text.trim(),
      selectedBoothIds: widget.application.selectedBoothIds,
      boothPrice: widget.application.boothPrice,
      boothSize: widget.application.boothSize,
      selectedAddOns: _selectedAddOns,
      status: widget.application.status,
      submittedAt: widget.application.submittedAt,
      contactName: _contactNameController.text.trim(),
      contactEmail: _contactEmailController.text.trim(),
      contactPhone: _contactPhoneController.text.trim(),
      contactDesignation: _contactDesignationController.text.trim(),
    );
    try {
      await _appService.updateApplication(updatedApp);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Application updated')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Application'),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Read-only booth info
              const Text('Booth Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Booth: ${widget.application.selectedBoothIds.join(', ')}'),
                      Text('Price: RM ${widget.application.boothPrice.toStringAsFixed(0)}'),
                      Text('Size: ${widget.application.boothSize}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Editable contact person
              const Text('Contact Person', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _contactNameController,
                decoration: const InputDecoration(labelText: 'Full Name'),
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _contactEmailController,
                decoration: const InputDecoration(labelText: 'Email Address'),
                keyboardType: TextInputType.emailAddress,
                validator: (v) => v!.isEmpty || !v.contains('@') ? 'Valid email required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _contactPhoneController,
                decoration: const InputDecoration(labelText: 'Phone Number'),
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _contactDesignationController,
                decoration: const InputDecoration(labelText: 'Designation'),
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 24),

              // Editable company info
              const Text('Company Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _companyNameController,
                decoration: const InputDecoration(labelText: 'Company Name'),
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _companyDescController,
                decoration: const InputDecoration(labelText: 'Company Description'),
                maxLines: 3,
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _exhibitProfileController,
                decoration: const InputDecoration(labelText: 'Exhibit Profile'),
                maxLines: 3,
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 24),

              // Add-ons
              const Text('Add-ons', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...getDefaultAddOns().map((addon) {
                final isSelected = _selectedAddOns.any((a) => a.id == addon.id);
                return CheckboxListTile(
                  title: Text('${addon.name} - RM${addon.price}'),
                  subtitle: Text(addon.description),
                  value: isSelected,
                  onChanged: (checked) {
                    setState(() {
                      if (checked == true) {
                        _selectedAddOns.add(addon);
                      } else {
                        _selectedAddOns.removeWhere((a) => a.id == addon.id);
                      }
                    });
                  },
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                );
              }).toList(),
              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: _isSaving ? null : _saveChanges,
                style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                child: _isSaving ? const CircularProgressIndicator() : const Text('Save Changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}