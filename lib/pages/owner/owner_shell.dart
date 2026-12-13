import 'package:flutter/material.dart';
import '../tenant/profile_screen.dart';
import 'owner_booking_list_screen.dart';
import 'owner_complaint_list_screen.dart';
import 'owner_dashboard_screen.dart';
import 'owner_payment_list_screen.dart';
import 'owner_property_list_screen.dart';

class OwnerShell extends StatefulWidget {
  final int initialIndex;
  const OwnerShell({super.key, this.initialIndex = 0});

  @override
  State<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends State<OwnerShell> {
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      OwnerDashboardScreen(onGoToTab: (i) => setState(() => _index = i)),
      const OwnerPropertyListScreen(),
      const OwnerBookingListScreen(),
      const OwnerPaymentListScreen(),
      const OwnerComplaintListScreen(),
      const ProfileScreen(isOwner: true),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        height: 68,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Beranda'),
          NavigationDestination(
              icon: Icon(Icons.apartment_outlined),
              selectedIcon: Icon(Icons.apartment),
              label: 'Properti'),
          NavigationDestination(
              icon: Icon(Icons.event_note_outlined),
              selectedIcon: Icon(Icons.event_note),
              label: 'Booking'),
          NavigationDestination(
              icon: Icon(Icons.payments_outlined),
              selectedIcon: Icon(Icons.payments),
              label: 'Bayar'),
          NavigationDestination(
              icon: Icon(Icons.support_agent_outlined),
              selectedIcon: Icon(Icons.support_agent),
              label: 'Keluhan'),
          NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profil'),
        ],
      ),
    );
  }
}