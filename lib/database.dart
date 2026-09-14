import 'package:supabase_flutter/supabase_flutter.dart';

import 'utils/sesion_actual.dart';

/// Capa de acceso a datos del ERP Constructora Villeda.
///
/// Envuelve el cliente de Supabase y expone métodos estáticos
/// usados por las páginas de la app (login, clientes, cotizaciones,
/// configuración, dashboard, etc.). Las tablas y columnas coinciden
/// con el esquema SQL del proyecto (usuarios, configuracion, clientes,
/// productos, empleados, pagos, proyectos, gastos, notas, cotizaciones,
/// detalle_cotizacion, facturas, detalle_factura).
class DatabaseService {
  static final SupabaseClient _client = Supabase.instance.client;

  //=========================================
  // HELPERS GENERICOS (usados por el dashboard)
  //=========================================

  /// Cuenta el total de filas de [tabla].
  static Future<int> contar(String tabla) async {
    final datos = await _client.from(tabla).select('id');
    return (datos as List).length;
  }

  //=========================================
  // AUDITORIA
  //=========================================

  /// Deja constancia en la tabla `auditoria` de quién hizo qué. Es
  /// "mejor esfuerzo": si la tabla todavía no existe (falta correr
  /// supabase_migracion_auditoria.sql) o no hay conexión, falla en
  /// silencio para no interrumpir la operación real que se está
  /// auditando.
  static Future<void> _registrarAuditoria(
    String accion,
    String tabla, {
    Object? registroId,
    String? detalle,
  }) async {
    try {
      await _client.from('auditoria').insert({
        'usuario': SesionActual.usuario.isEmpty
            ? 'desconocido'
            : SesionActual.usuario,
        'accion': accion,
        'tabla': tabla,
        'registro_id': registroId?.toString(),
        'detalle': detalle,
      });
    } catch (_) {
      // Ver comentario de arriba: no debe romper la operación principal.
    }
  }

  /// Lista de eventos de auditoría, del más reciente al más antiguo.
  static Future<List<Map<String, dynamic>>> obtenerAuditoria() async {
    final datos = await _client
        .from('auditoria')
        .select()
        .order('creado_en', ascending: false)
        .limit(500);

    return List<Map<String, dynamic>>.from(datos);
  }

  /// Suma la columna [columna] de todas las filas de [tabla].
  static Future<double> sumar(String tabla, String columna) async {
    final datos = await _client.from(tabla).select(columna);

    double total = 0;

    for (final fila in datos) {
      total += ((fila[columna] ?? 0) as num).toDouble();
    }

    return total;
  }

  //=========================================
  // LOGIN / USUARIOS
  //=========================================

  /// Verifica usuario y contraseña llamando a la función de Postgres
  /// `verificar_login`, que compara el hash en el servidor. El hash
  /// nunca viaja hacia el cliente.
  static Future<Map<String, dynamic>?> login(
    String usuario,
    String password,
  ) async {
    final datos = await _client.rpc(
      'verificar_login',
      params: {'p_usuario': usuario, 'p_password': password},
    );

    final lista = List<Map<String, dynamic>>.from(datos as List);

    if (lista.isEmpty) return null;

    return lista.first;
  }

  /// Verifica si ya existe un usuario con ese nombre, para avisar antes
  /// de intentar crearlo (crear_usuario RPC solo falla del lado del
  /// servidor, con un mensaje menos claro para el usuario final).
  ///
  /// Usa la función `existe_usuario` (requiere
  /// supabase_migracion_seguridad_usuarios.sql) en vez de leer la
  /// tabla "usuarios" directo, porque esa tabla ya no es accesible
  /// con la clave pública de la app.
  static Future<bool> existeUsuario(String usuario) async {
    try {
      final resultado = await _client.rpc(
        'existe_usuario',
        params: {'p_usuario': usuario},
      );

      return resultado == true;
    } catch (_) {
      // Todavía no se ha corrido supabase_migracion_seguridad_usuarios.sql:
      // se usa la consulta directa de antes (funciona igual mientras la
      // tabla no tenga RLS activado).
      final datos = await _client
          .from('usuarios')
          .select('usuario')
          .eq('usuario', usuario)
          .maybeSingle();

      return datos != null;
    }
  }

  /// Crea un usuario nuevo llamando a `crear_usuario`, que hashea la
  /// contraseña en el servidor antes de guardarla.
  static Future<void> crearUsuario(
    String nombre,
    String usuario,
    String password,
  ) async {
    await _client.rpc(
      'crear_usuario',
      params: {
        'p_nombre': nombre,
        'p_usuario': usuario,
        'p_password': password,
      },
    );
    _registrarAuditoria('crear', 'usuarios', detalle: usuario);
  }

  /// Lee el rol ("admin"/"empleado") de [usuario], sin tocar la función
  /// `verificar_login`. Si el usuario no tiene rol asignado, se asume
  /// "empleado" (menor privilegio) para no dejar acceso de
  /// administrador abierto por error.
  ///
  /// Usa la función `obtener_rol_usuario` (requiere
  /// supabase_migracion_seguridad_usuarios.sql) en vez de leer la
  /// tabla "usuarios" directo, porque esa tabla ya no es accesible
  /// con la clave pública de la app.
  static Future<String> obtenerRolUsuario(String usuario) async {
    try {
      final resultado = await _client.rpc(
        'obtener_rol_usuario',
        params: {'p_usuario': usuario},
      );

      return (resultado as String?) ?? 'empleado';
    } catch (_) {
      // Todavía no se ha corrido supabase_migracion_seguridad_usuarios.sql:
      // se usa la consulta directa de antes (funciona igual mientras la
      // tabla no tenga RLS activado).
      final datos = await _client
          .from('usuarios')
          .select('rol')
          .eq('usuario', usuario)
          .maybeSingle();

      return (datos?['rol'] as String?) ?? 'empleado';
    }
  }

  /// Cambia el rol de [usuarioObjetivo]. Exige la contraseña del admin
  /// que hace el cambio ([adminUsuario]/[adminPassword]) porque, desde
  /// supabase_migracion_seguridad_usuarios.sql, la tabla "usuarios" ya
  /// no admite un UPDATE directo con la clave pública: cualquiera que
  /// tuviera esa clave podía, antes, ascender a cualquier usuario a
  /// administrador sin pasar por la app.
  static Future<void> actualizarRolUsuario(
    String adminUsuario,
    String adminPassword,
    String usuarioObjetivo,
    String rolNuevo,
  ) async {
    await _client.rpc(
      'actualizar_rol_usuario',
      params: {
        'p_admin_usuario': adminUsuario,
        'p_admin_password': adminPassword,
        'p_usuario_objetivo': usuarioObjetivo,
        'p_rol_nuevo': rolNuevo,
      },
    );
    _registrarAuditoria(
      'cambiar_rol',
      'usuarios',
      registroId: usuarioObjetivo,
      detalle: "rol -> $rolNuevo",
    );
  }

  /// Lista de usuarios para la pantalla de gestión (sin la contraseña).
  ///
  /// Usa la función `obtener_usuarios_admin` (requiere
  /// supabase_migracion_seguridad_usuarios.sql) en vez de leer la
  /// tabla "usuarios" directo, porque esa tabla ya no es accesible
  /// con la clave pública de la app.
  static Future<List<Map<String, dynamic>>> obtenerUsuarios() async {
    try {
      final datos = await _client.rpc('obtener_usuarios_admin');

      return List<Map<String, dynamic>>.from(datos as List);
    } catch (_) {
      // Todavía no se ha corrido supabase_migracion_seguridad_usuarios.sql:
      // se usa la consulta directa de antes (funciona igual mientras la
      // tabla no tenga RLS activado).
      final datos = await _client
          .from('usuarios')
          .select('id, nombre, usuario, rol')
          .order('nombre');

      return List<Map<String, dynamic>>.from(datos);
    }
  }

  /// true si el usuario está temporalmente bloqueado por demasiados
  /// intentos fallidos de login. Requiere haber corrido
  /// supabase_migracion_login_seguro.sql; si esa función todavía no
  /// existe, se asume que no hay bloqueo (no bloquear por error).
  static Future<bool> usuarioBloqueado(String usuario) async {
    try {
      final resultado = await _client.rpc(
        'usuario_bloqueado',
        params: {'p_usuario': usuario},
      );
      return resultado == true;
    } catch (_) {
      return false;
    }
  }

  /// Suma un intento fallido de login. Silencioso si la migración de
  /// intentos/bloqueo todavía no se ha corrido.
  static Future<void> registrarIntentoFallido(String usuario) async {
    try {
      await _client.rpc(
        'registrar_intento_fallido',
        params: {'p_usuario': usuario},
      );
    } catch (_) {
      // Falta correr la migración: no se cuenta el intento.
    }
  }

  /// Limpia el contador de intentos fallidos tras un login exitoso.
  static Future<void> resetearIntentosLogin(String usuario) async {
    try {
      await _client.rpc(
        'resetear_intentos_login',
        params: {'p_usuario': usuario},
      );
    } catch (_) {
      // Falta correr la migración: no hay nada que limpiar todavía.
    }
  }

  /// Resetea la contraseña de [usuario] sin necesidad de correo
  /// (pensado para que un admin lo haga desde Gestión de Usuarios).
  static Future<void> resetearPassword(
    String usuario,
    String passwordNueva,
  ) async {
    await _client.rpc(
      'resetear_password',
      params: {'p_usuario': usuario, 'p_password_nueva': passwordNueva},
    );
    _registrarAuditoria('resetear_password', 'usuarios', registroId: usuario);
  }

  /// true si a [usuario] le resetearon la contraseña y todavía no ha
  /// puesto una propia (requiere
  /// supabase_migracion_forzar_cambio_password.sql; si no existe, se
  /// asume que no hay que forzar nada).
  static Future<bool> debeCambiarPassword(String usuario) async {
    try {
      final resultado = await _client.rpc(
        'usuario_debe_cambiar_password',
        params: {'p_usuario': usuario},
      );
      return resultado == true;
    } catch (_) {
      return false;
    }
  }

  /// La propia persona pone su contraseña definitiva después de un
  /// reseteo del admin (limpia la marca de "debe cambiar").
  static Future<void> cambiarPasswordPropia(
    String usuario,
    String passwordNueva,
  ) async {
    await _client.rpc(
      'cambiar_password_propia',
      params: {'p_usuario': usuario, 'p_password_nueva': passwordNueva},
    );
    _registrarAuditoria(
      'cambiar_password_propia',
      'usuarios',
      registroId: usuario,
    );
  }

  //=========================================
  // CONFIGURACION
  //=========================================

  static Future<Map<String, dynamic>?> obtenerConfiguracion() async {
    final datos = await _client
        .from('configuracion')
        .select()
        .order('id')
        .limit(1);

    if (datos.isEmpty) return null;

    return datos.first;
  }

  static Future<void> guardarConfiguracion(Map<String, dynamic> datos) async {
    await _client.from('configuracion').upsert(datos);
  }

  //=========================================
  // CLIENTES
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerClientes() async {
    final datos = await _client.from('clientes').select().order('nombre');

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<Map<String, dynamic>?> obtenerClientePorId(int id) async {
    final datos = await _client
        .from('clientes')
        .select()
        .eq('id', id)
        .maybeSingle();

    return datos;
  }

  static Future<void> insertarCliente(Map<String, dynamic> datos) async {
    await _client.from('clientes').insert(datos);
    _registrarAuditoria('crear', 'clientes', detalle: datos['nombre']?.toString());
  }

  static Future<void> actualizarCliente(
    int id,
    Map<String, dynamic> datos,
  ) async {
    await _client.from('clientes').update(datos).eq('id', id);
    _registrarAuditoria('editar', 'clientes', registroId: id);
  }

  static Future<void> eliminarCliente(int id) async {
    await _client.from('clientes').delete().eq('id', id);
    _registrarAuditoria('eliminar', 'clientes', registroId: id);
  }

  //=========================================
  // PRODUCTOS
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerProductos() async {
    final datos = await _client.from('productos').select().order('nombre');

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarProducto(Map<String, dynamic> datos) async {
    await _client.from('productos').insert(datos);
    _registrarAuditoria('crear', 'productos', detalle: datos['nombre']?.toString());
  }

  static Future<void> actualizarProducto(
    int id,
    Map<String, dynamic> datos,
  ) async {
    await _client.from('productos').update(datos).eq('id', id);
    _registrarAuditoria(
      'editar',
      'productos',
      registroId: id,
      detalle: "precio -> ${datos['precio']}",
    );
  }

  static Future<void> eliminarProducto(int id) async {
    await _client.from('productos').delete().eq('id', id);
    _registrarAuditoria('eliminar', 'productos', registroId: id);
  }

  //=========================================
  // CATEGORIAS DE PRODUCTO
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerCategorias() async {
    final datos = await _client.from('categorias').select().order('nombre');

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarCategoria(String nombre) async {
    await _client.from('categorias').insert({"nombre": nombre});
  }

  //=========================================
  // PROVEEDORES (solo nombre)
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerProveedores() async {
    final datos = await _client.from('proveedores').select().order('nombre');

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarProveedor(String nombre) async {
    await _client.from('proveedores').insert({"nombre": nombre});
  }

  //=========================================
  // CATEGORIAS DE GASTO (solo nombre)
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerCategoriasGasto() async {
    final datos = await _client
        .from('categorias_gasto')
        .select()
        .order('nombre');

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarCategoriaGasto(String nombre) async {
    await _client.from('categorias_gasto').insert({"nombre": nombre});
  }

  //=========================================
  // EMPLEADOS
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerEmpleados() async {
    final datos = await _client.from('empleados').select().order('nombre');

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarEmpleado(Map<String, dynamic> datos) async {
    await _client.from('empleados').insert(datos);
    _registrarAuditoria('crear', 'empleados', detalle: datos['nombre']?.toString());
  }

  static Future<void> actualizarEmpleado(
    int id,
    Map<String, dynamic> datos,
  ) async {
    await _client.from('empleados').update(datos).eq('id', id);
    _registrarAuditoria('editar', 'empleados', registroId: id);
  }

  static Future<void> eliminarEmpleado(int id) async {
    await _client.from('empleados').delete().eq('id', id);
    _registrarAuditoria('eliminar', 'empleados', registroId: id);
  }

  //=========================================
  // PAGOS (planilla de empleados)
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerPagos(int empleadoId) async {
    final datos = await _client
        .from('pagos')
        .select()
        .eq('empleado_id', empleadoId)
        .order('fecha_pago', ascending: false);

    return List<Map<String, dynamic>>.from(datos);
  }

  /// Todos los pagos de todos los empleados (para el reporte de nómina).
  static Future<List<Map<String, dynamic>>> obtenerTodosPagos() async {
    final datos = await _client
        .from('pagos')
        .select()
        .order('fecha_pago', ascending: false);

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarPago(Map<String, dynamic> datos) async {
    await _client.from('pagos').insert(datos);
    _registrarAuditoria('crear', 'pagos', detalle: "total: ${datos['total']}");
  }

  static Future<void> actualizarPago(int id, Map<String, dynamic> datos) async {
    await _client.from('pagos').update(datos).eq('id', id);
    _registrarAuditoria('editar', 'pagos', registroId: id);
  }

  static Future<void> eliminarPago(int id) async {
    await _client.from('pagos').delete().eq('id', id);
    _registrarAuditoria('eliminar', 'pagos', registroId: id);
  }

  //=========================================
  // PROYECTOS
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerProyectos() async {
    final datos = await _client.from('proyectos').select().order('nombre');

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<Map<String, dynamic>?> obtenerProyectoPorId(int id) async {
    final datos = await _client
        .from('proyectos')
        .select()
        .eq('id', id)
        .maybeSingle();

    return datos;
  }

  static Future<void> insertarProyecto(Map<String, dynamic> datos) async {
    await _client.from('proyectos').insert(datos);
    _registrarAuditoria('crear', 'proyectos', detalle: datos['nombre']?.toString());
  }

  static Future<void> actualizarProyecto(
    int id,
    Map<String, dynamic> datos,
  ) async {
    await _client.from('proyectos').update(datos).eq('id', id);
    _registrarAuditoria('editar', 'proyectos', registroId: id);
  }

  static Future<void> eliminarProyecto(int id) async {
    await _client.from('proyectos').delete().eq('id', id);
    _registrarAuditoria('eliminar', 'proyectos', registroId: id);
  }

  //=========================================
  // GASTOS
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerGastos({
    int? proyectoId,
  }) async {
    final List<dynamic> datos;

    if (proyectoId != null) {
      datos = await _client
          .from('gastos')
          .select()
          .eq('proyecto_id', proyectoId)
          .order('fecha', ascending: false);
    } else {
      datos = await _client
          .from('gastos')
          .select()
          .order('fecha', ascending: false);
    }

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarGasto(Map<String, dynamic> datos) async {
    await _client.from('gastos').insert(datos);
    _registrarAuditoria('crear', 'gastos', detalle: "monto: ${datos['monto']}");
  }

  static Future<void> actualizarGasto(
    int id,
    Map<String, dynamic> datos,
  ) async {
    await _client.from('gastos').update(datos).eq('id', id);
    _registrarAuditoria('editar', 'gastos', registroId: id);
  }

  static Future<void> eliminarGasto(int id) async {
    await _client.from('gastos').delete().eq('id', id);
    _registrarAuditoria('eliminar', 'gastos', registroId: id);
  }

  //=========================================
  // NOTAS DE PROYECTO
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerNotas(int proyectoId) async {
    final datos = await _client
        .from('notas')
        .select()
        .eq('proyecto_id', proyectoId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarNota(Map<String, dynamic> datos) async {
    await _client.from('notas').insert(datos);
  }

  static Future<void> eliminarNota(int id) async {
    await _client.from('notas').delete().eq('id', id);
  }

  //=========================================
  // COTIZACIONES
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerCotizaciones() async {
    final datos = await _client
        .from('cotizaciones')
        .select()
        .order('id', ascending: false);

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarCotizacion(Map<String, dynamic> datos) async {
    await _client.from('cotizaciones').insert(datos);
    _registrarAuditoria(
      'crear',
      'cotizaciones',
      detalle: datos['numero']?.toString(),
    );
  }

  static Future<void> actualizarCotizacion(
    int id,
    Map<String, dynamic> datos,
  ) async {
    await _client.from('cotizaciones').update(datos).eq('id', id);
    _registrarAuditoria('editar', 'cotizaciones', registroId: id);
  }

  static Future<void> eliminarCotizacion(int id) async {
    // El detalle se elimina en cascada según el esquema (ON DELETE CASCADE),
    // pero lo borramos explícitamente para no depender de eso.
    await _client.from('detalle_cotizacion').delete().eq('cotizacion_id', id);
    await _client.from('cotizaciones').delete().eq('id', id);
    _registrarAuditoria('eliminar', 'cotizaciones', registroId: id);
  }

  //=========================================
  // DETALLE DE COTIZACION
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerDetalleCotizacion(
    int cotizacionId,
  ) async {
    final datos = await _client
        .from('detalle_cotizacion')
        .select()
        .eq('cotizacion_id', cotizacionId);

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarDetalleCotizacion(
    Map<String, dynamic> datos,
  ) async {
    await _client.from('detalle_cotizacion').insert(datos);
  }

  static Future<void> eliminarDetalleCotizacion(int cotizacionId) async {
    await _client
        .from('detalle_cotizacion')
        .delete()
        .eq('cotizacion_id', cotizacionId);
  }

  //=========================================
  // FACTURAS
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerFacturas() async {
    final datos = await _client
        .from('facturas')
        .select()
        .order('id', ascending: false);

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarFactura(Map<String, dynamic> datos) async {
    await _client.from('facturas').insert(datos);
    _registrarAuditoria('crear', 'facturas', detalle: datos['numero']?.toString());
  }

  static Future<void> actualizarFactura(
    int id,
    Map<String, dynamic> datos,
  ) async {
    await _client.from('facturas').update(datos).eq('id', id);
    _registrarAuditoria(
      'editar',
      'facturas',
      registroId: id,
      detalle: datos['estado']?.toString(),
    );
  }

  static Future<void> eliminarFactura(int id) async {
    await _client.from('detalle_factura').delete().eq('factura_id', id);
    await _client.from('facturas').delete().eq('id', id);
    _registrarAuditoria('eliminar', 'facturas', registroId: id);
  }

  //=========================================
  // DETALLE DE FACTURA
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerDetalleFactura(
    int facturaId,
  ) async {
    final datos = await _client
        .from('detalle_factura')
        .select()
        .eq('factura_id', facturaId);

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarDetalleFactura(Map<String, dynamic> datos) async {
    await _client.from('detalle_factura').insert(datos);
  }

  static Future<void> eliminarDetalleFactura(int facturaId) async {
    await _client.from('detalle_factura').delete().eq('factura_id', facturaId);
  }

  //=========================================
  // ABONOS DE FACTURA
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerAbonos() async {
    final datos = await _client.from('abonos_factura').select();

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<List<Map<String, dynamic>>> obtenerAbonosPorFactura(
    int facturaId,
  ) async {
    final datos = await _client
        .from('abonos_factura')
        .select()
        .eq('factura_id', facturaId)
        .order('fecha');

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarAbono(Map<String, dynamic> datos) async {
    await _client.from('abonos_factura').insert(datos);
    _registrarAuditoria(
      'crear',
      'abonos_factura',
      registroId: datos['factura_id'],
      detalle: "monto: ${datos['monto']}",
    );
  }

  static Future<void> eliminarAbono(int id) async {
    await _client.from('abonos_factura').delete().eq('id', id);
    _registrarAuditoria('eliminar', 'abonos_factura', registroId: id);
  }

  //=========================================
  // DEUDAS (cuentas por pagar) Y SUS ABONOS
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerDeudas() async {
    final datos = await _client
        .from('deudas')
        .select()
        .order('fecha', ascending: false);

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarDeuda(Map<String, dynamic> datos) async {
    await _client.from('deudas').insert(datos);
    _registrarAuditoria(
      'crear',
      'deudas',
      detalle: datos['acreedor']?.toString(),
    );
  }

  static Future<void> actualizarDeuda(
    int id,
    Map<String, dynamic> datos,
  ) async {
    await _client.from('deudas').update(datos).eq('id', id);
    _registrarAuditoria('editar', 'deudas', registroId: id);
  }

  static Future<void> eliminarDeuda(int id) async {
    await _client.from('deudas').delete().eq('id', id);
    _registrarAuditoria('eliminar', 'deudas', registroId: id);
  }

  static Future<List<Map<String, dynamic>>> obtenerAbonosDeuda() async {
    final datos = await _client.from('abonos_deuda').select();

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<List<Map<String, dynamic>>> obtenerAbonosPorDeuda(
    int deudaId,
  ) async {
    final datos = await _client
        .from('abonos_deuda')
        .select()
        .eq('deuda_id', deudaId)
        .order('fecha');

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarAbonoDeuda(Map<String, dynamic> datos) async {
    await _client.from('abonos_deuda').insert(datos);
    _registrarAuditoria(
      'crear',
      'abonos_deuda',
      registroId: datos['deuda_id'],
      detalle: "monto: ${datos['monto']}",
    );
  }

  static Future<void> eliminarAbonoDeuda(int id) async {
    await _client.from('abonos_deuda').delete().eq('id', id);
    _registrarAuditoria('eliminar', 'abonos_deuda', registroId: id);
  }

  //=========================================
  // DTE (Facturación Electrónica) -- MODO SIMULADO
  //=========================================
  // Todavía no hay conexión real con el Ministerio de Hacienda: falta
  // la documentación oficial (esquema JSON, endpoints, firma). Estos
  // métodos solo leen/disparan el flujo de prueba de las Edge
  // Functions dte-generar/dte-transmitir/dte-anular. Ver el comentario
  // en cada una de esas funciones antes de usarlas para algo real.

  /// El DTE más reciente de una factura (null si nunca se generó).
  static Future<Map<String, dynamic>?> obtenerDteDeFactura(
    int facturaId,
  ) async {
    final datos = await _client
        .from('dte_documents')
        .select()
        .eq('factura_id', facturaId)
        .order('creado_en', ascending: false)
        .limit(1);

    if (datos.isEmpty) return null;
    return datos.first;
  }

  static Future<Map<String, dynamic>> generarDte(int facturaId) async {
    final respuesta = await _client.functions.invoke(
      'dte-generar',
      body: {'factura_id': facturaId},
    );

    final datos = respuesta.data as Map<String, dynamic>;
    if (datos['ok'] != true) {
      throw Exception(datos['error'] ?? 'No se pudo generar el DTE');
    }

    return datos['dte'] as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> transmitirDte(int dteId) async {
    final respuesta = await _client.functions.invoke(
      'dte-transmitir',
      body: {'dte_id': dteId},
    );

    final datos = respuesta.data as Map<String, dynamic>;
    if (datos['ok'] != true) {
      throw Exception(datos['error'] ?? 'No se pudo transmitir el DTE');
    }

    return datos['dte'] as Map<String, dynamic>;
  }

  static Future<void> anularDte(int dteId, String motivo) async {
    final respuesta = await _client.functions.invoke(
      'dte-anular',
      body: {
        'dte_id': dteId,
        'motivo': motivo,
        'usuario': SesionActual.usuario,
      },
    );

    final datos = respuesta.data as Map<String, dynamic>;
    if (datos['ok'] != true) {
      throw Exception(datos['error'] ?? 'No se pudo anular el DTE');
    }
  }

  //=========================================
  // POR COBRAR (dinero que te deben) Y SUS ABONOS
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerPorCobrar() async {
    final datos = await _client
        .from('por_cobrar')
        .select()
        .order('fecha', ascending: false);

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarPorCobrar(Map<String, dynamic> datos) async {
    await _client.from('por_cobrar').insert(datos);
    _registrarAuditoria(
      'crear',
      'por_cobrar',
      detalle: datos['deudor']?.toString(),
    );
  }

  static Future<void> actualizarPorCobrar(
    int id,
    Map<String, dynamic> datos,
  ) async {
    await _client.from('por_cobrar').update(datos).eq('id', id);
    _registrarAuditoria('editar', 'por_cobrar', registroId: id);
  }

  static Future<void> eliminarPorCobrar(int id) async {
    await _client.from('por_cobrar').delete().eq('id', id);
    _registrarAuditoria('eliminar', 'por_cobrar', registroId: id);
  }

  static Future<List<Map<String, dynamic>>> obtenerAbonosPorCobrar() async {
    final datos = await _client.from('abonos_por_cobrar').select();

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<List<Map<String, dynamic>>> obtenerAbonosPorCuenta(
    int cuentaId,
  ) async {
    final datos = await _client
        .from('abonos_por_cobrar')
        .select()
        .eq('cuenta_id', cuentaId)
        .order('fecha');

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarAbonoPorCobrar(
    Map<String, dynamic> datos,
  ) async {
    await _client.from('abonos_por_cobrar').insert(datos);
    _registrarAuditoria(
      'crear',
      'abonos_por_cobrar',
      registroId: datos['cuenta_id'],
      detalle: "monto: ${datos['monto']}",
    );
  }

  static Future<void> eliminarAbonoPorCobrar(int id) async {
    await _client.from('abonos_por_cobrar').delete().eq('id', id);
    _registrarAuditoria('eliminar', 'abonos_por_cobrar', registroId: id);
  }

  //=========================================
  // ALQUILERES (por proyecto) Y SUS PAGOS
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerAlquileres() async {
    final datos = await _client
        .from('alquileres')
        .select()
        .order('activo', ascending: false)
        .order('descripcion');

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarAlquiler(Map<String, dynamic> datos) async {
    await _client.from('alquileres').insert(datos);
    _registrarAuditoria(
      'crear',
      'alquileres',
      detalle: datos['descripcion']?.toString(),
    );
  }

  static Future<void> actualizarAlquiler(
    int id,
    Map<String, dynamic> datos,
  ) async {
    await _client.from('alquileres').update(datos).eq('id', id);
    _registrarAuditoria('editar', 'alquileres', registroId: id);
  }

  static Future<void> eliminarAlquiler(int id) async {
    await _client.from('alquileres').delete().eq('id', id);
    _registrarAuditoria('eliminar', 'alquileres', registroId: id);
  }

  static Future<List<Map<String, dynamic>>> obtenerPagosAlquiler() async {
    final datos = await _client.from('pagos_alquiler').select();

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<List<Map<String, dynamic>>> obtenerPagosPorAlquiler(
    int alquilerId,
  ) async {
    final datos = await _client
        .from('pagos_alquiler')
        .select()
        .eq('alquiler_id', alquilerId)
        .order('fecha', ascending: false);

    return List<Map<String, dynamic>>.from(datos);
  }

  /// Registra el pago de un mes de alquiler. Esto crea DOS registros:
  /// un gasto normal (ligado al mismo proyecto del alquiler, para que
  /// se descuente de ese proyecto igual que cualquier otro gasto) y el
  /// pago de alquiler que queda enlazado a ese gasto, para llevar el
  /// historial de qué meses ya se pagaron.
  static Future<void> registrarPagoAlquiler({
    required int alquilerId,
    required int? proyectoId,
    required String descripcion,
    required String proveedor,
    required double monto,
    required String fecha,
    String observaciones = "",
  }) async {
    final gastoInsertado = await _client
        .from('gastos')
        .insert({
          'proyecto_id': proyectoId,
          'categoria': 'Alquiler',
          'descripcion': descripcion,
          'proveedor': proveedor,
          'monto': monto,
          'fecha': fecha,
          'observaciones': observaciones,
        })
        .select('id')
        .single();

    await _client.from('pagos_alquiler').insert({
      'alquiler_id': alquilerId,
      'gasto_id': gastoInsertado['id'],
      'monto': monto,
      'fecha': fecha,
      'observaciones': observaciones,
    });

    _registrarAuditoria(
      'crear',
      'pagos_alquiler',
      registroId: alquilerId,
      detalle: "monto: $monto",
    );
  }

  /// Elimina un pago de alquiler junto con el gasto que generó, para
  /// que no quede un gasto "huérfano" contando en el proyecto.
  static Future<void> eliminarPagoAlquiler(int id, int? gastoId) async {
    await _client.from('pagos_alquiler').delete().eq('id', id);

    if (gastoId != null) {
      try {
        await _client.from('gastos').delete().eq('id', gastoId);
      } catch (_) {
        // El pago de alquiler ya se borró; si el gasto ligado falla al
        // borrarse (por ejemplo, ya no existe), no se detiene por eso.
      }
    }

    _registrarAuditoria('eliminar', 'pagos_alquiler', registroId: id);
  }

  //=========================================
  // GENERICOS PARA BACKUP / RESTAURACION
  //=========================================

  /// Lee todas las filas de [tabla] tal cual están en la base de datos.
  static Future<List<Map<String, dynamic>>> obtenerTabla(String tabla) async {
    final datos = await _client.from(tabla).select();
    return List<Map<String, dynamic>>.from(datos);
  }

  /// Inserta o actualiza (por `id`) las filas de [filas] en [tabla].
  /// Usado por la restauración de respaldos: no borra nada que ya
  /// exista, solo agrega o sobrescribe los registros del respaldo.
  static Future<void> restaurarTabla(
    String tabla,
    List<Map<String, dynamic>> filas,
  ) async {
    if (filas.isEmpty) return;
    await _client.from(tabla).upsert(filas);
  }
}
