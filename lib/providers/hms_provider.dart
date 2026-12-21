import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/appointment.dart';
import '../models/bill.dart';
import '../models/doctor.dart';
import '../models/patient.dart';
import '../models/prescription.dart';
import '../models/user_role.dart';
import '../services/auth_service.dart';

class HmsProvider extends ChangeNotifier {
  final SupabaseClient _client = Supabase.instance.client;

  UserRole? _currentRole;
  String? _currentUserName;
  String? _currentUserEmail;
  String? _currentDoctorId;
  String? _currentPatientId;

  UserRole? get currentRole => _currentRole;
  String get currentUserName => _currentUserName ?? 'User';
  String get currentUserEmail => _currentUserEmail ?? '';
  String? get currentDoctorId => _currentDoctorId;
  String? get currentPatientId => _currentPatientId;
  bool get isLoggedIn => _currentRole != null;

  final List<Doctor> _doctors = [];
  final List<Patient> _patients = [];
  final List<Appointment> _appointments = [];
  final List<Prescription> _prescriptions = [];
  final List<Bill> _bills = [];

  List<Doctor> get doctors => List.unmodifiable(_doctors);
  List<Patient> get patients => List.unmodifiable(_patients);
  List<Appointment> get allAppointments => List.unmodifiable(_appointments);
  List<Prescription> get allPrescriptions => List.unmodifiable(_prescriptions);
  List<Bill> get allBills => List.unmodifiable(_bills);

  List<Appointment> get visibleAppointments => allAppointments;
  List<Prescription> get visiblePrescriptions => allPrescriptions;
  List<Bill> get visibleBills => allBills;

  void setSession(AuthProfile profile) {
    _currentRole = switch (profile.role.toLowerCase()) {
      'admin' => UserRole.admin,
      'doctor' => UserRole.doctor,
      'patient' => UserRole.patient,
      _ => throw FormatException('Unknown account role: ${profile.role}'),
    };
    _currentUserName = profile.name;
    _currentUserEmail = profile.email;
    _currentDoctorId = _currentRole == UserRole.doctor ? profile.id : null;
    _currentPatientId = _currentRole == UserRole.patient ? profile.id : null;
    notifyListeners();
  }

  Future<void> loadAll() async {
    final doctorRows = await _client.from('doctors').select();
    final patientRows = await _client.from('patients').select();
    final appointmentRows = await _client.from('appointments').select();
    final prescriptionRows = await _client.from('prescriptions').select();
    final billRows = await _client.from('bills').select();

    final doctors = doctorRows
        .map((row) => _doctorFromRow(Map<String, dynamic>.from(row)))
        .toList();
    final patients = patientRows
        .map((row) => _patientFromRow(Map<String, dynamic>.from(row)))
        .toList();
    final appointments = appointmentRows
        .map((row) => _appointmentFromRow(Map<String, dynamic>.from(row)))
        .toList();
    final prescriptions = prescriptionRows
        .map((row) => _prescriptionFromRow(Map<String, dynamic>.from(row)))
        .toList();
    final bills = billRows
        .map((row) => _billFromRow(Map<String, dynamic>.from(row)))
        .toList();

    _doctors
      ..clear()
      ..addAll(doctors);
    _patients
      ..clear()
      ..addAll(patients);
    _appointments
      ..clear()
      ..addAll(appointments);
    _prescriptions
      ..clear()
      ..addAll(prescriptions);
    _bills
      ..clear()
      ..addAll(bills);
    notifyListeners();
  }

  Doctor? getDoctorById(String id) {
    for (final doctor in _doctors) {
      if (doctor.id == id) return doctor;
    }
    return null;
  }

  Patient? getPatientById(String id) {
    for (final patient in _patients) {
      if (patient.id == id) return patient;
    }
    return null;
  }

  Future<void> logout() async {
    await _client.auth.signOut();
    _doctors.clear();
    _patients.clear();
    _appointments.clear();
    _prescriptions.clear();
    _bills.clear();
    _currentRole = null;
    _currentUserName = null;
    _currentUserEmail = null;
    _currentDoctorId = null;
    _currentPatientId = null;
    notifyListeners();
  }

  Future<void> saveSignupData(
    AuthProfile profile,
    Map<String, dynamic> data,
  ) async {
    if (profile.role.toLowerCase() == 'patient') {
      await _client.from('patients').upsert({
        'id': profile.id,
        'name': profile.name,
        'email': profile.email,
        'age': data['age'],
        'gender': data['gender'],
        'phone': data['phone'],
        'blood_group': data['blood_group'],
        'address': data['address'],
        'medical_notes': '',
      }, onConflict: 'id');
    } else if (profile.role.toLowerCase() == 'doctor') {
      await _client.from('doctors').upsert({
        'id': profile.id,
        'name': profile.name,
        'email': profile.email,
        'specialization': data['specialization'],
        'phone': data['phone'],
        'experience_years': data['experience_years'],
        'consultation_fee': data['consultation_fee'],
        'bio': data['bio'],
        'available_slots': <String>[],
      }, onConflict: 'id');
    } else {
      throw HmsProviderException('Unknown account role: ${profile.role}');
    }
  }

  Future<void> bookAppointment({
    required String doctorId,
    required String patientId,
    required DateTime date,
    required String timeSlot,
    required String reason,
  }) async {
    final bookingPatientId =
        _currentRole == UserRole.admin ? patientId : _currentPatientId;
    if (bookingPatientId == null) {
      throw const HmsProviderException('Please log in again');
    }

    final doctor = getDoctorById(doctorId);
    if (doctor == null) {
      throw const HmsProviderException('The selected doctor is unavailable.');
    }

    try {
      final appointmentRow = await _client
          .from('appointments')
          .insert({
            'id': _newUuid(),
            'doctor_id': doctorId,
            'patient_id': bookingPatientId,
            'appt_date': _dateString(date),
            'time_slot': timeSlot,
            'reason': reason.trim(),
            'status': 'pending',
          })
          .select()
          .single();

      final billRow = await _client
          .from('bills')
          .insert({
            'id': _newUuid(),
            'appointment_id': appointmentRow['id'],
            'patient_id': bookingPatientId,
            'description':
                '${doctor.specialization} Consultation - ${doctor.name}',
            'amount': doctor.consultationFee,
            'bill_date': _dateString(DateTime.now()),
            'status': 'unpaid',
          })
          .select()
          .single();

      _appointments.insert(0, _appointmentFromRow(appointmentRow));
      _bills.insert(0, _billFromRow(billRow));
      notifyListeners();
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        throw HmsProviderException(
          'This time slot is already booked. '
          '${_postgrestErrorMessage(error)}',
        );
      }
      rethrow;
    }
  }

  Future<void> cancelAppointment(String appointmentId) {
    return _setAppointmentStatus(
      appointmentId,
      AppointmentStatus.cancelled,
    );
  }

  Future<void> completeAppointment(String appointmentId) {
    return _setAppointmentStatus(
      appointmentId,
      AppointmentStatus.completed,
    );
  }

  Future<void> _setAppointmentStatus(
    String appointmentId,
    AppointmentStatus status,
  ) async {
    final index = _appointments.indexWhere((item) => item.id == appointmentId);
    if (index == -1) {
      throw const HmsProviderException('Appointment not found.');
    }

    await _client
        .from('appointments')
        .update({'status': status.name})
        .eq('id', appointmentId)
        .select()
        .single();

    _appointments[index] = _appointments[index].copyWith(status: status);
    notifyListeners();
  }

  Future<void> addOrUpdatePatient(Patient patient) async {
    final index = _patients.indexWhere((item) => item.id == patient.id);
    final values = _patientValues(patient);
    final row = index == -1
        ? await _client.from('patients').insert(values).select().single()
        : await _client
            .from('patients')
            .update(values)
            .eq('id', patient.id)
            .select()
            .single();

    final savedPatient = _patientFromRow(row);
    if (index == -1) {
      _patients.insert(0, savedPatient);
    } else {
      _patients[index] = savedPatient;
    }
    notifyListeners();
  }

  Future<void> addPrescription(Prescription prescription) async {
    final appointmentIndex = _appointments
        .indexWhere((item) => item.id == prescription.appointmentId);
    if (appointmentIndex == -1) {
      throw const HmsProviderException('Appointment not found.');
    }

    final row = await _client
        .from('prescriptions')
        .insert({
          'id': _newUuid(),
          'appointment_id': prescription.appointmentId,
          'doctor_id': prescription.doctorId,
          'patient_id': prescription.patientId,
          'rx_date': _dateString(prescription.date),
          'diagnosis': prescription.diagnosis,
          'medications': prescription.medications,
          'instructions': prescription.instructions,
        })
        .select()
        .single();

    await _client
        .from('appointments')
        .update({'status': AppointmentStatus.completed.name})
        .eq('id', prescription.appointmentId)
        .select()
        .single();

    _prescriptions.insert(0, _prescriptionFromRow(row));
    _appointments[appointmentIndex] = _appointments[appointmentIndex]
        .copyWith(status: AppointmentStatus.completed);
    notifyListeners();
  }

  Future<void> markBillPaid(String billId) async {
    final index = _bills.indexWhere((item) => item.id == billId);
    if (index == -1) {
      throw const HmsProviderException('Bill not found.');
    }

    await _client
        .from('bills')
        .update({'status': BillStatus.paid.name})
        .eq('id', billId)
        .select()
        .single();

    _bills[index] = _bills[index].copyWith(status: BillStatus.paid);
    notifyListeners();
  }

  Doctor _doctorFromRow(Map<String, dynamic> row) {
    return Doctor(
      id: row['id'] as String,
      name: row['name'] as String,
      email: row['email'] as String,
      specialization: row['specialization'] as String? ?? '',
      phone: row['phone'] as String? ?? '',
      experienceYears: (row['experience_years'] as num?)?.toInt() ?? 0,
      consultationFee: (row['consultation_fee'] as num?)?.toDouble() ?? 0,
      bio: row['bio'] as String? ?? '',
      availableSlots: List<String>.from(row['available_slots'] as List? ?? []),
    );
  }

  Patient _patientFromRow(Map<String, dynamic> row) {
    return Patient(
      id: row['id'] as String,
      name: row['name'] as String,
      email: row['email'] as String,
      age: (row['age'] as num?)?.toInt() ?? 0,
      gender: row['gender'] as String? ?? '',
      phone: row['phone'] as String? ?? '',
      bloodGroup: row['blood_group'] as String? ?? '',
      address: row['address'] as String? ?? '',
      medicalNotes: row['medical_notes'] as String? ?? '',
    );
  }

  Appointment _appointmentFromRow(Map<String, dynamic> row) {
    return Appointment(
      id: row['id'] as String,
      doctorId: row['doctor_id'] as String,
      patientId: row['patient_id'] as String,
      date: _parseDate(row['appt_date'] as String),
      timeSlot: row['time_slot'] as String,
      reason: row['reason'] as String,
      status: AppointmentStatus.values.byName(row['status'] as String),
    );
  }

  Prescription _prescriptionFromRow(Map<String, dynamic> row) {
    return Prescription(
      id: row['id'] as String,
      appointmentId: row['appointment_id'] as String,
      doctorId: row['doctor_id'] as String,
      patientId: row['patient_id'] as String,
      date: _parseDate(row['rx_date'] as String),
      diagnosis: row['diagnosis'] as String,
      medications: row['medications'] as String,
      instructions: row['instructions'] as String,
    );
  }

  Bill _billFromRow(Map<String, dynamic> row) {
    return Bill(
      id: row['id'] as String,
      appointmentId: row['appointment_id'] as String,
      patientId: row['patient_id'] as String,
      description: row['description'] as String,
      amount: (row['amount'] as num).toDouble(),
      date: _parseDate(row['bill_date'] as String),
      status: BillStatus.values.byName(row['status'] as String),
    );
  }

  Map<String, dynamic> _patientValues(Patient patient) {
    return {
      'id': patient.id,
      'name': patient.name,
      'email': patient.email,
      'age': patient.age,
      'gender': patient.gender,
      'phone': patient.phone,
      'blood_group': patient.bloodGroup,
      'address': patient.address,
      'medical_notes': patient.medicalNotes,
    };
  }

  DateTime _parseDate(String value) {
    final parts = value.split('-').map(int.parse).toList();
    return DateTime(parts[0], parts[1], parts[2]);
  }

  String _dateString(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  String _newUuid() {
    final random = math.Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex =
        bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }
}

class HmsProviderException implements Exception {
  const HmsProviderException(this.message);

  final String message;

  @override
  String toString() => message;
}

String hmsErrorMessage(Object error) {
  if (error is HmsProviderException) return error.message;
  if (error is PostgrestException) return _postgrestErrorMessage(error);
  if (error is AuthException) return error.message;
  return error.toString();
}

String _postgrestErrorMessage(PostgrestException error) {
  return '${error.message} (code: ${error.code}, details: ${error.details})';
}
