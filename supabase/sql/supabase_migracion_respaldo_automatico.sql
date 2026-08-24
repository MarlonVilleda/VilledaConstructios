-- =========================================================
-- MIGRACION: respaldo automatico (guarda solo el ultimo)
-- =========================================================
-- Correr manualmente en el SQL Editor de Supabase.

alter table configuracion
  add column if not exists ultimo_respaldo timestamptz;

-- Ademas de correr esto, crea un bucket de Storage llamado
-- "respaldos" desde el panel de Supabase (Storage > New bucket),
-- igual que ya existe el bucket "comprobantes" que usa la app. El
-- respaldo automatico sube siempre el mismo archivo a ese bucket
-- (lo sobrescribe), asi que nunca se acumulan varios respaldos ahi.
