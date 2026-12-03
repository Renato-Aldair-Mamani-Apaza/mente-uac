import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_theme.dart';
import 'login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final guardado = prefs.getString('themeMode') ?? 'light';
  runApp(AppRoot(modoInicial: _parsearModo(guardado)));
}

ThemeMode _parsearModo(String s) => switch (s) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.light,
    };

class AppRoot extends StatefulWidget {
  final ThemeMode modoInicial;

  const AppRoot({super.key, required this.modoInicial});

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  late ThemeMode _modo;

  @override
  void initState() {
    super.initState();
    _modo = widget.modoInicial;
  }

  Future<void> _alternarModo() async {
    final nuevoModo =
        _modo == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    setState(() => _modo = nuevoModo);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'themeMode',
      nuevoModo == ThemeMode.dark ? 'dark' : 'light',
    );
  }

  @override
  Widget build(BuildContext context) {
    final esOscuro = _modo == ThemeMode.dark;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MenteUAC',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _modo,
      home: LoginScreen(
        onAlternarTema: _alternarModo,
        esOscuro: esOscuro,
      ),
    );
  }
}