import 'package:flutter/material.dart';
import 'core/auth_service.dart';
import 'core/routes.dart';
import 'core/theme.dart';
import 'screens/login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Restore saved login before starting the app.
  await AuthService.restoreSession();

  runApp(const EnzyXNovaApp());
}

class EnzyXNovaApp extends StatelessWidget {
  const EnzyXNovaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EnzyXNova',
      debugShowCheckedModeBanner: false,
      theme: buildEnzyTheme(),
      initialRoute: Routes.home,
      onGenerateRoute: _onGenerateRoute,
    );
  }

  static Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    final name = settings.name ?? Routes.home;
    final isPublic = publicRoutes.contains(name);

    if (!isPublic && !AuthService.isLoggedIn) {
      return MaterialPageRoute(
        builder: (_) => const LoginScreen(),
        settings: const RouteSettings(name: Routes.login),
      );
    }

    final builder = appRoutes[name];

    if (builder == null) {
      return MaterialPageRoute(
        builder: appRoutes[Routes.home]!,
        settings: settings,
      );
    }

    return MaterialPageRoute(
      builder: builder,
      settings: settings,
    );
  }
}
