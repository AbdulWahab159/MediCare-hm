import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'providers/hms_provider.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';

const _supabaseUrl = 'https://tvvejxugrzqrxcfrwpne.supabase.co';
const _supabaseAnonKey = 'sb_publishable_5-vnnvgoM3m7LdlD6JE9PQ_-4DXlVZj';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: _supabaseUrl,
    publishableKey: _supabaseAnonKey,
  );
  runApp(const MediCareHmsApp());
}

class MediCareHmsApp extends StatelessWidget {
  const MediCareHmsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => HmsProvider(),
      child: MaterialApp(
        title: 'MediCare HMS',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const SplashScreen(),
      ),
    );
  }
}
