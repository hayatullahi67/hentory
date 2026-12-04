import 'package:flutter/material.dart';
import '../../core/api/api.dart';
import '../../core/services/account_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import 'auth_flow.dart';
import 'auth_routes.dart';

/// The first screen: brings back a saved sign-in, or shows the welcome screen.
class StartupScreen extends StatefulWidget {
  const StartupScreen({super.key});

  @override
  State<StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<StartupScreen> {
  String? _problem;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() => _problem = null);
    try {
      final signedIn = await AccountService.instance.restore();
      if (!mounted) return;
      if (signedIn) {
        continueAfterSignIn(context);
      } else {
        Navigator.of(context).pushReplacementNamed(AuthRoutes.welcome);
      }
    } on ApiException catch (error) {
      // Signed in, but the backend cannot be reached: offer to try again
      // rather than signing the user out.
      if (mounted) setState(() => _problem = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 112,
                  width: 112,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.brandRed.withValues(alpha: 0.45), width: 1.5),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset('assets/images/hentory_logo.png', fit: BoxFit.cover),
                ),
                const SizedBox(height: 28),
                if (_problem == null)
                  const CircularProgressIndicator(color: AppColors.brandRed)
                else ...[
                  Text(_problem!, style: const TextStyle(color: AppColors.textSecondary), textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  AppButton(text: 'Try Again', onPressed: _start),
                  const SizedBox(height: 12),
                  AppButton(
                    text: 'Sign In Again',
                    isSecondary: true,
                    onPressed: () async {
                      final navigator = Navigator.of(context);
                      await AccountService.instance.forget();
                      navigator.pushReplacementNamed(AuthRoutes.welcome);
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
