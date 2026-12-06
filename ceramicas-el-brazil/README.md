# Cerámicas El Brazil · Sistema de cotizaciones e inventario

Sistema para la venta de cerámica: cotizaciones con PDF, clientes, catálogo,
inventario por lote / tono / calibre, entregas, roturas, reportes, usuarios con
roles y configuración. **No factura**: la facturación (DTE) sigue en el sistema
que ya usa la empresa.

Hecho con Flutter: el mismo código genera el programa de Windows (.exe),
la versión web y, más adelante, la app móvil.

## Estado actual

- Funciona con **datos de demostración en memoria**. Todo lo que se cree se
  pierde al cerrar el programa. Sirve para revisar pantallas y pedir cambios.
- La base de datos será **Supabase**. Cuando esté creada se agrega
  `lib/datos/repositorio_supabase.dart` (misma interfaz que
  `repositorio_demo.dart`) y se cambia una línea en `lib/main.dart`.
  El número de cotización y la fecha deberán asignarse en el servidor.

## Usuarios de prueba (contraseña `1234`)

| Usuario      | Rol            | Sucursal          |
|--------------|----------------|-------------------|
| admin        | Administrador  | Casa Matriz Colón |
| ingeniero    | Ingeniero      | Todas             |
| vendedor1    | Vendedor       | Casa Matriz Colón |
| vendedor2    | Vendedor       | Sucursal Bypass   |
| bodega1      | Bodega         | Casa Matriz Colón |
| repartidor1  | Repartidor     | —                 |

En la pantalla de inicio de sesión hay botones para entrar con cada uno.

## Obtener el .exe

GitHub lo compila solo en una máquina Windows
(`.github/workflows/ceramicas-windows.yml`):

1. En GitHub, pestaña **Actions** → "Cerámicas El Brazil - Windows (.exe)".
2. Abrir la última ejecución (verde) y descargar **CeramicasElBrazil-Windows**.
3. Descomprimir y abrir `CeramicasElBrazil.exe`. Se deben dejar juntos el
   .exe, las .dll y la carpeta `data`.

## Desarrollo

```bash
flutter pub get
flutter run -d windows      # o -d chrome
flutter test
```

Estructura: `lib/modelos.dart` (datos), `lib/datos/` (repositorio demo / Supabase),
`lib/estado.dart` (sesión, permisos, caché), `lib/pantallas/`, `lib/pdf/`
(PDF de cotización).
