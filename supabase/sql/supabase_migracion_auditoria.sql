-- =========================================================
-- MIGRACION: bitacora de auditoria
-- =========================================================
-- Correr manualmente en el SQL Editor de Supabase. La app funciona
-- igual si esto todavia no se corre: cada intento de registrar un
-- evento de auditoria queda en un try/catch silencioso hasta que
-- esta tabla exista.

create table if not exists auditoria (
  id bigint generated always as identity primary key,
  usuario text not null default 'desconocido',
  accion text not null,
  tabla text not null,
  registro_id text,
  detalle text,
  creado_en timestamptz not null default now()
);

create index if not exists auditoria_tabla_idx on auditoria (tabla);
create index if not exists auditoria_creado_en_idx on auditoria (creado_en desc);
