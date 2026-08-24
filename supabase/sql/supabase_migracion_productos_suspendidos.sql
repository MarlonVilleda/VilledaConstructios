-- =========================================================
-- MIGRACION: suspender productos en vez de borrarlos
-- =========================================================
-- Correr manualmente en el SQL Editor de Supabase.

alter table productos
  add column if not exists activo boolean not null default true;
