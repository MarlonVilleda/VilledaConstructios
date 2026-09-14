-- =========================================================
-- MIGRACION: Giro o Actividad Economica en Clientes
-- =========================================================
-- Correr manualmente en el SQL Editor de Supabase, ANTES de usar la
-- version nueva de la app.
--
-- Este campo es obligatorio para un cliente de Credito Fiscal segun
-- la tarjeta de IVA oficial del Ministerio de Hacienda (ahi aparece
-- como "GIRO O ACTIVIDAD ECONOMICA").

alter table clientes
  add column if not exists giro text not null default '';
