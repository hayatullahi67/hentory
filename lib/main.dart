import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_routes.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Passpoint',
      themeMode: ThemeMode.dark,
      theme: AppTheme.darkTheme,
      darkTheme: AppTheme.darkTheme,
      initialRoute: AuthRoutes.welcome,
      onGenerateRoute: AuthRoutes.onGenerateRoute,
      debugShowCheckedModeBanner: false,
    );
  }
}
