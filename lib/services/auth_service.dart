import 'package:supabase_flutter/supabase_flutter.dart';

class AuthProfile {
  const AuthProfile({
    required this.id,
    required this.name,
    required this.role,
    required this.email,
  });

  final String id;
  final String name;
  final String role;
  final String email;
}

class AuthServiceException implements Exception {
  const AuthServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthService {
  SupabaseClient get _client => Supabase.instance.client;

  Future<AuthProfile> signUp(
    String role,
    String email,
    String password,
    String name,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'role': role, 'name': name.trim(), ...data},
      );
      final user = response.user;
      if (user == null) {
        throw const AuthServiceException('Could not create your account.');
      }
      if (response.session == null) {
        throw const AuthServiceException(
          'Account created. Check your email to confirm before signing in.',
        );
      }
      return await _loadProfile(user.id, user.email ?? email);
    } on AuthServiceException {
      rethrow;
    } on AuthException catch (error) {
      throw AuthServiceException(_friendlyMessage(error));
    }
  }

  Future<AuthProfile> logIn(String email, String password) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) {
        throw const AuthServiceException('Wrong email or password.');
      }
      return await _loadProfile(user.id, user.email ?? email);
    } on AuthServiceException {
      rethrow;
    } on AuthException catch (error) {
      throw AuthServiceException(_friendlyMessage(error));
    }
  }

  Future<AuthProfile> loadCurrentProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthServiceException('Please sign in to continue.');
    }
    return _loadProfile(user.id, user.email ?? '');
  }

  Future<void> logOut() async {
    try {
      await _client.auth.signOut();
    } on AuthException catch (error) {
      throw AuthServiceException(_friendlyMessage(error));
    }
  }

  Future<AuthProfile> _loadProfile(String userId, String email) async {
    final row = await _client
        .from('profiles')
        .select('name, role')
        .eq('id', userId)
        .single();
    final name = row['name'];
    final role = row['role'];
    if (name is! String || role is! String) {
      throw const AuthServiceException(
        'Your profile is incomplete. Please contact support.',
      );
    }
    return AuthProfile(
      id: userId,
      name: name,
      role: role,
      email: email,
    );
  }

  String _friendlyMessage(AuthException error) {
    final message = error.message.toLowerCase();
    if (message.contains('already registered') ||
        message.contains('already been registered') ||
        message.contains('user_already_exists')) {
      return 'This email is already registered.';
    }
    if (message.contains('weak password') ||
        message.contains('password should be') ||
        message.contains('password must')) {
      return 'Password must be at least 6 characters.';
    }
    if (message.contains('invalid login credentials') ||
        message.contains('invalid_credentials') ||
        message.contains('user not found')) {
      return 'Wrong email or password.';
    }
    if (message.contains('network') ||
        message.contains('fetch') ||
        message.contains('socket') ||
        message.contains('connection') ||
        message.contains('timeout')) {
      return 'No internet connection. Check your connection and try again.';
    }
    return 'Authentication failed. Please try again.';
  }
}
