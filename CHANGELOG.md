# Changelog

Todos los cambios importantes de BOOKIA Móvil se anotan aquí. El formato sigue
[Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y las versiones siguen
[SemVer](https://semver.org/lang/es/) (docs/CONSTITUTION.md §6.5).

## [Sin publicar]

### Agregado
- **¿Olvidaste tu contraseña? (14):** enlace en Iniciar sesión y pantalla para pedir por correo el enlace que abre la web para elegir una contraseña nueva, con la misma respuesta exista o no la cuenta.

## [1.0.1] - 2026-12-07

Cierre de pendientes de la entrega final y paridad con BookiaWeb.

### Agregado
- **Panel de tienda (16, 17):** editar precio y existencias de una oferta (I4-10, #112), escanear el QR de la reserva para marcar la entrega (I4-11, #112) y sección "Por entregar" con Entregar y Cancelar (#117).
- **Avísame cuando llegue (I3-10):** botón en libros agotados respaldado por `/api/alerts` y lista en Perfil → Alertas; la API manda el push "¡Ya llegó!" (#121).
- **Eliminar mi cuenta:** el lector borra su cuenta desde Perfil con su contraseña (#116).
- **Portadas y nota del librero:** portada guardada por la API con portada dibujada de respaldo (#118).
- **Inicio con vitrinas de la web:** carrusel, "Selección del librero", recién llegados y lo más apartado (#120).
- **Horario en vivo:** "Abierto hasta las 20:00" o "Cerrado · abre a las 9:00" en cada librería (#119).
- **Correo de contacto oficial** en Perfil y aviso de privacidad (#124).

### Cambiado
- Identidad visual de BOOKIA: tipografías Literata y Source Sans 3, paleta de la web y barra superior espresso (#123, #125).
- Contraste AA en textos secundarios, texto base más grande y "ejemplares" como en la web (#122).

### Calidad y DevOps
- Pruebas del panel de tienda, formulario de oferta y entrega por QR (I4-12, #114).
- El workflow `release` se detiene si faltan los secretos `ANDROID_KEYSTORE_*` o si `API_BASE_URL` no es una URL https pública, y corre analyze y pruebas antes de compilar (#115).

## [1.0.0] - 2026-11-29

Entrega final (S03 + S04). Pantallas 02, 05, 06, 08, 10, 11, 12, 13, 15 y 16.

### Agregado
- **Permiso de ubicación (02):** pantalla de permiso y `LocationService` (Facade); sin permiso la app sigue sin distancias (#64).
- **Filtros y orden (05):** hoja de filtros alimentada por `/books/filters`, consulta con género, tienda y precio, y orden por precio, distancia y título con el patrón Strategy (#58, #59, #60).
- **Escáner de ISBN (06):** lector de códigos con `mobile_scanner`, validación EAN-13 y apertura de la ficha del libro (#67).
- **Ficha de libro (07):** favorito y compartir (#96).
- **Mapa de librerías (08):** Google Maps con marcadores y tarjeta rápida (#73).
- **Reservar y reserva lista (10, 11):** cantidad de 1 a 5, caso de uso de reserva, código QR para recoger y recordatorio en el calendario (#69, #70, #71, #105).
- **Mis reservas (12):** lista con cancelación y cuenta regresiva (#80).
- **Notificaciones push (13):** registro del token FCM en `/api/devices` al iniciar sesión y baja al cerrar sesión; deep links a la reserva o al libro (#102, #103). Se desactiva sola si no hay archivos de Firebase.
- **Perfil (15):** edición del nombre y aviso de privacidad (#104).
- **Panel de tienda (16):** el encargado confirma o rechaza las reservas de su tienda (#75).
- **Inicio (03):** librerías cercanas y libros más buscados (#90).
- **Caché offline:** últimas búsquedas guardadas con `hive_ce` (#89).

### Corregido
- Abrir la ficha del libro desde las filas de resultados.

### Calidad y DevOps
- Pruebas de búsqueda, auth y reservas, librerías y mapa, mis reservas y perfil (#58, #71, #77, #97, #106), y prueba E2E de buscar → ficha → librería (#91).
- Workflow `release`: APK de release e imagen de la API en ghcr.io al subir un tag `vX.Y.Z` (#63).
- Workflow `dora`: genera `docs/DORA.md` con las cuatro métricas DORA (#101).
- commitlint ignora los commits heredados de la web (#54).

### Pendiente (fuera de esta versión)
- Avisarme cuando haya existencias (I3-10): la API no tiene `/api/alerts`.
- Editar oferta y QR de entrega (I4-10, I4-11, I4-12).
- Envío real de push desde la API (BookiaAPI solo registra tokens).

## [0.2.0] - 2026-11-13

Segunda entrega (S01 + S02). Pantallas 01, 03, 04, 07, 09 y 14.

### Agregado
- **App base:** proyecto Flutter *feature-first*, tema BOOKIA (Material 3), go_router con navegación inferior y `ApiClient` con interceptores y mapeo de errores.
- **Splash (01):** revisa la sesión guardada en almacenamiento seguro.
- **Inicio y resultados (03, 04):** barra de búsqueda, géneros y resultados paginados con disponibilidad.
- **Ficha de libro (07):** comparación entre librerías y búsqueda por ISBN con `/api/books?isbn=`.
- **Ficha de librería (09):** lista ordenada por distancia con `/api/stores/near`, llamar y cómo llegar.
- **Login y registro (14):** `AuthRepository` sobre `/api/auth` con token Bearer.

### Calidad y DevOps
- CI de la app (format, analyze, test y cobertura) y CI del servicio API con Docker Compose.
- commitlint y título de PR en Conventional Commits (#52).
- `docs/QUALITY.md` con métricas y definiciones DORA, y script `commit-stats.sh`.

[1.0.1]: https://github.com/BOOKIA-S/BookiaMobile/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/BOOKIA-S/BookiaMobile/compare/v0.2.0...v1.0.0
[0.2.0]: https://github.com/BOOKIA-S/BookiaMobile/releases/tag/v0.2.0
