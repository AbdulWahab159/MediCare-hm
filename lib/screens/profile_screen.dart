import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/user_role.dart';
import '../providers/hms_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/hms_widgets.dart';
import 'login_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HmsProvider>();
    final role = provider.currentRole ?? UserRole.patient;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SoftCard(
            child: Column(
              children: [
                InitialsAvatar(name: provider.currentUserName, radius: 36),
                const SizedBox(height: 12),
                Text(
                  provider.currentUserName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  provider.currentUserEmail,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
                const SizedBox(height: 10),
                StatusBadge(
                  label: '${role.label} Account',
                  color: AppColors.primaryDark,
                  backgroundColor: AppColors.primarySoft,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'System Information',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                _infoTile(Icons.local_hospital_outlined, 'Facility',
                    'MediCare Hospital'),
                _infoTile(Icons.storage_outlined, 'Storage Mode', 'Supabase'),
                _infoTile(
                    Icons.verified_user_outlined, 'Access Role', role.label),
              ],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.coralAlert,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              try {
                await provider.logout();
                if (!context.mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  smoothRoute(const LoginScreen()),
                  (route) => false,
                );
              } catch (error) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      hmsErrorMessage(error),
                    ),
                  ),
                );
              }
            },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  Widget _infoTile(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child:
                Text(title, style: const TextStyle(color: AppColors.textMuted)),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
