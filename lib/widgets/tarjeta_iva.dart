import 'package:flutter/material.dart';

import '../database.dart';
import '../models/factura.dart';
import '../models/gasto.dart';

/// Resumen de IVA del mes actual y recordatorio de declaración.
///
/// IVA Débito: se toma directo del campo `iva` de las facturas emitidas
/// este mes (ya calculado en cada factura).
///
/// IVA Crédito: los gastos del sistema son montos simples (recibos de
/// ferretería, etc.) sin desglose de IVA, así que se **estima**
/// asumiendo que el monto ya incluye IVA (monto * 0.13 / 1.13). Por
/// eso se marca como estimado y se recomienda confirmar con el
/// contador antes de declarar.
class TarjetaIva extends StatefulWidget {
  const TarjetaIva({super.key});

  @override
  State<TarjetaIva> createState() => _TarjetaIvaState();
}

class _TarjetaIvaState extends State<TarjetaIva> {
  bool cargando = true;

  double ventasDelMes = 0;
  double comprasDelMes = 0;
  double ivaDebito = 0;
  double ivaCredito = 0;

  @override
  void initState() {
    super.initState();
    cargarDatos();
  }

  Future<void> cargarDatos() async {
    try {
      final facturasDB = await DatabaseService.obtenerFacturas();
      final gastosDB = await DatabaseService.obtenerGastos();

      final facturas = facturasDB.map((e) => Factura.fromMap(e)).toList();
      final gastos = gastosDB.map((e) => Gasto.fromMap(e)).toList();

      final ahora = DateTime.now();
      final prefijoMes =
          "${ahora.year}-${ahora.month.toString().padLeft(2, '0')}";

      final facturasDelMes = facturas.where(
        (f) => f.fecha.startsWith(prefijoMes),
      );
      final gastosDelMes = gastos.where((g) => g.fecha.startsWith(prefijoMes));

      ventasDelMes = facturasDelMes.fold(0.0, (s, f) => s + f.subtotal);
      ivaDebito = facturasDelMes.fold(0.0, (s, f) => s + f.iva);

      comprasDelMes = gastosDelMes.fold(0.0, (s, g) => s + g.monto);
      ivaCredito = comprasDelMes * (0.13 / 1.13);
    } catch (e) {
      debugPrint(e.toString());
    }

    if (mounted) {
      setState(() {
        cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ivaNeto = ivaDebito - ivaCredito;
    final ahora = DateTime.now();
    final mesSiguiente = DateTime(ahora.year, ahora.month + 1, 10);
    final nombreMes = const [
      "enero",
      "febrero",
      "marzo",
      "abril",
      "mayo",
      "junio",
      "julio",
      "agosto",
      "septiembre",
      "octubre",
      "noviembre",
      "diciembre",
    ][mesSiguiente.month - 1];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: cargando
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 30),
                child: Center(child: CircularProgressIndicator()),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.receipt_long, color: Color(0xff8B5CF6)),
                      SizedBox(width: 10),
                      Text(
                        "Resumen de IVA (este mes)",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _metrica(
                        "IVA Débito",
                        "Ventas: \$${ventasDelMes.toStringAsFixed(2)}",
                        ivaDebito,
                        const Color(0xff2563EB),
                      ),
                      _metrica(
                        "IVA Crédito (estimado)",
                        "Compras: \$${comprasDelMes.toStringAsFixed(2)}",
                        ivaCredito,
                        const Color(0xff8B5CF6),
                      ),
                      _metrica(
                        "IVA Neto a Declarar",
                        ivaNeto >= 0 ? "A pagar" : "A favor",
                        ivaNeto.abs(),
                        ivaNeto >= 0
                            ? const Color(0xffEF4444)
                            : const Color(0xff22C55E),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xffFFFBEB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xffFDE68A)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: Color(0xffF59E0B),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "Recuerda declarar el IVA de este mes antes "
                            "del 10 de $nombreMes en el Ministerio de "
                            "Hacienda. El IVA crédito es una estimación "
                            "sobre tus gastos registrados; confirma las "
                            "cifras exactas con tu contador antes de "
                            "declarar.",
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xff92400E),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _metrica(String titulo, String subtitulo, double valor, Color color) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xffF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xffF1F5F9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xff64748B),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "\$${valor.toStringAsFixed(2)}",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitulo,
            style: const TextStyle(fontSize: 10, color: Color(0xff94A3B8)),
          ),
        ],
      ),
    );
  }
}
