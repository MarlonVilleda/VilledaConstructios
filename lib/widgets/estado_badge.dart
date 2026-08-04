import 'package:flutter/material.dart';

/// Pill de estado con punto de color, con un mapeo de colores único
/// para toda la app (antes cada pantalla definía su propio colorEstado).
class EstadoBadge extends StatelessWidget {
  final String estado;

  const EstadoBadge({super.key, required this.estado});

  static const Map<String, Color> _colores = {
    "Pendiente": Color(0xffF59E0B),
    "Aprobada": Color(0xff22C55E),
    "Pagada": Color(0xff22C55E),
    "Facturada": Color(0xff2563EB),
    "En Proceso": Color(0xff2563EB),
    "Finalizado": Color(0xff22C55E),
    "Completado": Color(0xff22C55E),
    "Activo": Color(0xff22C55E),
    "Anulada": Color(0xffEF4444),
    "Cancelado": Color(0xffEF4444),
    "Vencido": Color(0xffEF4444),
    "Inactivo": Color(0xff94A3B8),
  };

  Color get _color => _colores[estado] ?? const Color(0xff64748B);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: _color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            estado,
            style: TextStyle(
              color: _color,
              fontWeight: FontWeight.bold,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}
