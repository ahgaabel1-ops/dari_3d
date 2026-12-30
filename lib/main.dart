import 'package:material_ui/material_ui.dart';
import 'ui/editor_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Dari3DApp());
}

class Dari3DApp extends StatelessWidget {
  const Dari3DApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFFB4693A);
    return MaterialApp(
      title: 'داري 3D',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.light,
          surface: const Color(0xFFFAF6F0),
        ),
        sliderTheme: const SliderThemeData(
          activeTrackColor: seed,
          thumbColor: seed,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
          surface: const Color(0xFF17191E),
        ),
        sliderTheme: const SliderThemeData(
          activeTrackColor: seed,
          thumbColor: seed,
        ),
      ),
      home: const EditorScreen(),
    );
  }
}
