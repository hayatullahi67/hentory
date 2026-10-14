import 'package:flutter/material.dart';
import 'core/api/api.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_routes.dart';

/// Lets code outside the widget tree (the API client) move between screens.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // When the sign-in has ended (signed out elsewhere, password changed,
  // account suspended), go back to the login screen.
  ApiClient.instance.onSessionEnded.listen((_) {
    appNavigatorKey.currentState?.pushNamedAndRemoveUntil(AuthRoutes.login, (_) => false);
  });

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Passpoint',
      navigatorKey: appNavigatorKey,
      themeMode: ThemeMode.dark,
      theme: AppTheme.darkTheme,
      darkTheme: AppTheme.darkTheme,
      initialRoute: AuthRoutes.welcome,
      onGenerateRoute: AuthRoutes.onGenerateRoute,
      debugShowCheckedModeBanner: false,
    );
  }
}
