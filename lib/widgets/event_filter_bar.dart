import 'package:flutter/material.dart';

class EventFilterBar extends StatefulWidget {
  final Function(String? status, String keyword) onFilterChanged;
  final String? initialStatus;
  const EventFilterBar({super.key, required this.onFilterChanged, this.initialStatus});

  @override
  State<EventFilterBar> createState() => _EventFilterBarState();
}

class _EventFilterBarState extends State<EventFilterBar> {
  String? _selectedStatus;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.initialStatus;
    _searchController.addListener(() {
      widget.onFilterChanged(_selectedStatus, _searchController.text);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search by name or location',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              FilterChip(
                label: const Text('All'),
                selected: _selectedStatus == null,
                onSelected: (_) => setState(() {
                  _selectedStatus = null;
                  widget.onFilterChanged(null, _searchController.text);
                }),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Upcoming'),
                selected: _selectedStatus == 'Upcoming',
                onSelected: (_) => setState(() {
                  _selectedStatus = 'Upcoming';
                  widget.onFilterChanged('Upcoming', _searchController.text);
                }),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Ongoing'),
                selected: _selectedStatus == 'Ongoing',
                onSelected: (_) => setState(() {
                  _selectedStatus = 'Ongoing';
                  widget.onFilterChanged('Ongoing', _searchController.text);
                }),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Completed'),
                selected: _selectedStatus == 'Completed',
                onSelected: (_) => setState(() {
                  _selectedStatus = 'Completed';
                  widget.onFilterChanged('Completed', _searchController.text);
                }),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
