import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'screens/home_screen.dart';
import 'services/shop_api.dart';
import 'state/shop_state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => ShopState(ShopApi())..load(),
      child: const PontPontApp(),
    ),
  );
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
        seedColor: const Color(0xFF31594A),
        primary: const Color(0xFF31594A),
        secondary: const Color(0xFFBD8B58),
        surface: const Color(0xFFFFFCF7),
      ),
      scaffoldBackgroundColor: const Color(0xFFFFFCF7),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFFFFCF7),
        foregroundColor: Color(0xFF20251F),
        centerTitle: false,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFECE8E0)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE4E0D8)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE4E0D8)),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    ),
    home: const HomeScreen(),
  );
}
