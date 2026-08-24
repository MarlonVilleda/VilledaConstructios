-- =========================================================
-- MIGRACION: limite de intentos de login + reseteo de
-- contrasena por admin (sin correo)
-- =========================================================
-- Correr manualmente en el SQL Editor de Supabase, igual que se
-- hizo con la columna "rol". La app funciona igual si esto todavia
-- no se corre (el codigo Flutter lo detecta y no bloquea el acceso),
-- pero el limite de intentos y el reseteo de password no funcionan
-- hasta que se ejecute.
--
-- IMPORTANTE antes de correr resetear_password: revisa como guarda
-- la contrasena tu funcion "crear_usuario" ya existente (columna y
-- metodo de hash). Aqui se asume el patron mas comun en Supabase:
-- columna "password" + pgcrypto con crypt(texto, gen_salt('bf')).
-- Si tu funcion usa un nombre de columna distinto o un metodo de
-- hash distinto, ajusta la sentencia UPDATE de resetear_password
-- para que coincida exactamente, o la contrasena reseteada no va a
-- sevir para iniciar sesion despues.

alter table usuarios
  add column if not exists intentos_fallidos integer not null default 0,
  add column if not exists bloqueado_hasta timestamptz;

-- Revisa si el usuario esta bloqueado por demasiados intentos fallidos.
create or replace function usuario_bloqueado(p_usuario text)
returns boolean
language sql
security definer
as $$
  select coalesce(
    (select bloqueado_hasta > now() from usuarios where usuario = p_usuario),
    false
  );
$$;

-- Se llama tras un intento de login fallido. Al llegar a 5 intentos
-- seguidos, bloquea el usuario por 15 minutos.
create or replace function registrar_intento_fallido(p_usuario text)
returns void
language plpgsql
security definer
as $$
begin
  update usuarios
  set intentos_fallidos = intentos_fallidos + 1,
      bloqueado_hasta = case
        when intentos_fallidos + 1 >= 5 then now() + interval '15 minutes'
        else bloqueado_hasta
      end
  where usuario = p_usuario;
end;
$$;

-- Se llama tras un login exitoso, para limpiar el contador.
create or replace function resetear_intentos_login(p_usuario text)
returns void
language plpgsql
security definer
as $$
begin
  update usuarios
  set intentos_fallidos = 0,
      bloqueado_hasta = null
  where usuario = p_usuario;
end;
$$;

-- Reseteo de contrasena por un administrador, sin necesidad de correo.
-- Ver la nota importante arriba antes de correr esto.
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
      bloqueado_hasta = null
  where usuario = p_usuario;
end;
$$;
