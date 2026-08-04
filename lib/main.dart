import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'login.dart';
import 'utils/colores.dart';
import 'utils/tema_controlador.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://cndpuyifzjlgnljoatxl.supabase.co',
    anonKey: 'sb_publishable_yIiaYE0_Rl-V_OB5NaqtYA_N6yk6Unt',
  );

  await TemaControlador.cargar();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: TemaControlador.modo,
      builder: (context, modoTema, _) {
        return MaterialApp(
          title: 'Villeda Constructions',
          debugShowCheckedModeBanner: false,
          themeMode: modoTema,
          theme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: Colores.primario,
            scaffoldBackgroundColor: Colores.fondoClaro,

            // Estilo explícito para TODOS los botones de la app: evita
            // que Material 3 genere tonos de azul poco legibles.
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colores.primario,
                foregroundColor: Colors.white,
              ),
            ),
            filledButtonTheme: FilledButtonThemeData(
              style: FilledButton.styleFrom(
                backgroundColor: Colores.primario,
                foregroundColor: Colors.white,
              ),
            ),
            outlinedButtonTheme: OutlinedButtonThemeData(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colores.primario,
                side: const BorderSide(color: Colores.primario),
              ),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: Colores.primario),
            ),
            floatingActionButtonTheme: const FloatingActionButtonThemeData(
              backgroundColor: Colores.primario,
              foregroundColor: Colors.white,
            ),

            // Tarjetas planas con borde fino en vez de sombra pesada.
            cardTheme: CardThemeData(
              color: Colors.white,
              elevation: 0,
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Colores.borde),
              ),
            ),
          ),

          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            colorSchemeSeed: Colores.primario,
            scaffoldBackgroundColor: Colores.fondoOscuro,

            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colores.primario,
                foregroundColor: Colors.white,
              ),
            ),
            filledButtonTheme: FilledButtonThemeData(
              style: FilledButton.styleFrom(
                backgroundColor: Colores.primario,
                foregroundColor: Colors.white,
              ),
            ),
            outlinedButtonTheme: OutlinedButtonThemeData(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colores.bordeOscuro),
              ),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
            ),
            floatingActionButtonTheme: const FloatingActionButtonThemeData(
              backgroundColor: Colores.primario,
              foregroundColor: Colors.white,
            ),

            cardTheme: CardThemeData(
              color: Colores.superficieOscura,
              elevation: 0,
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Colores.bordeOscuro),
              ),
            ),

            dataTableTheme: const DataTableThemeData(
              headingRowColor: WidgetStatePropertyAll(Colores.superficieOscura),
            ),
          ),

          home: LoginPage(),
        );
      },
    );
  }
}
