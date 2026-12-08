import XCTest
import FactoryKit
@testable import Networking

// MARK: - Doubles

/// Replies with a fixed status, body and headers, and records the request.
private final class HeaderTransport: TransportServiceType, @unchecked Sendable {

    var lastRequest: URLRequest?

    private let body: Data
    private let statusCode: Int
    private let headers: [String: String]

    init(body: Data = Data(), statusCode: Int = 200, headers: [String: String] = [:]) {
        self.body = body
        self.statusCode = statusCode
        self.headers = headers
    }

    func perform(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        lastRequest = request
        let response = HTTPURLResponse(url: request.url!,
                                       statusCode: statusCode,
                                       httpVersion: "HTTP/1.1",
                                       headerFields: headers)!
        return (body, response)
    }
}

private struct NoCredentials: CredentialsServiceType {}

private struct ManifestEndpoint: Endpoint {
    var baseURL = URL(string: "https://api.example.com")
    var path = "manifest"
    var etag: String?

    var headers: [String: String] {
        guard let etag else { return [:] }
        return ["If-None-Match": etag]
    }
}

private struct Manifest: Codable, Equatable {
    let version: Int
}

private func makeService(transport: HeaderTransport) -> NetworkService {
    Container.shared.reset()
    Scope.singleton.reset()
    Container.shared.transportService.register { transport }
    Container.shared.credentialsService.register { NoCredentials() }
    return NetworkService()
}

// MARK: - Conditional requests

final class ConditionalRequestTests: XCTestCase {

    override func tearDown() {
        Container.shared.reset()
        Scope.singleton.reset()
        super.tearDown()
    }

    func testModifiedReplyReturnsValueStatusAndETag() async throws {
        let transport = HeaderTransport(body: Data(#"{"version":3}"#.utf8),
                                        headers: ["ETag": "\"v3\""])
        let service = makeService(transport: transport)

        let reply: NetworkResponse<Manifest> = try await service.sendWithResponse(ManifestEndpoint())

        XCTAssertEqual(reply.value, Manifest(version: 3))
        XCTAssertEqual(reply.statusCode, 200)
        XCTAssertEqual(reply.etag, "\"v3\"")
        XCTAssertFalse(reply.isNotModified)
    }

    func testNotModifiedReturnsNoValueAndDoesNotThrow() async throws {
        let transport = HeaderTransport(statusCode: 304, headers: ["ETag": "\"v3\""])
        let service = makeService(transport: transport)

        let reply: NetworkResponse<Manifest> = try await service.sendWithResponse(ManifestEndpoint(etag: "\"v3\""))

        XCTAssertTrue(reply.isNotModified)
        XCTAssertNil(reply.value)
        XCTAssertEqual(reply.etag, "\"v3\"")
    }

    func testIfNoneMatchIsSent() async throws {
        let transport = HeaderTransport(statusCode: 304)
        let service = makeService(transport: transport)

        let _: NetworkResponse<Manifest> = try await service.sendWithResponse(ManifestEndpoint(etag: "\"v3\""))

        XCTAssertEqual(transport.lastRequest?.value(forHTTPHeaderField: "If-None-Match"), "\"v3\"")
    }

    func testPlainSendStillTreats304AsUnsuccessful() async {
        let transport = HeaderTransport(statusCode: 304)
        let service = makeService(transport: transport)

        do {
            let _: Manifest = try await service.send(ManifestEndpoint(etag: "\"v3\""))
            XCTFail("expected failure")
        } catch let error as NetworkError {
            guard case .unsuccessful(let code, _) = error else {
                return XCTFail("expected unsuccessful, got \(error)")
            }
            XCTAssertEqual(code, 304)
        } catch {
            XCTFail("unexpected error \(error)")
        }
    }

    func testServerErrorStillThrows() async {
        let transport = HeaderTransport(statusCode: 500)
        let service = makeService(transport: transport)

        do {
            let _: NetworkResponse<Manifest> = try await service.sendWithResponse(ManifestEndpoint())
            XCTFail("expected failure")
        } catch let error as NetworkError {
            guard case .unsuccessful(500, _) = error else {
                return XCTFail("expected unsuccessful(500), got \(error)")
            }
        } catch {
            XCTFail("unexpected error \(error)")
        }
    }

    func testHeaderLookupIgnoresCase() {
        let reply = NetworkResponse<Manifest>(value: nil, statusCode: 304, headers: ["etag": "\"x\""])
        XCTAssertEqual(reply.etag, "\"x\"")
        XCTAssertEqual(reply.header("ETAG"), "\"x\"")
    }

    func testStubbingServiceForwardsUnstubbedPaths() async throws {
        let transport = HeaderTransport(statusCode: 304, headers: ["ETag": "\"v3\""])
        let stubbing = StubbingNetworkService(wrapping: makeService(transport: transport), mocks: [:])

        let reply: NetworkResponse<Manifest> = try await stubbing.sendWithResponse(ManifestEndpoint(etag: "\"v3\""))

        XCTAssertTrue(reply.isNotModified)
    }
}
