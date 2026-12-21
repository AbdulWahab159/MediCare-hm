enum UserRole {
  admin('Admin'),
  doctor('Doctor'),
  patient('Patient');

  final String label;
  const UserRole(this.label);
}
