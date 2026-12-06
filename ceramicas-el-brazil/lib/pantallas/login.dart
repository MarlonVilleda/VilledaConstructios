import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../estado.dart';
import '../tema.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final _usuario = TextEditingController();
  final _clave = TextEditingController();
  bool _ver = false;
  String? _error;
  bool _entrando = false;

  Future<void> _entrar() async {
    setState(() {
      _entrando = true;
      _error = null;
    });
    final ok = await context.read<AppEstado>().iniciarSesion(_usuario.text, _clave.text);
    if (!mounted) return;
    setState(() {
      _entrando = false;
      if (!ok) _error = 'Usuario o contraseña incorrectos';
    });
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    final formulario = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: AutofillGroup(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (ancho < 900) ...[
                Image.asset('assets/logo.png', height: 70),
                const SizedBox(height: 32),
              ],
              const Text('Iniciar sesión', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text('Ingresa con tu usuario asignado', style: TextStyle(color: Marca.gris, fontSize: 14)),
              const SizedBox(height: 24),
              TextField(
                controller: _usuario,
                autofillHints: const [AutofillHints.username],
                decoration: const InputDecoration(labelText: 'Usuario', prefixIcon: Icon(Icons.person_outline)),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _clave,
                obscureText: !_ver,
                autofillHints: const [AutofillHints.password],
                onSubmitted: (_) => _entrar(),
                decoration: InputDecoration(
                  labelText: 'Contraseña',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_ver ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    onPressed: () => setState(() => _ver = !_ver),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Marca.rojo, fontWeight: FontWeight.w600)),
              ],
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: _entrando ? null : _entrar,
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 18)),
                child: Text(_entrando ? 'Entrando…' : 'Entrar', style: const TextStyle(fontSize: 15)),
              ),
              const SizedBox(height: 16),
              const Text('¿Olvidaste tu contraseña? Pide al administrador que la restablezca.',
                  textAlign: TextAlign.center, style: TextStyle(color: Marca.gris, fontSize: 12.5)),
              const SizedBox(height: 28),
              const _UsuariosDemo(),
            ]),
          ),
        ),
      ),
    );

    return Scaffold(
      backgroundColor: Colors.white,
      body: ancho < 900
          ? formulario
          : Row(children: [
              Expanded(flex: 11, child: _PanelMarca()),
              Expanded(flex: 10, child: formulario),
            ]),
    );
  }
}

class _PanelMarca extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final lema = context.select<AppEstado, String>((e) => e.empresa.lema);
    return Container(
      color: Marca.navy,
      child: Stack(children: [
        Positioned(
          right: -140,
          bottom: -140,
          child: Transform.rotate(
            angle: 0.785,
            child: Opacity(
              opacity: 0.16,
              child: SizedBox(
                width: 460,
                height: 460,
                child: GridView.count(
                  crossAxisCount: 5,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (var i = 0; i < 25; i++)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: i % 3 == 2 ? Marca.amarillo : Marca.azul,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(72),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: Image.asset('assets/logo-blanco.png')),
            const SizedBox(height: 24),
            Text(lema, style: const TextStyle(color: Marca.menuTexto, fontSize: 20, fontStyle: FontStyle.italic)),
          ]),
        ),
      ]),
    );
  }
}

/// Ayuda solo para la versión de prueba: muestra los usuarios de ejemplo.
class _UsuariosDemo extends StatelessWidget {
  const _UsuariosDemo();

  @override
  Widget build(BuildContext context) {
    final usuarios = context.read<AppEstado>().usuarios;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Marca.ambarClaro, borderRadius: BorderRadius.circular(10)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Versión de prueba · usuarios de ejemplo (contraseña 1234)',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: Marca.ambar)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final u in usuarios)
            ActionChip(
              label: Text('${u.usuario} · ${u.rol.name}', style: const TextStyle(fontSize: 11.5)),
              visualDensity: VisualDensity.compact,
              backgroundColor: Colors.white,
              side: const BorderSide(color: Marca.linea),
              onPressed: () => context.read<AppEstado>().iniciarSesion(u.usuario, u.clave),
            ),
        ]),
      ]),
    );
  }
}
