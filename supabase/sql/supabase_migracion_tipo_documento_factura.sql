-- =========================================================
-- MIGRACION: tipo de documento en Facturas (Consumidor Final /
-- Credito Fiscal)
-- =========================================================
-- Correr manualmente en el SQL Editor de Supabase, ANTES de usar la
-- version nueva de la app: en cuanto actualices el codigo, crear o
-- editar una factura va a intentar guardar la columna "tipo_documento"
-- -- si esta migracion no se ha corrido, esas facturas van a fallar
-- al guardar hasta que la corras.

alter table facturas
  add column if not exists tipo_documento text not null default 'Consumidor Final';
