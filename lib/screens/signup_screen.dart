import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/hms_provider.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/hms_widgets.dart';
import 'login_screen.dart';
import 'main_shell.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _ageController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _specializationController = TextEditingController();
  final _experienceController = TextEditingController();
  final _feeController = TextEditingController();
  final _bioController = TextEditingController();
  final _authService = AuthService();

  String _role = 'patient';
  String? _gender;
  String? _bloodGroup;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;
  String? _authError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _ageController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _specializationController.dispose();
    _experienceController.dispose();
    _feeController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _authError = null;
    });

    final Map<String, dynamic> data = _role == 'patient'
        ? {
            'age': int.tryParse(_ageController.text.trim()),
            'gender': _gender,
            'phone': _phoneController.text.trim(),
            'blood_group': _bloodGroup,
            'address': _addressController.text.trim(),
          }
        : {
            'specialization': _specializationController.text.trim(),
            'phone': _phoneController.text.trim(),
            'consultation_fee': num.tryParse(_feeController.text.trim()),
            'experience_years': int.tryParse(_experienceController.text.trim()),
            'bio': _bioController.text.trim(),
          };

    try {
      final profile = await _authService.signUp(
        _role,
        _emailController.text,
        _passwordController.text,
        _nameController.text,
        data,
      );
      if (!mounted) return;
      final provider = context.read<HmsProvider>();
      await provider.saveSignupData(profile, data);
      await provider.loadAll();
      if (!mounted) return;
      provider.setSession(profile);
      Navigator.of(context).pushAndRemoveUntil(
        smoothRoute(const MainShell()),
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _authError = hmsErrorMessage(error);
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _roleChooser(),
                    const SizedBox(height: 18),
                    _textField(
                      _nameController,
                      'Full Name',
                      Icons.person_outline,
                      validator: _requiredValidator('Please enter your name'),
                    ),
                    const SizedBox(height: 12),
                    _textField(
                      _emailController,
                      'Email Address',
                      Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: _validateEmail,
                    ),
                    const SizedBox(height: 12),
                    _textField(
                      _passwordController,
                      'Password',
                      Icons.lock_outline,
                      obscureText: _obscurePassword,
                      suffixIcon: IconButton(
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter a password';
                        }
                        if (value.length < 6) {
                          return 'Password must be at least 6 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    _textField(
                      _confirmPasswordController,
                      'Confirm Password',
                      Icons.lock_reset_outlined,
                      obscureText: _obscureConfirmPassword,
                      suffixIcon: IconButton(
                        onPressed: () => setState(
                          () => _obscureConfirmPassword =
                              !_obscureConfirmPassword,
                        ),
                        icon: Icon(
                          _obscureConfirmPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please confirm your password';
                        }
                        if (value != _passwordController.text) {
                          return 'Passwords do not match';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),
                    if (_role == 'patient') _patientFields(),
                    if (_role == 'doctor') _doctorFields(),
                    if (_authError != null) ...[
                      const SizedBox(height: 14),
                      _errorBox(_authError!),
                    ],
                    const SizedBox(height: 18),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      child: _isLoading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Create account'),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => Navigator.of(context).pushReplacement(
                        smoothRoute(const LoginScreen()),
                      ),
                      child: const Text('Already have an account? Login'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _roleChooser() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'I am a',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _roleOption('patient', 'Patient'),
            const SizedBox(width: 10),
            _roleOption('doctor', 'Doctor'),
          ],
        ),
      ],
    );
  }

  Widget _roleOption(String role, String label) {
    final selected = _role == role;
    return Expanded(
      child: ChoiceChip(
        label: SizedBox(
          width: double.infinity,
          child: Text(label, textAlign: TextAlign.center),
        ),
        selected: selected,
        showCheckmark: false,
        selectedColor: AppColors.primary,
        backgroundColor: AppColors.surfaceSoft,
        labelStyle: TextStyle(
          color: selected ? Colors.white : AppColors.textDark,
          fontWeight: FontWeight.w700,
        ),
        onSelected: _isLoading
            ? null
            : (_) => setState(() {
                  _role = role;
                  _authError = null;
                }),
      ),
    );
  }

  Widget _patientFields() {
    return Column(
      children: [
        _textField(
          _ageController,
          'Age',
          Icons.cake_outlined,
          keyboardType: TextInputType.number,
          validator: _optionalIntegerValidator('Enter a valid age'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _gender,
          decoration: const InputDecoration(
            labelText: 'Gender',
            prefixIcon: Icon(Icons.wc_outlined),
          ),
          items: const ['Female', 'Male', 'Other']
              .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)))
              .toList(),
          onChanged: (value) => setState(() => _gender = value),
        ),
        const SizedBox(height: 12),
        _textField(
          _phoneController,
          'Phone',
          Icons.phone_outlined,
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _bloodGroup,
          decoration: const InputDecoration(
            labelText: 'Blood Group',
            prefixIcon: Icon(Icons.bloodtype_outlined),
          ),
          items: const ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']
              .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)))
              .toList(),
          onChanged: (value) => setState(() => _bloodGroup = value),
        ),
        const SizedBox(height: 12),
        _textField(
          _addressController,
          'Address',
          Icons.home_outlined,
          maxLines: 2,
        ),
      ],
    );
  }

  Widget _doctorFields() {
    return Column(
      children: [
        _textField(
          _specializationController,
          'Specialization',
          Icons.medical_services_outlined,
        ),
        const SizedBox(height: 12),
        _textField(
          _phoneController,
          'Phone',
          Icons.phone_outlined,
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 12),
        _textField(
          _feeController,
          'Consultation Fee',
          Icons.payments_outlined,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          validator: _optionalNumberValidator('Enter a valid fee'),
        ),
        const SizedBox(height: 12),
        _textField(
          _experienceController,
          'Experience Years',
          Icons.work_outline,
          keyboardType: TextInputType.number,
          validator: _optionalIntegerValidator('Enter valid years'),
        ),
        const SizedBox(height: 12),
        _textField(
          _bioController,
          'Bio',
          Icons.notes_outlined,
          maxLines: 3,
        ),
      ],
    );
  }

  Widget _textField(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    bool obscureText = false,
    Widget? suffixIcon,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      maxLines: obscureText ? 1 : maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: suffixIcon,
      ),
      validator: validator,
    );
  }

  String? Function(String?) _requiredValidator(String message) {
    return (value) => value == null || value.trim().isEmpty ? message : null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email';
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  String? Function(String?) _optionalIntegerValidator(String message) {
    return (value) {
      if (value == null || value.trim().isEmpty) return null;
      if (int.tryParse(value.trim()) == null) return message;
      return null;
    };
  }

  String? Function(String?) _optionalNumberValidator(String message) {
    return (value) {
      if (value == null || value.trim().isEmpty) return null;
      if (num.tryParse(value.trim()) == null) return message;
      return null;
    };
  }

  Widget _errorBox(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.coralSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline,
              color: AppColors.coralAlert, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.coralAlert,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
