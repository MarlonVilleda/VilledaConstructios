import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'datos/repositorio_demo.dart';
import 'estado.dart';
import 'pantallas/login.dart';
import 'pantallas/shell.dart';
import 'tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');

  // Hoy: datos de ejemplo. Cuando exista la base en Supabase se cambia
  // RepositorioDemo() por RepositorioSupabase(...) y listo.
  final estado = AppEstado(RepositorioDemo());
  await estado.cargar();

  runApp(ChangeNotifierProvider.value(value: estado, child: const App()));
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    final conSesion = context.select<AppEstado, bool>((e) => e.usuario != null);
    return MaterialApp(
      title: 'Cerámicas El Brazil',
      debugShowCheckedModeBanner: false,
      theme: temaApp(),
      locale: const Locale('es'),
      supportedLocales: const [Locale('es'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: conSesion ? const Shell() : const Login(),
    );
  }
}
