class Prescription {
  final String id;
  final String appointmentId;
  final String doctorId;
  final String patientId;
  final DateTime date;
  final String diagnosis;
  final String medications;
  final String instructions;

  const Prescription({
    this.id = '',
    required this.appointmentId,
    required this.doctorId,
    required this.patientId,
    required this.date,
    required this.diagnosis,
    required this.medications,
    required this.instructions,
  });
}
