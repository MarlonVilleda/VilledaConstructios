-- =========================================================
-- MIGRACION: cerrar el acceso directo a la tabla "usuarios"
-- =========================================================
-- Hasta ahora la tabla "usuarios" no tenia Row Level Security (RLS).
-- Eso significa que cualquiera que tuviera la clave publica de la app
-- (la que va integrada en el programa, no es secreta) podia leer la
-- tabla completa directamente desde la API de Supabase -- incluyendo
-- la columna "password" (el hash) -- y hasta podia cambiar el rol de
-- cualquier usuario a "admin" sin pasar por la app ni por ningun
-- boton. Esta migracion cierra ambas cosas.
--
-- Que hace:
-- 1. Activa RLS en "usuarios" sin ninguna politica para el rol
--    anonimo -> bloquea POR COMPLETO el acceso directo (select,
--    insert, update, delete) usando la clave publica.
-- 2. Agrega funciones "security definer" (corren con permisos de
--    quien las creo, ignorando RLS) para lo unico que la app
--    realmente necesita hacer con esa tabla desde ahora en adelante.
--    Las funciones que ya existian (verificar_login, crear_usuario,
--    resetear_password, etc.) siguen funcionando igual, porque ya
--    eran "security definer".
-- 3. "actualizar_rol_usuario" ahora exige la contrasena del admin que
--    hace el cambio (igual que un login) antes de aplicarlo, en vez
--    de confiar en que el que llama de verdad es admin.
--
-- IMPORTANTE: correr esto DESPUES de las demas migraciones de
-- usuarios (login_seguro, forzar_cambio_password), y solo despues de
-- actualizar la app con la version del codigo que ya llama a estas
-- funciones nuevas -- si corres esto con una version vieja de la app
-- todavia instalada, esa version deja de poder crear/gestionar
-- usuarios hasta que actualices.

alter table usuarios enable row level security;

-- Reemplaza la consulta directa que hacia "existeUsuario" en la app
-- (avisar si el nombre de usuario ya existe antes de crear uno).
create or replace function existe_usuario(p_usuario text)
returns boolean
language sql
security definer
as $$
  select exists(select 1 from usuarios where usuario = p_usuario);
$$;

-- Reemplaza la consulta directa que hacia "obtenerRolUsuario" justo
-- despues de un login exitoso.
create or replace function obtener_rol_usuario(p_usuario text)
returns text
language sql
security definer
as $$
  select coalesce(
    (select rol from usuarios where usuario = p_usuario),
    'empleado'
  );
$$;

-- Reemplaza la consulta directa que listaba usuarios en la pantalla
-- de Gestion de Usuarios. Nunca incluye la columna password.
create or replace function obtener_usuarios_admin()
returns table(id bigint, nombre text, usuario text, rol text)
language sql
security definer
as $$
  select id, nombre, usuario, rol from usuarios order by nombre;
$$;

-- Reemplaza el UPDATE directo del rol. Antes cualquiera con la clave
-- publica podia llamar esto sin ninguna restriccion. Ahora exige la
-- contrasena del admin que hace el cambio (se compara el hash igual
-- que en el login) y confirma que ese usuario de verdad tiene
-- rol = 'admin' antes de aplicar el cambio.
create or replace function actualizar_rol_usuario(
  p_admin_usuario text,
  p_admin_password text,
  p_usuario_objetivo text,
  p_rol_nuevo text
)
returns void
language plpgsql
security definer
as $$
declare
  v_hash text;
  v_rol text;
begin
  select password, rol into v_hash, v_rol
  from usuarios
  where usuario = p_admin_usuario;

  if v_hash is null or v_hash <> crypt(p_admin_password, v_hash) then
    raise exception 'Contraseña de administrador incorrecta';
  end if;

  if v_rol is distinct from 'admin' then
    raise exception 'Solo un administrador puede cambiar roles';
  end if;

  update usuarios set rol = p_rol_nuevo where usuario = p_usuario_objetivo;
end;
$$;
