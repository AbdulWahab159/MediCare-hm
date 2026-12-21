import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/hms_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/hms_widgets.dart';
import 'doctor_detail_screen.dart';

class DoctorsScreen extends StatefulWidget {
  const DoctorsScreen({super.key});

  @override
  State<DoctorsScreen> createState() => _DoctorsScreenState();
}

class _DoctorsScreenState extends State<DoctorsScreen> {
  String _searchQuery = '';
  String _selectedSpec = 'All';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HmsProvider>();
    final doctors = provider.doctors;
    final specializations = <String>{
      'All',
      ...doctors.map((doctor) => doctor.specialization),
    }.toList();
    final selectedSpec =
        specializations.contains(_selectedSpec) ? _selectedSpec : 'All';

    final query = _searchQuery.toLowerCase();
    final filtered = doctors.where((doctor) {
      final matchesSpec =
          selectedSpec == 'All' || doctor.specialization == selectedSpec;
      final matchesSearch = doctor.name.toLowerCase().contains(query) ||
          doctor.specialization.toLowerCase().contains(query);
      return matchesSpec && matchesSearch;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Doctors')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: const InputDecoration(
                hintText: 'Search doctor by name or specialization...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: specializations.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final specialization = specializations[index];
                final selected = specialization == selectedSpec;
                return FilterChip(
                  label: Text(specialization),
                  selected: selected,
                  selectedColor: AppColors.primarySoft,
                  checkmarkColor: AppColors.primaryDark,
                  onSelected: (_) =>
                      setState(() => _selectedSpec = specialization),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              onRefresh: provider.loadAll,
              child: filtered.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 120),
                        EmptyStateView(
                          icon: Icons.medical_services_outlined,
                          title: doctors.isEmpty
                              ? 'No Doctors Yet'
                              : 'No Doctors Found',
                          subtitle: doctors.isEmpty
                              ? 'Doctors who register will appear here.'
                              : 'Try clearing your search or specialization filter.',
                        ),
                      ],
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, index) {
                        final doctor = filtered[index];
                        return SoftCard(
                          onTap: () {
                            Navigator.of(context).push(
                              smoothRoute(DoctorDetailScreen(doctor: doctor)),
                            );
                          },
                          child: Row(
                            children: [
                              InitialsAvatar(name: doctor.name, radius: 26),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      doctor.name,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${doctor.specialization} • ${doctor.experienceYears} yrs exp',
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Fee: Rs. ${doctor.consultationFee.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.textMuted,
                              ),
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
}
