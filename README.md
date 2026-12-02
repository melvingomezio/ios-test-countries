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
