// Edge Function: arma el documento DTE de una factura interna.
//
// *** MODO SIMULADO ***
// Todavia no existe la documentacion oficial del Ministerio de
// Hacienda (esquema JSON exacto, catalogos, endpoints). Esta funcion
// arma un JSON de EJEMPLO con la forma general que va a tener un DTE,
// para poder probar el flujo completo de estados en la app sin
// depender de Hacienda. NINGUN dato de aqui debe usarse para un
// tramite real.
//
// TODO (bloqueado sin documentacion oficial):
// - Reemplazar la estructura de "datosSimulados" por el esquema JSON
//   real que exige Hacienda para cada tipo de DTE.
// - Determinar tipo_dte/version reales segun catalogo oficial.
// - Validar los datos obligatorios del emisor/receptor segun las
//   reglas oficiales antes de generar.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

Deno.serve(async (req) => {
  try {
    const { factura_id } = await req.json();

    if (!factura_id) {
      return new Response(
        JSON.stringify({ ok: false, error: "Falta factura_id" }),
        { status: 400, headers: { "Content-Type": "application/json" } },
      );
    }

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    const { data: factura, error: errorFactura } = await supabase
      .from("facturas")
      .select("*")
      .eq("id", factura_id)
      .single();

    if (errorFactura || !factura) {
      throw new Error("No se encontró la factura");
    }

    const { data: configuracion } = await supabase
      .from("configuracion")
      .select("*")
      .order("id")
      .limit(1)
      .maybeSingle();

    const ambiente = configuracion?.ambiente_dte ?? "pruebas";

    // *** SIMULADO: no es el JSON oficial de Hacienda ***
    const jsonSimulado = {
      _simulado: true,
      _nota: "Estructura de ejemplo, no es el esquema oficial de Hacienda",
      factura_numero: factura.numero,
      total: factura.total,
      fecha: factura.fecha,
      ambiente,
    };

    const { data: dte, error: errorInsert } = await supabase
      .from("dte_documents")
      .insert({
        factura_id,
        tipo_dte: "TODO-tipo-dte-oficial",
        version: "TODO-version-oficial",
        ambiente,
        estado: "GENERATED",
        json_generado: jsonSimulado,
        es_simulado: true,
      })
      .select()
      .single();

    if (errorInsert) throw errorInsert;

    await supabase.from("dte_eventos").insert({
      dte_id: dte.id,
      evento: "GENERATED",
      detalle: "Generado en modo simulado (sin conexión a Hacienda)",
    });

    return new Response(JSON.stringify({ ok: true, dte }), {
      headers: { "Content-Type": "application/json" },
    });
  } catch (e) {
    return new Response(JSON.stringify({ ok: false, error: String(e) }), {
      status: 500,
      headers: { "Content-Type": "application/json" },
    });
  }
});
