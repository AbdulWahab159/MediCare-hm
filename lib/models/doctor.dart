class Doctor {
  final String id;
  final String name;
  final String email;
  final String specialization;
  final String phone;
  final int experienceYears;
  final double consultationFee;
  final String bio;
  final List<String> availableSlots;

  const Doctor({
    required this.id,
    required this.name,
    required this.email,
    required this.specialization,
    required this.phone,
    required this.experienceYears,
    required this.consultationFee,
    required this.bio,
    required this.availableSlots,
  });
}
