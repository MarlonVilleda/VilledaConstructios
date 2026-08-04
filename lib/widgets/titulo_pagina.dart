import 'package:flutter/material.dart';

class TituloPagina extends StatelessWidget {
  final String titulo;
  final String? subtitulo;

  const TituloPagina({super.key, required this.titulo, this.subtitulo});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.bold,
            color: Color(0xff163A5F),
          ),
        ),

        if (subtitulo != null) ...[
          const SizedBox(height: 5),

          Text(
            subtitulo!,
            style: const TextStyle(fontSize: 15, color: Colors.grey),
          ),
        ],

        const SizedBox(height: 8),

        const Divider(thickness: 1.2),
      ],
    );
  }
}
