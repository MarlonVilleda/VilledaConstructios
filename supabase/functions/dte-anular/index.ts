// Edge Function: anula (invalida) un DTE ya autorizado.
//
// *** MODO SIMULADO ***
// Falta la documentación oficial del proceso de invalidación de
// Hacienda. Esta función registra la intención de anulación
// localmente (nunca borra el DTE original) pero no transmite nada a
// Hacienda todavía.
//
// TODO (bloqueado sin documentación oficial):
// - Implementar el proceso oficial de invalidación/anulación.
// - Transmitir el documento de anulación a Hacienda y guardar su
//   respuesta real en vez del valor simulado de abajo.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

Deno.serve(async (req) => {
  try {
    const { dte_id, motivo, usuario } = await req.json();

    if (!dte_id || !motivo) {
      return new Response(
        JSON.stringify({ ok: false, error: "Falta dte_id o motivo" }),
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

    if (dte.estado !== "AUTHORIZED") {
      throw new Error(
        `El DTE está en estado "${dte.estado}", solo se puede anular uno autorizado`,
      );
    }

    const { data: anulacion, error: errorInsert } = await supabase
      .from("dte_anulaciones")
      .insert({
        dte_id,
        motivo,
        usuario: usuario ?? "desconocido",
        respuesta_hacienda: {
          _simulado: true,
          _nota: "No se transmitió a Hacienda: falta documentación oficial",
        },
        estado: "SIMULADO",
      })
      .select()
      .single();

    if (errorInsert) throw errorInsert;

    await supabase
      .from("dte_documents")
      .update({ estado: "CANCELLED" })
      .eq("id", dte_id);

    await supabase.from("dte_eventos").insert({
      dte_id,
      usuario: usuario ?? "desconocido",
      evento: "CANCELLED",
      detalle: `Anulado en modo simulado. Motivo: ${motivo}`,
    });

    return new Response(JSON.stringify({ ok: true, anulacion }), {
      headers: { "Content-Type": "application/json" },
    });
  } catch (e) {
    return new Response(JSON.stringify({ ok: false, error: String(e) }), {
      status: 500,
      headers: { "Content-Type": "application/json" },
    });
  }
});
