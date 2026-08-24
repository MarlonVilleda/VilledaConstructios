import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'database.dart';
import 'models/producto.dart';
import 'utils/cache_local.dart';
import 'utils/cola_sincronizacion.dart';
import 'utils/colores.dart';
import 'utils/responsive.dart';

import 'widgets/boton_guardar.dart';
import 'widgets/titulo_pagina.dart';

class ProductoFormPage extends StatefulWidget {
  final Producto? producto;

  const ProductoFormPage({super.key, this.producto});

  @override
  State<ProductoFormPage> createState() => _ProductoFormPageState();
}

class _ProductoFormPageState extends State<ProductoFormPage> {
  final codigoController = TextEditingController();
  final nombreController = TextEditingController();
  final unidadController = TextEditingController();
  final precioCompraController = TextEditingController();
  final precioVentaController = TextEditingController();
  final stockController = TextEditingController();
  final stockMinimoController = TextEditingController(text: "0");
  final observacionesController = TextEditingController();

  bool guardando = false;
  bool editando = false;

  List<Map<String, dynamic>> categorias = [];
  String? categoriaSeleccionada;

  List<String> get nombresCategorias {
    final nombres = categorias.map((c) => c["nombre"].toString()).toList();

    if (categoriaSeleccionada != null &&
        !nombres.contains(categoriaSeleccionada)) {
      nombres.insert(0, categoriaSeleccionada!);
    }

    return nombres;
  }

  @override
  void initState() {
    super.initState();

    if (widget.producto != null) {
      editando = true;

      codigoController.text = widget.producto!.codigo;
      nombreController.text = widget.producto!.nombre;
      if (widget.producto!.categoria.isNotEmpty) {
        categoriaSeleccionada = widget.producto!.categoria;
      }
      unidadController.text = widget.producto!.unidad;
      precioCompraController.text = widget.producto!.precioCompra.toString();
      precioVentaController.text = widget.producto!.precioVenta.toString();
      stockController.text = widget.producto!.stock.toString();
      stockMinimoController.text = widget.producto!.stockMinimo.toString();
      observacionesController.text = widget.producto!.observaciones;
    } else {
      codigoController.text = "Generando...";
      cargarSiguienteCodigo();
    }

    cargarCategorias();
  }

  Future<void> cargarSiguienteCodigo() async {
    try {
      final productosDB = await DatabaseService.obtenerProductos();
      await CacheLocal.guardar('productos', productosDB);

      if (mounted) {
        setState(() {
          codigoController.text = (_mayorCodigo(productosDB) + 1).toString();
        });
      }
    } catch (e) {
      // Sin conexión: se calcula el siguiente código con la última
      // lista de productos guardada en este dispositivo.
      final cache = await CacheLocal.leer('productos');

      if (!mounted) return;

      if (cache != null) {
        setState(() {
          codigoController.text = (_mayorCodigo(cache) + 1).toString();
        });
      } else {
        codigoController.text = "";

        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(content: Text("No se pudo generar el código: $e")),
          );
      }
    }
  }

  int _mayorCodigo(List<Map<String, dynamic>> productosDB) {
    int mayor = 0;
    for (final p in productosDB) {
      final valor = int.tryParse((p["codigo"] ?? "").toString()) ?? 0;
      if (valor > mayor) mayor = valor;
    }
    return mayor;
  }

  Future<void> cargarCategorias() async {
    try {
      final datos = await DatabaseService.obtenerCategorias();
      await CacheLocal.guardar('categorias', datos);

      if (mounted) {
        setState(() {
          categorias = datos;
        });
      }
    } catch (e) {
      final cache = await CacheLocal.leer('categorias');

      if (!mounted) return;

      if (cache != null) {
        setState(() {
          categorias = cache;
        });
      } else {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(
                "No se pudieron cargar las categorías: $e. "
                "Verifica que la tabla 'categorias' exista en Supabase.",
              ),
            ),
          );
      }
    }
  }

  Future<void> agregarCategoria() async {
    final controller = TextEditingController();

    final nombre = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Nueva Categoría"),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: "Nombre"),
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text("Agregar"),
          ),
        ],
      ),
    );

    controller.dispose();

    if (nombre == null || nombre.isEmpty) return;

    try {
      await DatabaseService.insertarCategoria(nombre);

      final datos = await DatabaseService.obtenerCategorias();

      if (!mounted) return;

      setState(() {
        categorias = datos;
        categoriaSeleccionada = nombre;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text("No se pudo agregar la categoría: $e")),
        );
    }
  }

  Future<void> guardar() async {
    if (nombreController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Ingrese el nombre del producto")),
        );
      return;
    }

    final precioCompra = double.tryParse(precioCompraController.text) ?? 0;
    final precioVenta = double.tryParse(precioVentaController.text) ?? 0;
    final stock = double.tryParse(stockController.text) ?? 0;
    final stockMinimo = double.tryParse(stockMinimoController.text) ?? 0;

    if (precioCompra < 0 || precioVenta < 0 || stock < 0 || stockMinimo < 0) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text("Los precios y el stock no pueden ser negativos"),
          ),
        );
      return;
    }

    if (precioVenta > 0 && precioVenta < precioCompra) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              "Aviso: el precio de venta es menor al de compra",
            ),
          ),
        );
    }

    setState(() {
      guardando = true;
    });

    try {
      final producto = Producto(
        id: widget.producto?.id,
        codigo: codigoController.text.trim(),
        nombre: nombreController.text.trim(),
        categoria: categoriaSeleccionada ?? "",
        unidad: unidadController.text.trim(),
        precioCompra: precioCompra,
        precioVenta: precioVenta,
        stock: stock,
        stockMinimo: stockMinimo,
        observaciones: observacionesController.text.trim(),
      );

      final fueOffline = await ColaSincronizacion.intentarOEncolar(
        operacion: () => editando
            ? DatabaseService.actualizarProducto(
                producto.id!,
                producto.toMap(),
              )
            : DatabaseService.insertarProducto(producto.toMap()),
        tabla: 'productos',
        tipo: editando ? 'editar' : 'crear',
        datos: producto.toMap(),
        id: editando ? producto.id : null,
      );

      if (!mounted) return;

      if (fueOffline) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                "Sin conexión: se guardó en este dispositivo y se "
                "subirá automáticamente cuando haya señal",
              ),
            ),
          );
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }

    if (mounted) {
      setState(() {
        guardando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
        title: Text(editando ? "Editar Producto" : "Nuevo Producto"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Container(
            width: anchoTarjeta(context, 800),
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              color: context.colorFondoTarjeta,
              borderRadius: BorderRadius.circular(15),
              boxShadow: const [
                BoxShadow(blurRadius: 10, color: Colors.black12),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TituloPagina(
                  titulo: editando ? "Editar Producto" : "Nuevo Producto",
                  subtitulo: "Complete la información",
                ),

                const SizedBox(height: 25),

                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: codigoController,
                        readOnly: true,
                        enabled: false,
                        decoration: InputDecoration(
                          labelText: "Código",
                          helperText: "Generado automáticamente",
                          prefixIcon: const Icon(Icons.qr_code),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: nombreController,
                        decoration: InputDecoration(
                          labelText: "Nombre",
                          prefixIcon: const Icon(Icons.inventory_2),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                Row(
                  children: [
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: categoriaSeleccionada,
                              decoration: InputDecoration(
                                labelText: "Categoría",
                                prefixIcon: const Icon(Icons.category),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              hint: const Text("Seleccione"),
                              items: nombresCategorias.map((nombre) {
                                return DropdownMenuItem(
                                  value: nombre,
                                  child: Text(nombre),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  categoriaSeleccionada = value;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: "Agregar categoría",
                            onPressed: agregarCategoria,
                            icon: const Icon(Icons.add_circle),
                            color: Colores.primario,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: TextField(
                        controller: unidadController,
                        decoration: InputDecoration(
                          labelText: "Unidad",
                          prefixIcon: const Icon(Icons.straighten),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: precioCompraController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.deny(RegExp(r'-')),
                        ],
                        decoration: InputDecoration(
                          labelText: "Precio de Compra",
                          prefixIcon: const Icon(Icons.attach_money),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: TextField(
                        controller: precioVentaController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.deny(RegExp(r'-')),
                        ],
                        decoration: InputDecoration(
                          labelText: "Precio de Venta",
                          prefixIcon: const Icon(Icons.sell),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: TextField(
                        controller: stockController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.deny(RegExp(r'-')),
                        ],
                        decoration: InputDecoration(
                          labelText: "Stock",
                          prefixIcon: const Icon(Icons.numbers),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: 250,
                  child: TextField(
                    controller: stockMinimoController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.deny(RegExp(r'-')),
                    ],
                    decoration: InputDecoration(
                      labelText: "Stock mínimo",
                      helperText: "Para la alerta de stock bajo",
                      prefixIcon: const Icon(Icons.warning_amber),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                TextField(
                  controller: observacionesController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: "Observaciones",
                    prefixIcon: const Icon(Icons.description),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                if (guardando)
                  const Center(child: CircularProgressIndicator())
                else
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          icon: const Icon(Icons.close),
                          label: const Text("Cancelar"),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 50),
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: BotonGuardar(
                          texto: editando
                              ? "Actualizar Producto"
                              : "Guardar Producto",
                          onPressed: guardar,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    codigoController.dispose();
    nombreController.dispose();
    unidadController.dispose();
    precioCompraController.dispose();
    precioVentaController.dispose();
    stockController.dispose();
    stockMinimoController.dispose();
    observacionesController.dispose();
    super.dispose();
  }
}
