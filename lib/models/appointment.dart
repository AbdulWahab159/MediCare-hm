enum AppointmentStatus {
  pending('Pending'),
  completed('Completed'),
  cancelled('Cancelled');

  final String label;
  const AppointmentStatus(this.label);
}

class Appointment {
  final String id;
  final String doctorId;
  final String patientId;
  final DateTime date;
  final String timeSlot;
  final String reason;
  final AppointmentStatus status;

  const Appointment({
    required this.id,
    required this.doctorId,
    required this.patientId,
    required this.date,
    required this.timeSlot,
    required this.reason,
    this.status = AppointmentStatus.pending,
  });

  Appointment copyWith({AppointmentStatus? status}) {
    return Appointment(
      id: id,
      doctorId: doctorId,
      patientId: patientId,
      date: date,
      timeSlot: timeSlot,
      reason: reason,
      status: status ?? this.status,
    );
  }
}
