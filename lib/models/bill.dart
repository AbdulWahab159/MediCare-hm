enum BillStatus {
  paid('Paid'),
  unpaid('Unpaid');

  final String label;
  const BillStatus(this.label);
}

class Bill {
  final String id;
  final String appointmentId;
  final String patientId;
  final String description;
  final double amount;
  final DateTime date;
  final BillStatus status;

  const Bill({
    required this.id,
    required this.appointmentId,
    required this.patientId,
    required this.description,
    required this.amount,
    required this.date,
    this.status = BillStatus.unpaid,
  });

  Bill copyWith({BillStatus? status}) {
    return Bill(
      id: id,
      appointmentId: appointmentId,
      patientId: patientId,
      description: description,
      amount: amount,
      date: date,
      status: status ?? this.status,
    );
  }
}
