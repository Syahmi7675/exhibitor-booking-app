import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/event.dart';
import '../../models/booth.dart';
import '../../models/add_on_item.dart';
import '../../models/booth_application.dart';
import '../../services/application_service.dart';
import '../../services/auth_service.dart';
import 'exhibitor_main_screen.dart';

class BoothApplicationFormScreen extends StatefulWidget {
  final ExhibitionEvent event;
  final Booth selectedBooth;

  const BoothApplicationFormScreen({
    super.key,
    required this.event,
    required this.selectedBooth,
  });

  @override
  State<BoothApplicationFormScreen> createState() => _BoothApplicationFormScreenState();
}

class _BoothApplicationFormScreenState extends State<BoothApplicationFormScreen> {
  final ApplicationService _appService = ApplicationService();
  final AuthService _authService = AuthService();
  int _currentStep = 0;
  bool _isSubmitting = false;

  // Step 1: Contact Person Details
  final _contactNameController = TextEditingController();
  final _contactEmailController = TextEditingController();
  final _contactPhoneController = TextEditingController();
  final _contactDesignationController = TextEditingController();

  // Step 2: Company Details
  final _companyNameController = TextEditingController();
  final _companyDescController = TextEditingController();
  final _exhibitProfileController = TextEditingController();
  List<AddOnItem> _selectedAddOns = [];

  @override
  void initState() {
    super.initState();
    // Check if event is still active
    if (!widget.event.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This event is no longer active')),
        );
        Navigator.pop(context);
      });
    }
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

  bool _isStep1Valid() {
    return _contactNameController.text.trim().isNotEmpty &&
        _contactEmailController.text.trim().isNotEmpty &&
        _contactEmailController.text.contains('@') &&
        _contactPhoneController.text.trim().isNotEmpty &&
        _contactDesignationController.text.trim().isNotEmpty;
  }

  bool _isStep2Valid() {
    return _companyNameController.text.trim().isNotEmpty &&
        _companyDescController.text.trim().isNotEmpty &&
        _exhibitProfileController.text.trim().isNotEmpty;
  }

  Future<void> _submitApplication() async {
    setState(() => _isSubmitting = true);
    final user = _authService.currentUser!;
    final application = BoothApplication(
      id: '',
      eventId: widget.event.id,
      exhibitorUid: user.uid,
      companyName: _companyNameController.text.trim(),
      companyDescription: _companyDescController.text.trim(),
      exhibitProfile: _exhibitProfileController.text.trim(),
      selectedBoothIds: [widget.selectedBooth.label],
      boothPrice: widget.selectedBooth.price,
      boothSize: widget.selectedBooth.size,
      selectedAddOns: _selectedAddOns,
      status: ApplicationStatus.pending,
      submittedAt: DateTime.now(),
      contactName: _contactNameController.text.trim(),
      contactEmail: _contactEmailController.text.trim(),
      contactPhone: _contactPhoneController.text.trim(),
      contactDesignation: _contactDesignationController.text.trim(),
    );
    try {
      await _appService.submitApplication(application);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Application submitted for review!')),
        );
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const ExhibitorMainScreen()),
              (route) => false,
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _nextStep() {
    if (_currentStep == 0 && !_isStep1Valid()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all contact details')),
      );
      return;
    }
    if (_currentStep == 1 && !_isStep2Valid()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all company details')),
      );
      return;
    }
    setState(() {
      if (_currentStep < 2) _currentStep++;
    });
  }

  void _prevStep() {
    setState(() {
      if (_currentStep > 0) _currentStep--;
    });
  }

  @override
  Widget build(BuildContext context) {
    // If event is inactive, show a message instead of the form
    if (!widget.event.isActive) {
      return Scaffold(
        appBar: AppBar(title: const Text('Booth Application')),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.block, size: 64, color: Colors.red),
              SizedBox(height: 16),
              Text('This event is no longer active.'),
              SizedBox(height: 8),
              Text('You cannot apply for a booth.'),
            ],
          ),
        ),
      );
    }

    final dateFormat = DateFormat('dd MMM yyyy');
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Booth Application Form'),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: Column(
        children: [
          // Event info header
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.blue.shade50,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.event.name,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  '${dateFormat.format(widget.event.startDate)} - ${dateFormat.format(widget.event.endDate)}',
                  style: const TextStyle(fontSize: 14, color: Colors.grey),
                ),
              ],
            ),
          ),
          // Stepper
          Expanded(
            child: Theme(
              data: Theme.of(context).copyWith(
                colorScheme: ColorScheme.light(primary: Colors.blue),
              ),
              child: Stepper(
                currentStep: _currentStep,
                onStepContinue: _nextStep,
                onStepCancel: _prevStep,
                controlsBuilder: (context, details) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Row(
                      children: [
                        ElevatedButton(
                          onPressed: details.onStepContinue,
                          child: Text(_currentStep == 2 ? 'Submit' : 'Next'),
                        ),
                        const SizedBox(width: 12),
                        if (_currentStep > 0)
                          TextButton(
                            onPressed: details.onStepCancel,
                            child: const Text('Back'),
                          ),
                      ],
                    ),
                  );
                },
                steps: [
                  Step(
                    title: const Text('Application Detail'),
                    content: _buildStep1(),
                    isActive: _currentStep == 0,
                    state: _currentStep > 0 ? StepState.complete : StepState.indexed,
                  ),
                  Step(
                    title: const Text('Company Detail'),
                    content: _buildStep2(),
                    isActive: _currentStep == 1,
                    state: _currentStep > 1 ? StepState.complete : StepState.indexed,
                  ),
                  Step(
                    title: const Text('Review & Submit'),
                    content: _buildStep3(),
                    isActive: _currentStep == 2,
                    state: StepState.indexed,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep1() {
    final zone = widget.selectedBooth.label[0];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.blue.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      widget.selectedBooth.label,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Booth ${widget.selectedBooth.label}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text('Price: RM ${widget.selectedBooth.price.toStringAsFixed(0)}'),
                      Text('Size: ${widget.selectedBooth.size}'),
                      Text('Zone: $zone'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Contact Person Detail',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _contactNameController,
          decoration: const InputDecoration(
            labelText: 'Full Name',
            hintText: 'Enter Full Name',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _contactEmailController,
          decoration: const InputDecoration(
            labelText: 'Email Address',
            hintText: 'Enter Email Address',
            border: OutlineInputBorder(),
          ),
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _contactPhoneController,
          decoration: const InputDecoration(
            labelText: 'Phone Number',
            hintText: '+60',
            border: OutlineInputBorder(),
          ),
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _contactDesignationController,
          decoration: const InputDecoration(
            labelText: 'Designation',
            hintText: 'Enter Your Designation',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _companyNameController,
          decoration: const InputDecoration(
            labelText: 'Company Name',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _companyDescController,
          decoration: const InputDecoration(
            labelText: 'Company Description',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _exhibitProfileController,
          decoration: const InputDecoration(
            labelText: 'Exhibit Profile (what you will showcase)',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        const SizedBox(height: 16),
        const Text(
          'Additional Information',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text('Note & Special Request', style: TextStyle(fontWeight: FontWeight.w500)),
        TextField(
          decoration: const InputDecoration(
            hintText: 'Enter any special request here',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
        const SizedBox(height: 16),
        const Text('Add-ons', style: TextStyle(fontWeight: FontWeight.bold)),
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
        }),
      ],
    );
  }

  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Review your application', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Booth Details', style: TextStyle(fontWeight: FontWeight.bold)),
                const Divider(),
                Text('Booth: ${widget.selectedBooth.label}'),
                Text('Price: RM ${widget.selectedBooth.price.toStringAsFixed(0)}'),
                Text('Size: ${widget.selectedBooth.size}'),
                const SizedBox(height: 8),
                const Text('Contact Person', style: TextStyle(fontWeight: FontWeight.bold)),
                const Divider(),
                Text('Name: ${_contactNameController.text}'),
                Text('Email: ${_contactEmailController.text}'),
                Text('Phone: ${_contactPhoneController.text}'),
                Text('Designation: ${_contactDesignationController.text}'),
                const SizedBox(height: 8),
                const Text('Company Information', style: TextStyle(fontWeight: FontWeight.bold)),
                const Divider(),
                Text('Company: ${_companyNameController.text}'),
                Text('Description: ${_companyDescController.text}'),
                Text('Exhibit: ${_exhibitProfileController.text}'),
                const SizedBox(height: 8),
                if (_selectedAddOns.isNotEmpty) ...[
                  const Text('Add-ons', style: TextStyle(fontWeight: FontWeight.bold)),
                  const Divider(),
                  ..._selectedAddOns.map((a) => Text('• ${a.name} - RM${a.price}')),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        if (_isSubmitting)
          const Center(child: CircularProgressIndicator())
        else
          ElevatedButton(
            onPressed: _submitApplication,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Submit Application'),
          ),
      ],
    );
  }
}