# Cambios a las reglas de Firestore

**Estado:** desplegadas el 18/12/2026 (ruleset `fb3b6342-636d-4017-bd7d-7ce375880317`, sin comentarios). La versión anterior es `4ef8dff9-6354-4755-9886-404c92f2559f`; si hay que regresar, se puede volver a publicar `firestore_desplegadas.rules`.

- `firestore_desplegadas.rules`: copia de las reglas que estaban publicadas antes de esta rama (17/12/2026), como respaldo.
- `firestore_propuestas.rules`: las reglas que están publicadas ahora, con los cambios de la rama `feature/ajustes-original`.
- `cambios.diff`: solo las diferencias.

Las reglas propuestas ya se compilaron con la API de Firebase Rules (`projects.test`) y no tienen errores.

Este archivo no está referenciado en `firebase.json`, así que `firebase deploy` **no** lo publica por accidente. Para publicarlo, primero revisa que nadie haya cambiado las reglas en la consola y luego cópialo en **Firestore → Reglas** o despliégalo de forma explícita.
