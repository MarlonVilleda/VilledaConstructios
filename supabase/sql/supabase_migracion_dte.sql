-- =========================================================
-- MIGRACION: arquitectura para Facturacion Electronica (DTE)
-- =========================================================
-- Correr manualmente en el SQL Editor de Supabase.
--
-- IMPORTANTE: esto NO conecta con el Ministerio de Hacienda todavia.
-- Solo prepara la estructura (tablas + seguridad) para cuando llegue
-- la documentacion oficial y las credenciales reales. Mientras tanto,
-- las Edge Functions dte-generar/dte-transmitir/dte-anular trabajan
-- en modo SIMULADO (generan datos de prueba, nunca hablan con
-- Hacienda) -- se explica en cada archivo de supabase/functions/.
--
-- Seguridad: igual que se hizo con "usuarios" y "respaldos", estas
-- tablas quedan con RLS activado. Los datos NO sensibles (estado del
-- DTE, numero de control, etc.) se pueden LEER con la clave publica
-- de la app, para que Flutter muestre el estado. Pero solo las Edge
-- Functions (que usan la llave de servicio, nunca expuesta a Flutter)
-- pueden CREAR o MODIFICAR estos registros -- así, aunque alguien
-- tenga la clave publica, no puede fabricar un DTE falso ni cambiar
-- su estado a mano.

create table if not exists dte_documents (
  id bigint generated always as identity primary key,
  factura_id bigint not null references facturas(id),
  tipo_dte text,
  version text,
  codigo_generacion text,
  numero_control text,
  ambiente text not null default 'pruebas',
  estado text not null default 'DRAFT',
  json_generado jsonb,
  json_firmado jsonb,
  sello_recepcion text,
  fecha_transmision timestamptz,
  fecha_recepcion timestamptz,
  codigo_respuesta text,
  mensaje_respuesta text,
  es_simulado boolean not null default true,
  creado_en timestamptz not null default now()
);

create index if not exists dte_documents_factura_idx
  on dte_documents (factura_id);

create table if not exists dte_eventos (
  id bigint generated always as identity primary key,
  dte_id bigint not null references dte_documents(id) on delete cascade,
  usuario text not null default 'desconocido',
  evento text not null,
  detalle text,
  creado_en timestamptz not null default now()
);

create index if not exists dte_eventos_dte_idx on dte_eventos (dte_id);

create table if not exists dte_anulaciones (
  id bigint generated always as identity primary key,
  dte_id bigint not null references dte_documents(id),
  motivo text not null default '',
  usuario text not null default 'desconocido',
  documento_anulacion jsonb,
  respuesta_hacienda jsonb,
  estado text not null default 'PENDIENTE',
  creado_en timestamptz not null default now()
);

-- Tabla de secretos fiscales (certificados, tokens, credenciales de
-- Hacienda). COMPLETAMENTE cerrada: ni siquiera lectura con la clave
-- publica. Solo la llave de servicio (dentro de las Edge Functions)
-- puede tocarla. Todavia no se usa -- queda lista para cuando lleguen
-- las credenciales reales.
create table if not exists secretos_fiscales (
  clave text primary key,
  valor text not null,
  actualizado_en timestamptz not null default now()
);

alter table dte_documents enable row level security;
alter table dte_eventos enable row level security;
alter table dte_anulaciones enable row level security;
alter table secretos_fiscales enable row level security;

-- Lectura pública de estado (no sensible): la app necesita mostrar el
-- estado del DTE de cada factura.
create policy "Lectura publica de dte_documents"
  on dte_documents for select
  to public
  using (true);

create policy "Lectura publica de dte_eventos"
  on dte_eventos for select
  to public
  using (true);

create policy "Lectura publica de dte_anulaciones"
  on dte_anulaciones for select
  to public
  using (true);

-- Nota: no se crea ninguna politica de insert/update/delete para
-- "public" en dte_documents/dte_eventos/dte_anulaciones -> solo las
-- Edge Functions (llave de servicio, que ignora RLS) pueden escribir.
-- secretos_fiscales no tiene NINGUNA politica -> cerrada del todo.

-- Ambiente de Hacienda configurado para el negocio (pruebas/produccion).
-- Los demas datos fiscales del emisor (los que ya existen: nit, nrc,
-- direccion, etc.) siguen viviendo en la tabla "configuracion".
alter table configuracion
  add column if not exists ambiente_dte text not null default 'pruebas';
