import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/doctor.dart';
import '../models/user_role.dart';
import '../providers/hms_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/hms_widgets.dart';

class BookAppointmentScreen extends StatefulWidget {
  final Doctor? initialDoctor;

  const BookAppointmentScreen({super.key, this.initialDoctor});

  @override
  State<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();

  String? _selectedDoctorId;
  String? _selectedPatientId;
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  String? _selectedSlot;
  final Set<String> _bookedSlots = {};
  bool _isLoadingDoctors = true;
  bool _isLoadingSlots = false;
  bool _isBooking = false;
  String? _slotsError;
  String? _doctorLoadError;
  int _slotRequestId = 0;

  @override
  void initState() {
    super.initState();
    final provider = context.read<HmsProvider>();
    _selectedDoctorId = widget.initialDoctor?.id;
    _selectedPatientId = provider.currentPatientId;
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepareBookingData());
  }

  Future<void> _prepareBookingData() async {
    if (!mounted) return;
    final provider = context.read<HmsProvider>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _isLoadingDoctors = true;
      _doctorLoadError = null;
    });
    try {
      if (provider.doctors.isEmpty) await provider.loadAll();
    } catch (error) {
      final message = hmsErrorMessage(error);
      debugPrint('Loading doctors failed: $message');
      if (!mounted) return;
      setState(() {
        _isLoadingDoctors = false;
        _doctorLoadError = message;
      });
      messenger.showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.coralAlert,
        ),
      );
      return;
    }

    if (!mounted) return;
    final doctors = provider.doctors;
    final requestedDoctorId = widget.initialDoctor?.id;
    final doctorId = doctors.any((doctor) => doctor.id == requestedDoctorId)
        ? requestedDoctorId
        : doctors.isEmpty
            ? null
            : doctors.first.id;
    final patients = provider.patients;
    final patientId = provider.currentRole == UserRole.admin
        ? (patients.any((patient) => patient.id == _selectedPatientId)
            ? _selectedPatientId
            : patients.isEmpty
                ? null
                : patients.first.id)
        : provider.currentPatientId;

    setState(() {
      _selectedDoctorId = doctorId;
      _selectedPatientId = patientId;
      _isLoadingDoctors = false;
      _doctorLoadError = null;
    });
    if (doctorId != null) await _loadBookedSlots();
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _selectedSlot = null;
      });
      _loadBookedSlots();
    }
  }

  Future<void> _loadBookedSlots() async {
    if (!mounted) return;
    final doctorId = _selectedDoctorId;
    final selectedDate = _selectedDate;
    final requestId = ++_slotRequestId;
    final messenger = ScaffoldMessenger.of(context);
    if (doctorId == null) {
      setState(() {
        _bookedSlots.clear();
        _slotsError = null;
        _isLoadingSlots = false;
      });
      return;
    }

    setState(() {
      _isLoadingSlots = true;
      _slotsError = null;
      _bookedSlots.clear();
    });
    try {
      final result = await Supabase.instance.client.rpc(
        'booked_slots',
        params: {
          'p_doctor': doctorId,
          'p_date': _dateString(selectedDate),
        },
      );
      if (!mounted || requestId != _slotRequestId) return;
      setState(() {
        _bookedSlots.addAll(List<String>.from(result as List));
        _isLoadingSlots = false;
      });
    } catch (error) {
      if (!mounted || requestId != _slotRequestId) return;
      final message = hmsErrorMessage(error);
      debugPrint('Loading booked slots failed: $message');
      setState(() {
        _slotsError = message;
        _isLoadingSlots = false;
      });
      messenger.showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.coralAlert,
        ),
      );
    }
  }

  Future<void> _confirmBooking() async {
    final provider = context.read<HmsProvider>();
    if (_selectedDoctorId == null) {
      _showErrorText('No doctors available yet');
      return;
    }
    final patientId = provider.currentRole == UserRole.admin
        ? _selectedPatientId
        : provider.currentPatientId;
    if (patientId == null) {
      _showErrorText(
        provider.currentRole == UserRole.admin
            ? 'Please select a patient'
            : 'Please log in again',
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSlot == null) {
      _showErrorText('Please select an available time slot.');
      return;
    }

    setState(() => _isBooking = true);
    try {
      await provider.bookAppointment(
        doctorId: _selectedDoctorId!,
        patientId: patientId,
        date: _selectedDate,
        timeSlot: _selectedSlot!,
        reason: _reasonController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Appointment booked & invoice generated!'),
          backgroundColor: AppColors.primary,
        ),
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      final message = hmsErrorMessage(error);
      debugPrint('Booking appointment failed: $message');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.coralAlert,
        ),
      );
    } finally {
      if (mounted) setState(() => _isBooking = false);
    }
  }

  void _showErrorText(String message) {
    debugPrint(message);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.coralAlert,
      ),
    );
  }

  String _dateString(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HmsProvider>();
    final doctors = provider.doctors;
    final patients = provider.patients;
    final isAdmin = provider.currentRole == UserRole.admin;
    final selectedDoctorId =
        doctors.any((doctor) => doctor.id == _selectedDoctorId)
            ? _selectedDoctorId
            : null;
    final selectedPatientId =
        patients.any((patient) => patient.id == _selectedPatientId)
            ? _selectedPatientId
            : null;
    final selectedDoctor = selectedDoctorId == null
        ? null
        : provider.getDoctorById(selectedDoctorId);

    return Scaffold(
      appBar: AppBar(title: const Text('Book Appointment')),
      body: _isLoadingDoctors
          ? const Center(child: CircularProgressIndicator())
          : _doctorLoadError != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          _doctorLoadError!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.coralAlert),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: _prepareBookingData,
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                )
              : doctors.isEmpty
                  ? const EmptyStateView(
                      icon: Icons.medical_services_outlined,
                      title: 'No doctors available yet',
                      subtitle: 'Doctors will appear here when available.',
                    )
                  : Form(
                      key: _formKey,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          DropdownButtonFormField<String>(
                            key: ValueKey(selectedDoctorId),
                            initialValue: selectedDoctorId,
                            decoration: const InputDecoration(
                              labelText: 'Select Doctor',
                              prefixIcon: Icon(Icons.medical_services_outlined),
                            ),
                            items: doctors
                                .map(
                                  (d) => DropdownMenuItem(
                                    value: d.id,
                                    child:
                                        Text('${d.name} (${d.specialization})'),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              setState(() {
                                _selectedDoctorId = val;
                                _selectedSlot = null;
                              });
                              _loadBookedSlots();
                            },
                          ),
                          if (isAdmin) ...[
                            const SizedBox(height: 14),
                            DropdownButtonFormField<String>(
                              key: ValueKey(selectedPatientId),
                              initialValue: selectedPatientId,
                              decoration: const InputDecoration(
                                labelText: 'Select Patient',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                              items: patients
                                  .map(
                                    (p) => DropdownMenuItem(
                                      value: p.id,
                                      child: Text(p.name),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) =>
                                  setState(() => _selectedPatientId = val),
                            ),
                          ],
                          const SizedBox(height: 14),
                          SoftCard(
                            onTap: _pickDate,
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today_rounded,
                                    color: AppColors.primary),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Appointment Date',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textMuted),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        formatDate(_selectedDate),
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Text(
                                  'Change',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Select Time Slot',
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          if (_isLoadingSlots)
                            const Center(child: CircularProgressIndicator())
                          else if (_slotsError != null)
                            Text(
                              _slotsError!,
                              style:
                                  const TextStyle(color: AppColors.coralAlert),
                            )
                          else if (selectedDoctor == null)
                            const Text(
                              'No doctors are available yet.',
                              style: TextStyle(color: AppColors.textMuted),
                            )
                          else if (selectedDoctor.availableSlots.isEmpty)
                            const Text(
                              'No time slots are available for this doctor.',
                              style: TextStyle(color: AppColors.textMuted),
                            )
                          else
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children:
                                  selectedDoctor.availableSlots.map((slot) {
                                final booked = _bookedSlots.contains(slot);
                                final selected = _selectedSlot == slot;
                                return ChoiceChip(
                                  label: Text(booked ? '$slot (Booked)' : slot),
                                  selected: selected,
                                  selectedColor: AppColors.primary,
                                  labelStyle: TextStyle(
                                    color: booked
                                        ? AppColors.coralAlert
                                        : selected
                                            ? Colors.white
                                            : AppColors.textDark,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  backgroundColor: booked
                                      ? AppColors.coralSoft
                                      : AppColors.surfaceSoft,
                                  showCheckmark: false,
                                  onSelected: booked
                                      ? null
                                      : (_) =>
                                          setState(() => _selectedSlot = slot),
                                );
                              }).toList(),
                            ),
                          const SizedBox(height: 18),
                          TextFormField(
                            controller: _reasonController,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Symptoms / Reason for Visit',
                              alignLabelWithHint: true,
                            ),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Please enter a reason'
                                : null,
                          ),
                          const SizedBox(height: 22),
                          ElevatedButton.icon(
                            onPressed: _isBooking ||
                                    _isLoadingSlots ||
                                    _slotsError != null ||
                                    _selectedSlot == null
                                ? null
                                : _confirmBooking,
                            icon: _isBooking
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.check_circle_outline),
                            label: const Text('Confirm Appointment'),
                          ),
                        ],
                      ),
                    ),
    );
  }
}
