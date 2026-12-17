# ZitaConecta

Aplicación móvil en Flutter para que la ciudadanía reporte problemas urbanos
(baches, alumbrado, basura, fugas de agua, señalización, parques) y dé
seguimiento a cada folio hasta que el municipio lo resuelve.

## Funcionalidades

- **Registro e inicio de sesión** con correo y contraseña o con Google.
  Recuperación y cambio de contraseña, edición del nombre y verificación del
  correo.
- **Reportes con evidencia:** foto, descripción, categoría y ubicación (GPS o
  punto en el mapa). Cada reporte recibe un folio `REP-…`.
- **Asistente con IA:** al tomar la foto, una Cloud Function sugiere la
  categoría, la prioridad y un borrador de descripción. También rechaza fotos
  que no muestran un problema urbano o que son inapropiadas.
- **Escudo de privacidad:** en Android e iOS se difuminan automáticamente
  rostros y placas antes de guardar la foto, y el ciudadano puede difuminar
  otras zonas a mano.
- **Detección de duplicados:** antes de enviar, la app muestra incidencias
  cercanas de la misma categoría y permite indicar «También me afecta».
- **Seguimiento por estatus**, con catálogos de categorías y estatus que
  configura el administrador.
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
lib/
  app/        Arranque, BLoC de sesión y rutas
  login/      Inicio de sesión
  sign_up/    Registro
  home/       Panel por rol
  reports/    Reportes, mapa, comentarios, IA y privacidad
  admin/      Administración, catálogos y estadísticas
  users/      Perfil de usuario
packages/     Repositorio de autenticación, validaciones y caché
functions/    Cloud Functions (avisos push y asistente con IA)
firestore.rules  Reglas de seguridad de Firestore
```

## Puesta en marcha

```bash
flutter pub get
flutter run
```

El escudo de privacidad usa Google ML Kit. En iOS, ML Kit requiere
`platform :ios, '15.5'` o superior en `ios/Podfile`.

### Cloud Functions

```bash
cd functions
npm install
firebase functions:secrets:set ANTHROPIC_API_KEY
firebase deploy --only functions
```

### Reglas de Firestore

```bash
firebase deploy --only firestore:rules
```

Antes del primer despliegue, compara `firestore.rules` con las reglas que ya
están en la consola de Firebase: este despliegue las reemplaza.

## Pruebas

```bash
flutter analyze
flutter test
```
