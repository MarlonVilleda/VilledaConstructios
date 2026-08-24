-- =========================================================
-- MIGRACION: forzar cambio de password despues de un reseteo
-- =========================================================
-- Correr manualmente en el SQL Editor de Supabase, DESPUES de
-- supabase_migracion_login_seguro.sql (esta reemplaza la funcion
-- resetear_password de ese script para que ademas marque que el
-- usuario debe cambiar su contrasena).
--
-- Flujo: el admin resetea con una contrasena temporal desde Gestion
-- de Usuarios -> la persona entra con esa temporal -> la app la
-- manda a crear su propia contrasena antes de dejarla usar el
-- sistema -> desde ese momento entra normal con la que ella eligio.

alter table usuarios
  add column if not exists debe_cambiar_password boolean not null default false;

-- Reemplaza la funcion resetear_password de
-- supabase_migracion_login_seguro.sql: ahora tambien marca que la
-- persona debe cambiar su contrasena en el siguiente login.
create or replace function resetear_password(
  p_usuario text,
  p_password_nueva text
)
returns void
language plpgsql
security definer
as $$
begin
  update usuarios
  set password = crypt(p_password_nueva, gen_salt('bf')),
      intentos_fallidos = 0,
      bloqueado_hasta = null,
      debe_cambiar_password = true
  where usuario = p_usuario;
end;
$$;

-- La persona usa esta para poner su propia contrasena definitiva
-- (limpia la marca de "debe cambiar").
create or replace function cambiar_password_propia(
  p_usuario text,
  p_password_nueva text
)
returns void
language plpgsql
security definer
as $$
begin
  update usuarios
  set password = crypt(p_password_nueva, gen_salt('bf')),
      debe_cambiar_password = false
  where usuario = p_usuario;
end;
$$;

create or replace function usuario_debe_cambiar_password(p_usuario text)
returns boolean
language sql
security definer
as $$
  select coalesce(
    (select debe_cambiar_password from usuarios where usuario = p_usuario),
    false
  );
$$;
