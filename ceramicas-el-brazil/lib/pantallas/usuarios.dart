import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../estado.dart';
import '../modelos.dart';
import '../tema.dart';
import '../widgets/comunes.dart';

class Usuarios extends StatelessWidget {
  const Usuarios({super.key});

  static const _permisos = [
    ('Cotizar', [true, true, true, false, false]),
    ('Cambiar precios', [true, true, false, false, false]),
    ('Productos y catálogo', [true, true, false, false, false]),
    ('Inventario y lotes', [true, true, false, true, false]),
    ('Entregas', [true, true, false, true, true]),
    ('Roturas', [true, true, false, true, true]),
    ('Reportes', [true, true, false, false, false]),
    ('Usuarios y configuración', [true, false, false, false, false]),
    ('Ver todas las sucursales', [true, true, false, false, false]),
  ];

  @override
  Widget build(BuildContext context) {
    final e = context.watch<AppEstado>();

    final tabla = Tarjeta(
      titulo: 'Usuarios',
      accion: ElevatedButton.icon(
        onPressed: () => _editar(context),
        style: ElevatedButton.styleFrom(backgroundColor: Marca.amarillo, foregroundColor: Marca.navy),
        icon: const Icon(Icons.person_add_alt, size: 18),
        label: const Text('Nuevo usuario'),
      ),
      child: Tabla(
        columnas: const ['Nombre', 'Usuario', 'Rol', 'Sucursal', 'Estado', ''],
        flex: const [4, 2, 3, 3, 2, 1],
        filas: [
          for (final u in e.usuarios)
            [
              Row(children: [Avatar(u.iniciales), const SizedBox(width: 10), Expanded(child: Text(u.nombreCompleto, style: textoNegrita))]),
              Text(u.usuario, style: textoGris),
              Chip2.rol(u.rol),
              Text(u.rol == Rol.administrador ? 'Todas' : e.sucursal(u.sucursalId).nombre),
              u.activo ? Chip2('Activo', fondo: Marca.verdeClaro, color: Marca.verde) : Chip2('Inactivo', fondo: Marca.rojoClaro, color: Marca.rojo),
              IconButton(icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _editar(context, usuario: u)),
            ]
        ],
      ),
    );

    final permisos = Tarjeta(
      titulo: 'Permisos por rol',
      child: Tabla(
        columnas: const ['', 'Admin', 'Ing.', 'Vend.', 'Bod.', 'Rep.'],
        flex: const [5, 2, 2, 2, 2, 2],
        filas: [
          for (final p in _permisos)
            [
              Text(p.$1, style: const TextStyle(fontSize: 13)),
              for (final x in p.$2)
                Icon(x ? Icons.check_circle : Icons.remove, size: 18, color: x ? Marca.verde : const Color(0xFFCBD5E1)),
            ]
        ],
      ),
    );

    return LayoutBuilder(builder: (context, box) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: box.maxWidth > 1150
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(flex: 13, child: tabla),
                const SizedBox(width: 16),
                Expanded(flex: 9, child: permisos),
              ])
            : Column(children: [tabla, const SizedBox(height: 16), permisos]),
      );
    });
  }

  Future<void> _editar(BuildContext context, {Usuario? usuario}) async {
    final e = context.read<AppEstado>();
    final nombre = TextEditingController(text: usuario?.nombre);
    final apellido = TextEditingController(text: usuario?.apellido);
    final user = TextEditingController(text: usuario?.usuario);
    final clave = TextEditingController();
    var rol = usuario?.rol ?? Rol.vendedor;
    var suc = usuario?.sucursalId ?? e.sucursales.first.id;
    var activo = usuario?.activo ?? true;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(usuario == null ? 'Nuevo usuario' : 'Editar usuario'),
          content: SizedBox(
            width: 440,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Expanded(child: TextField(controller: nombre, decoration: const InputDecoration(labelText: 'Nombre'))),
                const SizedBox(width: 10),
                Expanded(child: TextField(controller: apellido, decoration: const InputDecoration(labelText: 'Apellido'))),
              ]),
              const SizedBox(height: 4),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('El nombre y apellido salen en "Atendido por" de la cotización.', style: textoGris),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: TextField(controller: user, decoration: const InputDecoration(labelText: 'Usuario'))),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: clave,
                    obscureText: true,
                    decoration: InputDecoration(labelText: usuario == null ? 'Contraseña' : 'Nueva contraseña (opcional)'),
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              DropdownButtonFormField<Rol>(
                value: rol,
                decoration: const InputDecoration(labelText: 'Rol'),
                items: [for (final r in Rol.values) DropdownMenuItem(value: r, child: Text(r.nombre))],
                onChanged: (v) => set(() => rol = v!),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: suc,
                decoration: const InputDecoration(labelText: 'Sucursal'),
                items: [for (final s in e.sucursales) DropdownMenuItem(value: s.id, child: Text(s.nombre))],
                onChanged: (v) => set(() => suc = v!),
              ),
              SwitchListTile(
                value: activo,
                onChanged: (v) => set(() => activo = v),
                title: const Text('Usuario activo'),
                contentPadding: EdgeInsets.zero,
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                if (nombre.text.trim().isEmpty || user.text.trim().isEmpty) return;
                if (usuario == null && clave.text.isEmpty) return;
                final u = usuario ??
                    Usuario(id: e.nuevoId(), nombre: '', apellido: '', usuario: '', clave: '', rol: rol, sucursalId: suc);
                u
                  ..nombre = nombre.text.trim()
                  ..apellido = apellido.text.trim()
                  ..usuario = user.text.trim()
                  ..rol = rol
                  ..sucursalId = suc
                  ..activo = activo;
                if (clave.text.isNotEmpty) u.clave = clave.text;
                await e.guardarUsuario(u);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}
