-- =========================================================
-- MIGRACION: cuentas por cobrar (dinero que te deben)
-- =========================================================
-- Correr manualmente en el SQL Editor de Supabase. La app funciona
-- igual si esto todavía no se corre: la pantalla de Por Cobrar
-- simplemente muestra un error hasta que estas tablas existan.
--
-- Esto es lo opuesto a "Deudas": ahí registras lo que TÚ debes, aquí
-- lo que a TI te deben (anticipos, entregas de dinero, saldos de
-- clientes), sin tener que crear una Factura para cada entrega -- una
-- Factura es un documento formal, y muchas entregas de dinero
-- (anticipos, abonos sueltos) no lo son.

create table if not exists por_cobrar (
  id bigint generated always as identity primary key,
  proyecto_id bigint references proyectos(id),
  deudor text not null default '',
  concepto text not null default '',
  monto numeric not null default 0,
  fecha date not null default current_date,
  vencimiento date,
  estado text not null default 'Pendiente'
);

create table if not exists abonos_por_cobrar (
  id bigint generated always as identity primary key,
  cuenta_id bigint not null references por_cobrar(id) on delete cascade,
  monto numeric not null default 0,
  fecha date not null default current_date,
  observaciones text not null default ''
);

create index if not exists abonos_por_cobrar_cuenta_idx
  on abonos_por_cobrar (cuenta_id);
