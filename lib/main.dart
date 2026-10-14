import 'package:flutter/material.dart';
import 'core/api/api.dart';
import 'core/services/push_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_routes.dart';
import 'features/auth/choose_password_screen.dart';
import 'features/notifications/notifications_screen.dart';

/// Lets code outside the widget tree (the API client) move between screens.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Push notifications: tapping one opens the notification list.
  PushService.instance.onOpened = () {
    appNavigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
  };
  await PushService.instance.init();

  // When the sign-in has ended (signed out elsewhere, password changed,
  // account suspended), go back to the login screen.
  ApiClient.instance.onSessionEnded.listen((_) {
    appNavigatorKey.currentState?.pushNamedAndRemoveUntil(AuthRoutes.login, (_) => false);
  });

  // An admin-created account tried to do something before choosing its own password.
  ApiClient.instance.onPasswordChangeRequired.listen((_) {
    appNavigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const ChoosePasswordScreen()),
      (_) => false,
    );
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
      initialRoute: AuthRoutes.start,
      onGenerateRoute: AuthRoutes.onGenerateRoute,
      debugShowCheckedModeBanner: false,
    );
  }
}
