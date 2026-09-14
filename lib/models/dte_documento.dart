/// Representa el documento tributario electrónico (DTE) de una
/// factura interna. Mientras no exista conexión real con el
/// Ministerio de Hacienda, [esSimulado] siempre es true y ningún dato
/// aquí debe usarse para un trámite real — ver
/// supabase/functions/dte-generar, dte-transmitir y dte-anular.
class DteDocumento {
  int? id;

  int facturaId;

  String? tipoDte;
  String? version;
  String? codigoGeneracion;
  String? numeroControl;

  String ambiente;
  String estado;

  String? selloRecepcion;
  String? codigoRespuesta;
  String? mensajeRespuesta;

  bool esSimulado;

  DteDocumento({
    this.id,
    required this.facturaId,
    this.tipoDte,
    this.version,
    this.codigoGeneracion,
    this.numeroControl,
    this.ambiente = "pruebas",
    this.estado = "DRAFT",
    this.selloRecepcion,
    this.codigoRespuesta,
    this.mensajeRespuesta,
    this.esSimulado = true,
  });

  factory DteDocumento.fromMap(Map<String, dynamic> map) {
    return DteDocumento(
      id: map["id"],
      facturaId: map["factura_id"],
      tipoDte: map["tipo_dte"],
      version: map["version"],
      codigoGeneracion: map["codigo_generacion"],
      numeroControl: map["numero_control"],
      ambiente: map["ambiente"] ?? "pruebas",
      estado: map["estado"] ?? "DRAFT",
      selloRecepcion: map["sello_recepcion"],
      codigoRespuesta: map["codigo_respuesta"],
      mensajeRespuesta: map["mensaje_respuesta"],
      esSimulado: map["es_simulado"] ?? true,
    );
  }
}
