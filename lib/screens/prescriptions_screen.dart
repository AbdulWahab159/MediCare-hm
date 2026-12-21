import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/hms_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/hms_widgets.dart';

class PrescriptionsScreen extends StatelessWidget {
  const PrescriptionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HmsProvider>();
    final prescriptions = provider.visiblePrescriptions;

    return Scaffold(
      appBar: AppBar(title: const Text('Prescriptions')),
      body: RefreshIndicator(
        onRefresh: provider.loadAll,
        child: prescriptions.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 120),
                  EmptyStateView(
                    icon: Icons.medication_outlined,
                    title: 'No Prescriptions Yet',
                    subtitle:
                        'Prescriptions issued by doctors will appear here.',
                  ),
                ],
              )
            : ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                itemCount: prescriptions.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, index) {
                  final prescription = prescriptions[index];
                  final doctor = provider.getDoctorById(prescription.doctorId);
                  final patient =
                      provider.getPatientById(prescription.patientId);

                  return SoftCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.medication_rounded,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    prescription.diagnosis,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'Patient: ${patient?.name ?? ''} • ${doctor?.name ?? ''}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              formatDate(prescription.date),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 20),
                        const Text(
                          'Medications',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          prescription.medications,
                          style: const TextStyle(height: 1.4),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Instructions',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          prescription.instructions,
                          style: const TextStyle(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
