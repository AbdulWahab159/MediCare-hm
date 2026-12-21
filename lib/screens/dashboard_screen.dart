import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/appointment.dart';
import '../models/bill.dart';
import '../models/user_role.dart';
import '../providers/hms_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/hms_widgets.dart';
import 'book_appointment_screen.dart';
import 'prescriptions_screen.dart';
import 'profile_screen.dart';

class DashboardScreen extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;

  const DashboardScreen({super.key, required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HmsProvider>();
    final role = provider.currentRole ?? UserRole.patient;
    final appts = provider.visibleAppointments;
    final pendingCount =
        appts.where((a) => a.status == AppointmentStatus.pending).length;
    final completedCount =
        appts.where((a) => a.status == AppointmentStatus.completed).length;
    final unpaidBills =
        provider.visibleBills.where((b) => b.status == BillStatus.unpaid).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('MediCare HMS'),
        actions: [
          IconButton(
            tooltip: 'Profile & Logout',
            onPressed: () {
              Navigator.of(context).push(smoothRoute(const ProfileScreen()));
            },
            icon: InitialsAvatar(name: provider.currentUserName, radius: 18),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusBadge(
                        label: '${role.label} Portal',
                        color: AppColors.primaryDark,
                        backgroundColor: Colors.white,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Welcome, ${provider.currentUserName}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        role == UserRole.admin
                            ? 'Manage doctors, patients, appointments & billing.'
                            : role == UserRole.doctor
                                ? 'Review your schedule and issue prescriptions.'
                                : 'Book appointments, view prescriptions & bills.',
                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(Icons.health_and_safety_rounded,
                    color: Colors.white24, size: 56),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Overview',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.0, // was 1.2, which made the cards too short
            children: _buildSummaryCards(
              context,
              role,
              provider,
              pendingCount,
              completedCount,
              unpaidBills,
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _buildQuickActions(context, role),
          ),
          const SizedBox(height: 22),
          const Text(
            'Upcoming / Recent Appointments',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 10),
          if (appts.isEmpty)
            const SoftCard(
              child: Text(
                'No appointments found.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else
            ...appts.take(3).map((appt) {
              final doc = provider.getDoctorById(appt.doctorId);
              final pat = provider.getPatientById(appt.patientId);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SoftCard(
                  onTap: () => onNavigateTab(role == UserRole.doctor ? 1 : role == UserRole.admin ? 3 : 2),
                  child: Row(
                    children: [
                      InitialsAvatar(
                        name: role == UserRole.doctor
                            ? (pat?.name ?? 'Patient')
                            : (doc?.name ?? 'Doctor'),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              role == UserRole.doctor
                                  ? (pat?.name ?? 'Patient')
                                  : (doc?.name ?? 'Doctor'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${formatDate(appt.date)} • ${appt.timeSlot}',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _statusBadge(appt.status),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  List<Widget> _buildSummaryCards(
    BuildContext context,
    UserRole role,
    HmsProvider provider,
    int pendingCount,
    int completedCount,
    int unpaidBills,
  ) {
    if (role == UserRole.admin) {
      return [
        SummaryCard(
          title: 'Total Doctors',
          value: '${provider.doctors.length}',
          icon: Icons.medical_services_rounded,
          onTap: () => onNavigateTab(1),
        ),
        SummaryCard(
          title: 'Total Patients',
          value: '${provider.patients.length}',
          icon: Icons.people_rounded,
          onTap: () => onNavigateTab(2),
        ),
        SummaryCard(
          title: 'Pending Appts',
          value: '$pendingCount',
          icon: Icons.schedule_rounded,
          accentColor: AppColors.warning,
          onTap: () => onNavigateTab(3),
        ),
        SummaryCard(
          title: 'Unpaid Bills',
          value: '$unpaidBills',
          icon: Icons.receipt_long_rounded,
          accentColor: AppColors.coralAlert,
          onTap: () => onNavigateTab(4),
        ),
      ];
    }

    if (role == UserRole.doctor) {
      return [
        SummaryCard(
          title: 'Pending Visits',
          value: '$pendingCount',
          icon: Icons.pending_actions_rounded,
          accentColor: AppColors.warning,
          onTap: () => onNavigateTab(1),
        ),
        SummaryCard(
          title: 'Completed',
          value: '$completedCount',
          icon: Icons.check_circle_rounded,
          onTap: () => onNavigateTab(1),
        ),
        SummaryCard(
          title: 'Prescriptions',
          value: '${provider.visiblePrescriptions.length}',
          icon: Icons.medication_rounded,
          onTap: () => onNavigateTab(3),
        ),
        SummaryCard(
          title: 'Patients Directory',
          value: '${provider.patients.length}',
          icon: Icons.people_rounded,
          onTap: () => onNavigateTab(2),
        ),
      ];
    }

    return [
      SummaryCard(
        title: 'Pending Appts',
        value: '$pendingCount',
        icon: Icons.calendar_today_rounded,
        accentColor: AppColors.warning,
        onTap: () => onNavigateTab(2),
      ),
      SummaryCard(
        title: 'Completed Visits',
        value: '$completedCount',
        icon: Icons.verified_rounded,
        onTap: () => onNavigateTab(2),
      ),
      SummaryCard(
        title: 'Prescriptions',
        value: '${provider.visiblePrescriptions.length}',
        icon: Icons.medication_rounded,
        onTap: () => onNavigateTab(3),
      ),
      SummaryCard(
        title: 'Unpaid Bills',
        value: '$unpaidBills',
        icon: Icons.payments_rounded,
        accentColor: AppColors.coralAlert,
        onTap: () => onNavigateTab(4),
      ),
    ];
  }

  List<Widget> _buildQuickActions(BuildContext context, UserRole role) {
    if (role == UserRole.admin) {
      return [
        _actionChip(Icons.medical_services, 'Manage Doctors', () => onNavigateTab(1)),
        _actionChip(Icons.person_add, 'Manage Patients', () => onNavigateTab(2)),
        _actionChip(Icons.medication, 'All Prescriptions', () {
          Navigator.of(context).push(smoothRoute(const PrescriptionsScreen()));
        }),
        _actionChip(Icons.receipt_long, 'View Billing', () => onNavigateTab(4)),
      ];
    }
    if (role == UserRole.doctor) {
      return [
        _actionChip(Icons.calendar_month, 'My Appointments', () => onNavigateTab(1)),
        _actionChip(Icons.medication, 'Add / View Rx', () => onNavigateTab(3)),
        _actionChip(Icons.people, 'Patient Records', () => onNavigateTab(2)),
      ];
    }
    return [
      _actionChip(Icons.add_circle_outline, 'Book Appointment', () {
        Navigator.of(context).push(smoothRoute(const BookAppointmentScreen()));
      }),
      _actionChip(Icons.search, 'Find Doctors', () => onNavigateTab(1)),
      _actionChip(Icons.medication, 'My Prescriptions', () => onNavigateTab(3)),
      _actionChip(Icons.receipt_long, 'Pay Bills', () => onNavigateTab(4)),
    ];
  }

  Widget _actionChip(IconData icon, String label, VoidCallback onTap) {
    return ActionChip(
      avatar: Icon(icon, size: 18, color: AppColors.primary),
      label: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark),
      ),
      backgroundColor: AppColors.surfaceSoft,
      side: const BorderSide(color: AppColors.border),
      onPressed: onTap,
    );
  }

  Widget _statusBadge(AppointmentStatus status) {
    switch (status) {
      case AppointmentStatus.pending:
        return const StatusBadge(
          label: 'Pending',
          color: AppColors.warning,
          backgroundColor: AppColors.warningSoft,
        );
      case AppointmentStatus.completed:
        return const StatusBadge(
          label: 'Completed',
          color: AppColors.primaryDark,
          backgroundColor: AppColors.primarySoft,
        );
      case AppointmentStatus.cancelled:
        return const StatusBadge(
          label: 'Cancelled',
          color: AppColors.coralAlert,
          backgroundColor: AppColors.coralSoft,
        );
    }
  }
}