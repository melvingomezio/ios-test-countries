# CountriesApp — Prueba Técnica iOS

Aplicación iOS en **SwiftUI** para listar, buscar en tiempo real y consultar el detalle de países consumiendo la API de **RestCountries**.

---

## Arquitectura

Se adopta **MVVM + Clean Architecture ligero** con inyección de dependencias por protocolos, priorizando sencillez, testabilidad y escalabilidad sin dependencias de terceros:

```text
CountriesApp/
├── App/            # Entry point, configuración y Composition Root (DI)
├── Domain/         # Entidades, errores de dominio, contratos de repositorio y casos de uso
├── Data/           # Cliente HTTP (URLSession), DTOs, caché y repositorios
└── Presentation/   # Vistas SwiftUI y ViewModels (@MainActor / @Observable)
```

### ¿Por qué MVVM sobre VIPER?
Para un flujo maestro-detalle reactivo en SwiftUI, **MVVM + Clean ligero** mantiene una separación estricta de responsabilidades con menor *boilerplate* que VIPER, facilitando la lectura, el mantenimiento y una futura modularización por capas o *features*.

---

## Estándares de ingeniería

- **Cero librerías de terceros**: únicamente frameworks nativos de Apple (`SwiftUI`, `Foundation`, `MapKit`, `OSLog`, `XCTest`).
- **Swift Strict Concurrency (`complete`)**: uso de `async/await`, `actor`, `@MainActor` y tipos `Sendable`.
- **Seguridad y estabilidad**: cero *force unwraps* (`!`), `try!` ni credenciales en el repositorio (uso de `.xcconfig` ignorado en `.gitignore`).
- **Flujo de trabajo Git**: **Trunk-Based Development (TBD)** con commits atómicos siguiendo *Conventional Commits* sobre `main`.

---

## Requisitos base

- **Xcode**: 16.2+
- **iOS Deployment Target**: 17.0+

---

## Progreso incremental

### 1. Capa de Dominio (`Domain`)
- **`Country`**: entidad inmutable (`Identifiable`, `Hashable`, `Sendable`) desacoplada del esquema externo de la API, con modelos `Currency` y `Coordinates` y formateo de población, área y códigos telefónicos.
- **`CountryError`**: catálogo tipado de errores (`LocalizedError`, `Equatable`, `Sendable`) con mensajes claros orientados al usuario.
- **`CountryRepositoryProtocol`**: contrato asíncrono para obtener el catálogo completo (con opción `forceRefresh`) y buscar por nombre, devolviendo además el origen de los datos (`DataSourceOrigin`).
- **Casos de uso (`FetchCountriesUseCase` y `SearchCountriesUseCase`)**: encapsulan las reglas de negocio (normalización de búsqueda, restauración de catálogo cuando el texto queda vacío y ordenamiento alfabético localizado).

### 2. Capa de Datos (`Data`) y migración RestCountries `v3.1` → `v5`
- **Detección de deprecación de `v3.1`**: al validar los endpoints del enunciado (`restcountries.com/v3.1/all` y `/v3.1/name/{name}`), la API devuelve `countries.version_deprecated` solicitando migrar a **RestCountries v5** (`https://api.restcountries.com/countries/v5`), que requiere autenticación mediante `Authorization: Bearer <API_KEY>`.
- **`Endpoint` y `URLSessionHTTPClient`**: construcción segura de URLs con `URLComponents`, reducción de payload mediante `response_fields`, logging estructurado con `OSLog` y manejo explícito de códigos HTTP (`200..299`, `401/403`, `404`, `429`, `5xx`) y cancelación.
- **`CountryV5DTO`**: mapeo defensivo del contrato JSON v5 hacia `Country`, tolerando campos opcionales ausentes (por ejemplo, territorios sin capital ni moneda oficial como Antártida).
- **`CountryRepository` (`actor`)**: paginación automática sobre `GET /countries/v5` (`limit=100`, avanzando `offset` mientras `data.meta.more == true`), caché en memoria *thread-safe*, tratamiento de HTTP `404` en búsquedas como resultado vacío (no error fatal) y **fallback automático** al catálogo local `countries_fallback.json` (mismo esquema v5) cuando no se ha configurado una API Key.
- **`ImageCacheService` (`actor`)**: caché en memoria con `NSCache` para imágenes de banderas.

#### Cómo activar datos en vivo (RestCountries v5)
1. Obtén una API Key gratuita en [restcountries.com/sign-up](https://restcountries.com/sign-up).
2. Copia la plantilla local de secretos (ignorada en `.gitignore`):
   ```bash
   cp Config/Secrets.xcconfig.example Config/Secrets.xcconfig
   ```
3. Reemplaza `your_api_key_here` en `Config/Secrets.xcconfig` con tu clave. Si no la configuras, la app funcionará automáticamente con el catálogo local v5.

### 3. Capa de Presentación (`Presentation` / SwiftUI) y Proyecto Xcode
- **`CountriesApp` y `AppConfiguration`**: *Composition Root* que inyecta las dependencias y lee la configuración de forma segura desde `Info.plist` / `.xcconfig`.
- **`CountryListViewModel` (`@MainActor @Observable`)**: maneja estados explícitos (`loading`, `loaded`, `empty`, `error`), búsqueda reactiva en cada carácter con **debounce de 350 ms** y **cancelación de tareas previas (`Task.cancel()`)** para evitar *race conditions*, además de búsqueda inmediata al tocar `BUSCAR` y restauración desde memoria al limpiar el filtro.
- **`CountryListView`**: vista inicial centrada (`ProgressView` + `"Loading"`), barra de búsqueda con botón `BUSCAR` y limpieza rápida, *pull-to-refresh*, cierre interactivo del teclado, estados vacío y error con reintento, y soporte de VoiceOver / Dark Mode / Dynamic Type.
- **`CountryDetailView`**: cabecera con bandera en alta resolución (`FlagImageView`), códigos ISO-2/ISO-3, tarjeta destacada de **Monedas** (nombre, código ISO y símbolo), información demográfica formateada, descripción y mapa nativo con `MapKit`.

#### Cómo ejecutar la aplicación
1. Abre `CountriesApp.xcodeproj` en Xcode.
2. Selecciona el esquema `CountriesApp` y un simulador iOS (17.0+).
3. Ejecuta con `Cmd + R`.

### 4. Pruebas Unitarias (`CountriesAppTests`)
Suite completa en `XCTest` con foco en comportamiento real y *edge cases*:
- **`HTTPClientTests`**: verificación de cabeceras `Authorization: Bearer`, query params (`q`, `limit`, `response_fields`), paso limpio de `404`, errores `401`/`503` y modo sin conexión mediante `MockURLProtocol`.
- **`CountryV5DTOTests`**: decodificación del esquema RestCountries v5 completo y casos borde con campos opcionales vacíos (ej. Antártida sin capital ni monedas).
- **`CountryRepositoryTests`**: paginación multi-página (`meta.more == true`), caché en memoria, `forceRefresh`, `404 → []` y fallback local sin API Key.
- **`CountryListViewModelTests`**: transiciones `loading → loaded / error / empty`, debounce y cancelación de búsquedas rápidas, restauración al limpiar búsqueda y ranking jerárquico por relevancia de nombre.

#### Cómo ejecutar las pruebas
- En Xcode: presiona `Cmd + U` con el esquema `CountriesApp`.

---

## Mejoras consideradas para un entorno productivo bancario

- **Seguridad de transporte**: *Certificate / Public Key Pinning* en `URLSessionDelegate` y gestión de credenciales efímeras en Keychain.
- **Persistencia offline**: almacenamiento cifrado local (`SwiftData` / `CoreData` con `NSFileProtectionComplete`) y expiración TTL del catálogo.
- **Modularización y CI/CD**: separación en paquetes SPM (`Domain`, `Networking`, `DesignSystem`), pruebas UI (`XCUITest`) y verificación automática en GitHub Actions con umbral mínimo de cobertura.
