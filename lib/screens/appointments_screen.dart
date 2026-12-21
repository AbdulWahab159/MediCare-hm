import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/appointment.dart';
import '../models/prescription.dart';
import '../models/user_role.dart';
import '../providers/hms_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/hms_widgets.dart';
import 'book_appointment_screen.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  AppointmentStatus? _filterStatus;

  void _showAddPrescriptionDialog(Appointment appt, String patientName) {
    final formKey = GlobalKey<FormState>();
    final diagnosisCtrl = TextEditingController();
    final medsCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final provider = context.read<HmsProvider>();
    final messenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (ctx) {
        var saving = false;
        return StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            title: Text('Prescription for $patientName'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: diagnosisCtrl,
                      decoration: const InputDecoration(labelText: 'Diagnosis'),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: medsCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                          labelText: 'Medications & Dosage'),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: notesCtrl,
                      maxLines: 2,
                      decoration:
                          const InputDecoration(labelText: 'Instructions'),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setDialogState(() => saving = true);
                        try {
                          await provider.addPrescription(
                            Prescription(
                              appointmentId: appt.id,
                              doctorId: appt.doctorId,
                              patientId: appt.patientId,
                              date: DateTime.now(),
                              diagnosis: diagnosisCtrl.text.trim(),
                              medications: medsCtrl.text.trim(),
                              instructions: notesCtrl.text.trim().isEmpty
                                  ? 'Follow prescribed schedule.'
                                  : notesCtrl.text.trim(),
                            ),
                          );
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Prescription added & appointment completed.',
                              ),
                              backgroundColor: AppColors.primary,
                            ),
                          );
                        } catch (error) {
                          if (!ctx.mounted) return;
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(hmsErrorMessage(error)),
                              backgroundColor: AppColors.coralAlert,
                            ),
                          );
                        } finally {
                          if (ctx.mounted) {
                            setDialogState(() => saving = false);
                          }
                        }
                      },
                child: const Text('Save Rx'),
              ),
            ],
          ),
        );
      },
    ).whenComplete(() {
      diagnosisCtrl.dispose();
      medsCtrl.dispose();
      notesCtrl.dispose();
    });
  }

  Future<void> _updateAppointment(
    Future<void> Function(HmsProvider) update,
  ) async {
    try {
      await update(context.read<HmsProvider>());
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(hmsErrorMessage(error)),
          backgroundColor: AppColors.coralAlert,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HmsProvider>();
    final role = provider.currentRole ?? UserRole.patient;
    final appointments = provider.visibleAppointments.where((a) {
      return _filterStatus == null || a.status == _filterStatus;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Appointments')),
      floatingActionButton: role != UserRole.doctor
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: () {
                Navigator.of(context)
                    .push(smoothRoute(const BookAppointmentScreen()));
              },
              icon: const Icon(Icons.add),
              label: const Text('Book'),
            )
          : null,
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: const Text('All'),
                    selected: _filterStatus == null,
                    selectedColor: AppColors.primarySoft,
                    onSelected: (_) => setState(() => _filterStatus = null),
                  ),
                ),
                ...AppointmentStatus.values.map((status) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(status.label),
                      selected: _filterStatus == status,
                      selectedColor: AppColors.primarySoft,
                      onSelected: (_) => setState(() => _filterStatus = status),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              onRefresh: provider.loadAll,
              child: appointments.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 120),
                        EmptyStateView(
                          icon: Icons.event_busy_rounded,
                          title: 'No Appointments',
                          subtitle:
                              'No appointments match the selected filter.',
                        ),
                      ],
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                      itemCount: appointments.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, index) {
                        final appt = appointments[index];
                        final doctor = provider.getDoctorById(appt.doctorId);
                        final patient = provider.getPatientById(appt.patientId);

                        return SoftCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  InitialsAvatar(
                                    name: role == UserRole.doctor
                                        ? (patient?.name ?? 'Patient')
                                        : (doctor?.name ?? 'Doctor'),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          role == UserRole.doctor
                                              ? (patient?.name ?? 'Patient')
                                              : (doctor?.name ?? 'Doctor'),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                          ),
                                        ),
                                        Text(
                                          role == UserRole.admin
                                              ? 'Patient: ${patient?.name ?? ''} • ${doctor?.specialization ?? ''}'
                                              : (doctor?.specialization ?? ''),
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  _statusChip(appt.status),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                appt.reason,
                                style: const TextStyle(
                                    fontSize: 14, color: AppColors.textDark),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(Icons.calendar_today_outlined,
                                      size: 15, color: AppColors.primary),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${formatDate(appt.date)} • ${appt.timeSlot}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                              if (appt.status == AppointmentStatus.pending) ...[
                                const Divider(height: 20),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    if (role == UserRole.doctor) ...[
                                      ElevatedButton.icon(
                                        onPressed: () => _updateAppointment(
                                          (current) => current
                                              .completeAppointment(appt.id),
                                        ),
                                        icon: const Icon(Icons.check, size: 18),
                                        label: const Text('Mark Completed'),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: () =>
                                            _showAddPrescriptionDialog(
                                          appt,
                                          patient?.name ?? 'Patient',
                                        ),
                                        icon: const Icon(
                                            Icons.medication_outlined,
                                            size: 18),
                                        label: const Text('Add Rx'),
                                      ),
                                    ],
                                    if (role != UserRole.doctor)
                                      OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppColors.coralAlert,
                                          side: const BorderSide(
                                              color: AppColors.coralAlert),
                                        ),
                                        onPressed: () => _updateAppointment(
                                          (current) => current
                                              .cancelAppointment(appt.id),
                                        ),
                                        icon: const Icon(Icons.close, size: 18),
                                        label: const Text('Cancel Appointment'),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusChip(AppointmentStatus status) {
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
