import 'dart:io';

import 'package:ceramicas_el_brazil/datos/repositorio_demo.dart';
import 'package:ceramicas_el_brazil/modelos.dart';
import 'package:ceramicas_el_brazil/pdf/cotizacion_pdf.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('genera PDF corto y largo (varias páginas)', () async {
    final repo = RepositorioDemo();
    final base = (await repo.cotizaciones()).first;
    final suc = (await repo.sucursales()).firstWhere((s) => s.id == base.sucursalId);
    final empresa = await repo.empresa();
    final corto = await generarCotizacionPdf(c: base, empresa: empresa, sucursal: suc);
    expect(corto.length, greaterThan(1000));

    final largo = Cotizacion(
      id: 'x', numero: 'CBC-000999', fecha: DateTime.now(), clienteId: base.clienteId,
      clienteNombre: base.clienteNombre, usuarioId: base.usuarioId, atendidoPor: base.atendidoPor,
      sucursalId: base.sucursalId,
      lineas: <LineaCotizacion>[for (var i = 0; i < 45; i++) ...base.lineas.map((l) => LineaCotizacion(
          productoId: l.productoId, codigo: l.codigo, descripcion: l.descripcion, unidad: l.unidad,
          cantidad: l.cantidad, cajas: l.cajas, precio: l.precio))].take(45).toList(),
    );
    final pdf = await generarCotizacionPdf(c: largo, empresa: empresa, sucursal: suc);
    final dir = Platform.environment['PDF_OUT'];
    if (dir != null) {
      File('$dir/corto.pdf').writeAsBytesSync(corto);
      File('$dir/largo.pdf').writeAsBytesSync(pdf);
    }
  });
}
