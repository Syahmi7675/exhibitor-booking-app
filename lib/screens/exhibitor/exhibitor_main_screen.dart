import 'package:flutter/material.dart';
import 'exhibitor_event_list_screen.dart';
import 'my_applications_screen.dart';

class ExhibitorMainScreen extends StatefulWidget {
  const ExhibitorMainScreen({super.key});

  @override
  State<ExhibitorMainScreen> createState() => _ExhibitorMainScreenState();
}

class _ExhibitorMainScreenState extends State<ExhibitorMainScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    ExhibitorEventListScreen(),
    MyApplicationsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.book_online), label: 'My Bookings'),
        ],
      ),
    );
  }
}