import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'login.dart';
import 'utils/colores.dart';
import 'utils/inactividad_controlador.dart';
import 'utils/tema_controlador.dart';

/// Clave global del Navigator: permite que InactividadControlador
/// redirija al login desde fuera del árbol de widgets.
final GlobalKey<NavigatorState> navegadorGlobal = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://cndpuyifzjlgnljoatxl.supabase.co',
    anonKey: 'sb_publishable_yIiaYE0_Rl-V_OB5NaqtYA_N6yk6Unt',
  );

  await TemaControlador.cargar();

  InactividadControlador.iniciar(navegadorGlobal);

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
          navigatorKey: navegadorGlobal,
          title: 'VilledaConstructions',
          debugShowCheckedModeBanner: false,
          themeMode: modoTema,
          builder: (context, child) {
            return Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (_) => InactividadControlador.registrarActividad(),
              onPointerMove: (_) => InactividadControlador.registrarActividad(),
              onPointerSignal: (_) =>
                  InactividadControlador.registrarActividad(),
              child: child ?? const SizedBox.shrink(),
            );
          },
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

            // Estilo explícito de los campos de texto: sin esto, Material 3
            // usa el azul generado del colorSchemeSeed para la etiqueta y
            // el borde al enfocar un campo, que en varias pantallas queda
            // poco legible sobre el fondo de la tarjeta.
            inputDecorationTheme: InputDecorationTheme(
              labelStyle: const TextStyle(color: Colores.textoSecundario),
              floatingLabelStyle: const TextStyle(
                color: Colores.primario,
                fontWeight: FontWeight.w600,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Colores.borde),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Colores.borde),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: Colores.primario,
                  width: 2,
                ),
              ),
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

            // Mismo problema que en el tema claro: sin esto, la etiqueta y
            // el borde al enfocar un campo usan un azul oscuro generado
            // por Material 3 que casi no se distingue sobre el fondo
            // oscuro de las tarjetas.
            inputDecorationTheme: InputDecorationTheme(
              labelStyle: const TextStyle(color: Colores.textoTerciario),
              floatingLabelStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Colores.bordeOscuro),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Colores.bordeOscuro),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Colors.white, width: 2),
              ),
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
