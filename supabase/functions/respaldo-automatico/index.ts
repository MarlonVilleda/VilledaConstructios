// Edge Function: genera un respaldo completo de la base de datos y lo
// guarda en el bucket de Storage "respaldos". Pensada para correr sola
// por un cron (ver el SQL de programación), no para que la use un
// usuario directamente.
//
// Usa las variables de entorno SUPABASE_URL y SUPABASE_SERVICE_ROLE_KEY,
// que Supabase inyecta automáticamente en cada Edge Function — no hace
// falta configurarlas a mano.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

// Mismas tablas que lib/backup/backup.dart en la app.
const TABLAS = [
  "clientes",
  "configuracion",
  "empleados",
  "productos",
  "categorias",
  "proveedores",
  "categorias_gasto",
  "proyectos",
  "gastos",
  "notas",
  "cotizaciones",
  "detalle_cotizacion",
  "facturas",
  "detalle_factura",
  "abonos_factura",
  "pagos",
  "deudas",
  "abonos_deuda",
  "alquileres",
  "pagos_alquiler",
  "por_cobrar",
  "abonos_por_cobrar",
];

Deno.serve(async () => {
  try {
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    const resultado: Record<string, unknown> = {};
    const fallidas: string[] = [];

    for (const tabla of TABLAS) {
      const { data, error } = await supabase.from(tabla).select("*");

      if (error) {
        resultado[tabla] = [];
        fallidas.push(tabla);
      } else {
        resultado[tabla] = data;
      }
    }

    const respaldo = {
      app: "constructora_villeda_erp",
      version: 1,
      generado: new Date().toISOString(),
      tablas_fallidas: fallidas,
      tablas: resultado,
    };

    const nombreArchivo = `respaldo_${
      new Date().toISOString().substring(0, 10)
    }.json`;

    const { error: errorSubida } = await supabase.storage
      .from("respaldos")
      .upload(nombreArchivo, JSON.stringify(respaldo, null, 2), {
        contentType: "application/json",
        upsert: true,
      });

    if (errorSubida) throw errorSubida;

    return new Response(
      JSON.stringify({ ok: true, archivo: nombreArchivo, fallidas }),
      { headers: { "Content-Type": "application/json" } },
    );
  } catch (e) {
    return new Response(
      JSON.stringify({ ok: false, error: String(e) }),
      { status: 500, headers: { "Content-Type": "application/json" } },
    );
  }
});
