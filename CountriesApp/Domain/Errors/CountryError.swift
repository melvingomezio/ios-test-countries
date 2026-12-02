import Foundation

enum CountryError: Error, Equatable, Sendable, LocalizedError {
    case invalidURL
    case unauthorized
    case rateLimited
    case serverError(statusCode: Int)
    case decodingFailed
    case networkUnavailable
    case localDataUnavailable
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "No se pudo construir la solicitud al servicio."
        case .unauthorized:
            return "No se pudo autenticar con el servicio de países. Verifica la API key configurada."
        case .rateLimited:
            return "Se alcanzó el límite temporal de solicitudes. Intenta nuevamente en unos segundos."
        case .serverError(let statusCode):
            return "El servicio no está disponible en este momento (HTTP \(statusCode))."
        case .decodingFailed:
            return "No se pudo interpretar la respuesta del servicio."
        case .networkUnavailable:
            return "Sin conexión a internet. Verifica tu red e intenta nuevamente."
        case .localDataUnavailable:
            return "No se encontró el catálogo local de países."
        case .unknown(let message):
            return message
        }
    }
}
