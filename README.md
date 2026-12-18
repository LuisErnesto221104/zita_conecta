# ZitaConecta

Aplicación multiplataforma en Flutter para que la ciudadanía de Zitácuaro reporte
problemas urbanos (baches, alumbrado, basura, fugas de agua, señalización,
parques) y dé seguimiento a cada folio hasta que el municipio lo resuelve.

## Funcionalidades

- **Registro e inicio de sesión** con correo y contraseña o con Google (móvil y
  web). Recuperación y cambio de contraseña, edición del nombre, verificación del
  correo y mensajes de error traducidos al español (incluido `invalid-credential`).
- **Interfaz minimalista cálida:** tipografía local **Plus Jakarta Sans**
  integrada en `assets/fonts/` (funciona también sin internet) y paleta cálida en
  terracota (`#C2410C`), carbón espresso (`#1C1917`) y crema piedra (`#FAF8F5`).
- **Reportes con evidencia:** foto, descripción, categoría y ubicación (GPS o
  punto en el mapa). Cada reporte recibe un folio legible `ZC-AAMMDD-XXXXXX`.
- **Asistente con IA:** al tomar la foto, una Cloud Function sugiere la
  categoría, la prioridad y un borrador de descripción. También rechaza fotos
  que no muestran un problema urbano o que son inapropiadas.
- **Escudo de privacidad:** en Android e iOS se difuminan automáticamente
  rostros y placas antes de guardar la foto, y el ciudadano puede difuminar
  otras zonas a mano.
- **Detección de duplicados:** un usuario no puede enviar dos veces el mismo
  problema (misma categoría a menos de 30 m mientras siga abierto). Antes de
  enviar, la app muestra incidencias cercanas de otros vecinos y permite indicar
  «También me afecta»; nadie puede apoyar su propio reporte.
- **Mis reportes:** detalle con foto, minimapa, historial de cada etapa, motivo
  del rechazo y opción de corregir y reenviar (hasta 3 veces).
- **Seguimiento por estatus**, con catálogos de categorías (crear, editar y
  eliminar) y estatus que configura el administrador, minimapa de ubicación y botón «Cómo llegar».
- **Comentarios en tiempo real** por reporte, con autor, rol, contador de no
  leídos y aviso push al dueño del reporte.
- **Reportes sin conexión:** se guardan en el teléfono y se envían al
  recuperar la señal. La app avisa cuando no hay conexión y cuántos reportes
  faltan por enviar.
- **Notificaciones push** cuando cambia el estatus o llega un comentario.
- **Estadísticas** con gráficas, filtro por fechas y exportación a CSV.

## Roles

| Rol | Puede |
|---|---|
| Ciudadano | Crear reportes, ver sus folios, comentar, confirmar la solución |
| Administrador | Validar y canalizar reportes, gestionar usuarios, departamentos, categorías y estatus, ver estadísticas |
| Responsable de departamento | Asignar personal y verificar reparaciones de su área |
| Personal municipal | Atender sus tareas y subir la evidencia de la reparación |

## Estructura

```
assets/fonts/     Tipografía local Plus Jakarta Sans (400–800)
docs/             Documentación técnica, diagramas UML y guía de estudio
lib/
  app/            Arranque, BLoC de sesión y rutas
  login/          Inicio de sesión
  sign_up/        Registro de cuenta
  home/           Panel por rol
  reports/        Reportes, mapa, comentarios, IA y privacidad
  admin/          Administración, catálogos y estadísticas
  users/          Perfil de usuario
  theme.dart      Tema minimalista Material 3 (terracota y crema piedra)
packages/         Repositorio de autenticación, validaciones y caché
functions/        Cloud Functions (avisos push y asistente con IA)
firestore.rules   Reglas de seguridad de Firestore por rol
web/              Configuración Web/PWA y Google Sign-In
```

## Puesta en marcha

```bash
flutter pub get
flutter run
```

El escudo de privacidad usa Google ML Kit. En iOS, ML Kit requiere
`platform :ios, '15.5'` o superior en `ios/Podfile`.

## Estado actual y despliegue en Firebase (`zitaconecta`)

Las reglas de seguridad de Firestore **ya están publicadas** en el proyecto
`zitaconecta` y coinciden con [`firestore.rules`](firestore.rules), salvo un
bloque adicional que falta publicar: las marcas de lectura de comentarios
(`users/{uid}/commentReads`), que usa el contador de comentarios no leídos.

### 1. Publicar las reglas de Firestore

Con una cuenta con rol **Editor** o **Propietario** en el proyecto `zitaconecta`:

```bash
npx -y firebase-tools@latest deploy --only firestore:rules --project zitaconecta
```

Antes de publicar, revisa en la consola que nadie haya cambiado las reglas a
mano, porque este comando las reemplaza por el contenido de `firestore.rules`.

### 2. Cloud Functions (opcional, requiere plan Blaze y llave de IA)

```bash
cd functions
npm install
npx -y firebase-tools@latest functions:secrets:set ANTHROPIC_API_KEY --project zitaconecta
npx -y firebase-tools@latest deploy --only functions --project zitaconecta
```

## Pruebas

El proyecto cuenta con **47 pruebas automáticas** (unitarias, de BLoC/Cubit y de
widgets) además de verificación estática sin errores ni avisos:

```bash
flutter analyze
flutter test
```
