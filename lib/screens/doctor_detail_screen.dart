import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/doctor.dart';
import '../models/user_role.dart';
import '../providers/hms_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/hms_widgets.dart';
import 'book_appointment_screen.dart';

class DoctorDetailScreen extends StatelessWidget {
  final Doctor doctor;

  const DoctorDetailScreen({super.key, required this.doctor});

  @override
  Widget build(BuildContext context) {
    final role = context.watch<HmsProvider>().currentRole;

    return Scaffold(
      appBar: AppBar(title: const Text('Doctor Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SoftCard(
            child: Column(
              children: [
                InitialsAvatar(name: doctor.name, radius: 36),
                const SizedBox(height: 12),
                Text(
                  doctor.name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                StatusBadge(
                  label: doctor.specialization,
                  color: AppColors.primaryDark,
                  backgroundColor: AppColors.primarySoft,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _metric('Experience', '${doctor.experienceYears} Years'),
                    _metric('Fee', 'Rs. ${doctor.consultationFee.toStringAsFixed(0)}'),
                    _metric('Slots', '${doctor.availableSlots.length}/day'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'About Doctor',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  doctor.bio,
                  style: const TextStyle(color: AppColors.textMuted, height: 1.45),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.phone_outlined, size: 18, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text(doctor.phone, style: const TextStyle(fontWeight: FontWeight.w500)),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.email_outlined, size: 18, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(doctor.email,
                          style: const TextStyle(fontWeight: FontWeight.w500)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Available Time Slots',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: doctor.availableSlots
                      .map(
                        (slot) => Chip(
                          avatar: const Icon(Icons.access_time,
                              size: 16, color: AppColors.primary),
                          label: Text(slot),
                          backgroundColor: AppColors.surfaceSoft,
                          side: const BorderSide(color: AppColors.border),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (role != UserRole.doctor)
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  smoothRoute(BookAppointmentScreen(initialDoctor: doctor)),
                );
              },
              icon: const Icon(Icons.calendar_month_rounded),
              label: const Text('Book Appointment'),
            ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
      ],
    );
  }
}
