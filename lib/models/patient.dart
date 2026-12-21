class Patient {
  final String id;
  final String name;
  final String email;
  final int age;
  final String gender;
  final String phone;
  final String bloodGroup;
  final String address;
  final String medicalNotes;

  const Patient({
    required this.id,
    required this.name,
    required this.email,
    required this.age,
    required this.gender,
    required this.phone,
    required this.bloodGroup,
    required this.address,
    this.medicalNotes = '',
  });

  Patient copyWith({
    String? name,
    String? email,
    int? age,
    String? gender,
    String? phone,
    String? bloodGroup,
    String? address,
    String? medicalNotes,
  }) {
    return Patient(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      phone: phone ?? this.phone,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      address: address ?? this.address,
      medicalNotes: medicalNotes ?? this.medicalNotes,
    );
  }
}
