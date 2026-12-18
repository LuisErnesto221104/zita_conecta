# Cambios propuestos a Firebase (aún NO desplegados)

- `firestore_desplegadas.rules`: copia de las reglas que hoy están publicadas en el proyecto `zitaconecta` (17/12/2026).
- `firestore_propuestas.rules`: las mismas reglas con los cambios que necesita la rama `feature/ajustes-original`. Cada cambio está marcado con `[NUEVO]` o `[CAMBIO]`.
- `cambios.diff`: solo las diferencias.

Las reglas propuestas ya se compilaron con la API de Firebase Rules (`projects.test`) y no tienen errores.

Este archivo no está referenciado en `firebase.json`, así que `firebase deploy` **no** lo publica por accidente. Para publicarlo, primero revisa que nadie haya cambiado las reglas en la consola y luego cópialo en **Firestore → Reglas** o despliégalo de forma explícita.
