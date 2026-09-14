// Edge Function: firma y transmite un DTE a Hacienda.
//
// *** MODO SIMULADO ***
// No hay documentacion oficial todavia sobre:
// - el mecanismo/algoritmo de firma electronica
// - los endpoints de autenticacion y transmision (pruebas/produccion)
// - el formato exacto de la respuesta de Hacienda
//
// Por eso esta funcion NO se conecta a ningun servidor de Hacienda:
// solo simula una respuesta "autorizada" para poder probar el flujo
// de estados completo en la app (GENERATED -> SIGNED -> SENDING ->
// AUTHORIZED). Todo codigo generado aqui lleva el prefijo "SIMULADO-"
// para que sea imposible confundirlo con un documento real.
//
// TODO (bloqueado sin documentacion oficial):
// - Reemplazar la "firma" simulada por el mecanismo oficial.
// - Reemplazar la simulacion de transmisión por el cliente HTTP real
//   hacia el endpoint oficial de Hacienda (HaciendaDteClient), con
//   autenticación, timeout y reintentos controlados.
// - Procesar la respuesta real (sello de recepción, código y mensaje
//   de respuesta reales) en vez de los valores simulados de abajo.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

Deno.serve(async (req) => {
  try {
    const { dte_id } = await req.json();

    if (!dte_id) {
      return new Response(
        JSON.stringify({ ok: false, error: "Falta dte_id" }),
        { status: 400, headers: { "Content-Type": "application/json" } },
      );
    }

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    const { data: dte, error: errorDte } = await supabase
      .from("dte_documents")
      .select("*")
      .eq("id", dte_id)
      .single();

    if (errorDte || !dte) throw new Error("No se encontró el DTE");

    if (dte.estado !== "GENERATED") {
      throw new Error(
        `El DTE está en estado "${dte.estado}", no se puede transmitir`,
      );
    }

    // *** SIMULADO: no es una firma electrónica real ***
    const jsonFirmadoSimulado = {
      ...dte.json_generado,
      _firmado_simulado: true,
    };

    const codigoGeneracion = `SIMULADO-${crypto.randomUUID()}`;
    const numeroControl = `SIMULADO-${dte.id}`;
    const selloRecepcion = `SIMULADO-${crypto.randomUUID()}`;
    const ahora = new Date().toISOString();

    const { data: actualizado, error: errorUpdate } = await supabase
      .from("dte_documents")
      .update({
        json_firmado: jsonFirmadoSimulado,
        codigo_generacion: codigoGeneracion,
        numero_control: numeroControl,
        sello_recepcion: selloRecepcion,
        fecha_transmision: ahora,
        fecha_recepcion: ahora,
        codigo_respuesta: "SIMULADO-00",
        mensaje_respuesta:
          "Autorizado en modo simulado — no se transmitió a Hacienda real",
        estado: "AUTHORIZED",
      })
      .eq("id", dte_id)
      .select()
      .single();

    if (errorUpdate) throw errorUpdate;

    await supabase.from("dte_eventos").insert({
      dte_id,
      evento: "AUTHORIZED",
      detalle: "Autorizado en modo simulado (sin conexión a Hacienda)",
    });

    return new Response(JSON.stringify({ ok: true, dte: actualizado }), {
      headers: { "Content-Type": "application/json" },
    });
  } catch (e) {
    return new Response(JSON.stringify({ ok: false, error: String(e) }), {
      status: 500,
      headers: { "Content-Type": "application/json" },
    });
  }
});
