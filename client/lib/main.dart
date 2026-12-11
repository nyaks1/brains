import 'package:material_ui/material_ui.dart';

import 'package:brains/screens/home_screen.dart';
import 'package:brains/services/translation_api.dart';
import 'package:brains/theme/brains_theme.dart';

void main() {
  runApp(BrainsApp(api: TranslationApi()));
}

class BrainsApp extends StatelessWidget {
  const BrainsApp({super.key, required this.api});

  final TranslationApi api;

  @override
  Widget build(BuildContext context) {
    final theme = brainsTheme();
    return MaterialApp(
      title: 'Brains',
      debugShowCheckedModeBanner: false,
      theme: theme,
      darkTheme: theme,
      themeMode: ThemeMode.dark,
      home: HomeScreen(api: api),
    );
  }
}
