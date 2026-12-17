import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'screens/app_shell.dart';
import 'screens/login_screen.dart';
import 'services/account_api.dart';
import 'services/api_session_client.dart';
import 'services/shop_api.dart';
import 'state/auth_state.dart';
import 'state/shop_state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final sessionClient = ApiSessionClient();
  final accountApi = AccountApi(sessionClient);
  final authState = AuthState(accountApi, sessionClient)..initialize();
  runApp(MultiProvider(
    providers: [
      Provider<ApiSessionClient>.value(value: sessionClient),
      ChangeNotifierProvider<AuthState>.value(value: authState),
      ChangeNotifierProvider(create: (_) => ShopState(ShopApi())..load()),
    ],
    child: const PontPontApp(),
  ));
}

class PontPontApp extends StatelessWidget {
  const PontPontApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Pont Pont',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFFFC928),
        primary: const Color(0xFFFFC928),
        onPrimary: const Color(0xFF241407),
        secondary: const Color(0xFFD9A514),
        surface: const Color(0xFFFFFBF5),
      ),
      scaffoldBackgroundColor: const Color(0xFFFFFBF5),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF241407),
        foregroundColor: Color(0xFFFFDF76),
        centerTitle: false,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE7E5E4)),
        ),
      ),
      dividerTheme: const DividerThemeData(color: Color(0xFFE7E5E4)),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF241407),
        indicatorColor: const Color(0x66FFC928),
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? const Color(0xFFFFDF76) : const Color(0xFFC8BDAF),
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFFAFAF9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE7E5E4)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE7E5E4)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFFFC928), width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 13,
        ),
      ),
    ),
    home: Consumer<AuthState>(
      builder: (context, auth, _) {
        if (auth.isLoading && auth.user == null) {
          return const Scaffold(
            backgroundColor: Color(0xFF160A04),
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFFFFC928)),
            ),
          );
        }
        if (!auth.isAuthenticated) return const LoginScreen();
        if (!auth.isCustomer) {
          return Scaffold(
            backgroundColor: const Color(0xFF160A04),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.storefront_outlined, size: 72, color: Color(0xFFFFC928)),
                    const SizedBox(height: 16),
                    const Text(
                      'This app is for customers',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Admin and sale accounts should use the web admin panel.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFFC8BDAF)),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: auth.logout,
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFFC928), foregroundColor: const Color(0xFF241407)),
                      child: const Text('Sign out'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return const AppShell();
      },
    ),
  );
}
