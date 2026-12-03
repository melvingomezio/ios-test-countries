import Foundation

final class MockURLProtocol: URLProtocol, @unchecked Sendable {
    typealias RequestHandler = @Sendable (URLRequest) throws -> (HTTPURLResponse, Data)

    private final class HandlerStorage: @unchecked Sendable {
        private let lock = NSLock()
        private var handler: RequestHandler?

        func set(_ newHandler: RequestHandler?) {
            lock.lock()
            defer { lock.unlock() }
            handler = newHandler
        }

        func get() -> RequestHandler? {
            lock.lock()
            defer { lock.unlock() }
            return handler
        }
    }

    private static let storage = HandlerStorage()

    static func setHandler(_ newHandler: RequestHandler?) {
        storage.set(newHandler)
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let currentHandler = Self.storage.get() else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }

        do {
            let (response, data) = try currentHandler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
