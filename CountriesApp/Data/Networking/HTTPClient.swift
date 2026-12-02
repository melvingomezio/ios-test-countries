import Foundation
import OSLog

struct HTTPResponse: Sendable {
    let data: Data
    let statusCode: Int
}

protocol HTTPClientProtocol: Sendable {
    func send(_ endpoint: Endpoint) async throws -> HTTPResponse
}

final class URLSessionHTTPClient: HTTPClientProtocol {
    private let session: URLSession
    private let logger = Logger(subsystem: "com.coforge.countries", category: "Networking")

    init(session: URLSession = .shared) {
        self.session = session
    }

    func send(_ endpoint: Endpoint) async throws -> HTTPResponse {
        let request = try endpoint.makeURLRequest()
        logger.debug("Requesting \(endpoint.path, privacy: .public)")

        do {
            let (data, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw CountryError.unknown("Respuesta HTTP inválida.")
            }

            logger.debug("Received status \(httpResponse.statusCode, privacy: .public)")

            switch httpResponse.statusCode {
            case 200...299, 404:
                return HTTPResponse(data: data, statusCode: httpResponse.statusCode)
            case 401, 403:
                throw CountryError.unauthorized
            case 429:
                throw CountryError.rateLimited
            default:
                throw CountryError.serverError(statusCode: httpResponse.statusCode)
            }
        } catch let error as CountryError {
            throw error
        } catch is CancellationError {
            throw CancellationError()
        } catch let urlError as URLError {
            if urlError.code == .cancelled {
                throw CancellationError()
            }
            if urlError.code == .notConnectedToInternet || urlError.code == .networkConnectionLost || urlError.code == .timedOut {
                throw CountryError.networkUnavailable
            }
            throw CountryError.unknown(urlError.localizedDescription)
        } catch {
            throw CountryError.unknown(error.localizedDescription)
        }
    }
}
