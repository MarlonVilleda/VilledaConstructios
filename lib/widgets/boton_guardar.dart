import 'package:flutter/material.dart';

class BotonGuardar extends StatelessWidget {
  final VoidCallback onPressed;
  final String texto;

  const BotonGuardar({
    super.key,
    required this.onPressed,
    this.texto = "Guardar",
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton.icon(
        onPressed: onPressed,

        icon: const Icon(Icons.save),

        label: Text(
          texto,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),

        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xff163A5F),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
