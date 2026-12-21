import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/user_role.dart';
import '../providers/hms_provider.dart';
import 'appointments_screen.dart';
import 'billing_screen.dart';
import 'dashboard_screen.dart';
import 'doctors_screen.dart';
import 'patients_screen.dart';
import 'prescriptions_screen.dart';
import 'profile_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  void _switchTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final role = context.watch<HmsProvider>().currentRole ?? UserRole.patient;

    late final List<Widget> pages;
    late final List<NavigationDestination> destinations;

    switch (role) {
      case UserRole.admin:
        pages = [
          DashboardScreen(onNavigateTab: _switchTab),
          const DoctorsScreen(),
          const PatientsScreen(),
          const AppointmentsScreen(),
          const BillingScreen(),
        ];
        destinations = const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.medical_services_outlined), selectedIcon: Icon(Icons.medical_services), label: 'Doctors'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Patients'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Appts'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Billing'),
        ];
        break;
      case UserRole.doctor:
        pages = [
          DashboardScreen(onNavigateTab: _switchTab),
          const AppointmentsScreen(),
          const PatientsScreen(),
          const PrescriptionsScreen(),
          const ProfileScreen(),
        ];
        destinations = const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Appts'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Patients'),
          NavigationDestination(icon: Icon(Icons.medication_outlined), selectedIcon: Icon(Icons.medication), label: 'Rx'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ];
        break;
      case UserRole.patient:
        pages = [
          DashboardScreen(onNavigateTab: _switchTab),
          const DoctorsScreen(),
          const AppointmentsScreen(),
          const PrescriptionsScreen(),
          const BillingScreen(),
        ];
        destinations = const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.medical_services_outlined), selectedIcon: Icon(Icons.medical_services), label: 'Doctors'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Appts'),
          NavigationDestination(icon: Icon(Icons.medication_outlined), selectedIcon: Icon(Icons.medication), label: 'Rx'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Billing'),
        ];
        break;
    }

    final safeIndex = _currentIndex.clamp(0, pages.length - 1);

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: KeyedSubtree(
          key: ValueKey('${role.name}_$safeIndex'),
          child: pages[safeIndex],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: _switchTab,
        destinations: destinations,
      ),
    );
  }
}
