-- =========================================================
-- MIGRACION: control de alquileres por proyecto
-- =========================================================
-- Correr manualmente en el SQL Editor de Supabase. La app funciona
-- igual si esto todavía no se corre: la pantalla de Alquileres
-- simplemente muestra un error hasta que estas tablas existan.
--
-- Un "alquiler" es algo que se renta para un proyecto (andamios,
-- mezcladora, un terreno, etc.) con un costo mensual. Cada vez que se
-- registra el pago de un mes, se crea AUTOMATICAMENTE un gasto en la
-- tabla "gastos" ligado al mismo proyecto del alquiler -- así el pago
-- se descuenta del proyecto exactamente igual que cualquier otro
-- gasto, y aparece en "Gastado por proyecto", en Rentabilidad, etc.

create table if not exists alquileres (
  id bigint generated always as identity primary key,
  proyecto_id bigint references proyectos(id),
  descripcion text not null default '',
  proveedor text not null default '',
  monto_mensual numeric not null default 0,
  dia_pago integer,
  fecha_inicio date,
  activo boolean not null default true
);

create table if not exists pagos_alquiler (
  id bigint generated always as identity primary key,
  alquiler_id bigint not null references alquileres(id) on delete cascade,
  gasto_id bigint references gastos(id) on delete set null,
  fecha date not null default current_date,
  monto numeric not null default 0,
  observaciones text not null default ''
);

create index if not exists pagos_alquiler_alquiler_idx
  on pagos_alquiler (alquiler_id);
