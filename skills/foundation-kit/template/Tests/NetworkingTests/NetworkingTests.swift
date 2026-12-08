import XCTest
import FactoryKit
@testable import Networking

// MARK: - Doubles

private final class FakeTransport: TransportServiceType, @unchecked Sendable {

    var lastRequest: URLRequest?
    var callCount = 0

    private let body: Data
    private let statusCode: Int

    init(body: Data = Data(), statusCode: Int = 200) {
        self.body = body
        self.statusCode = statusCode
    }

    func perform(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        lastRequest = request
        callCount += 1
        let response = HTTPURLResponse(url: request.url!,
                                       statusCode: statusCode,
                                       httpVersion: "HTTP/1.1",
                                       headerFields: nil)!
        return (body, response)
    }
}

private struct NoCredentials: CredentialsServiceType {}

/// Only `bearerToken()` is implemented; the rest use the protocol defaults.
private struct FixedCredentials: CredentialsServiceType {
    var bearer: String? = "token-123"
    func bearerToken() async -> String? { bearer }
}

private struct TestEndpoint: Endpoint {
    var baseURL = URL(string: "https://api.example.com")
    var path = "thing"
    var method: HTTPMethod = .get
    var authentication: AuthenticationScheme = .none
}

private struct Thing: Codable, Equatable {
    let name: String
}

/// Registers doubles, then builds the service. `@Injected` resolves at
/// construction, so registration comes first. `reset()` keeps registrations
/// from leaking between tests.
private func makeService(transport: FakeTransport,
                         credentials: any CredentialsServiceType = NoCredentials()) -> NetworkService {
    Container.shared.reset()
    Scope.singleton.reset()
    Container.shared.transportService.register { transport }
    Container.shared.credentialsService.register { credentials }
    return NetworkService()
}

// MARK: - Endpoint

final class EndpointTests: XCTestCase {

    func testDefaultBuilderRejectsCleartext() {
        var endpoint = TestEndpoint()
        endpoint.baseURL = URL(string: "http://api.example.com")!

        XCTAssertThrowsError(try endpoint.makeRequest()) { error in
            guard case NetworkError.insecureOrInvalidURL = error else {
                return XCTFail("expected insecureOrInvalidURL, got \(error)")
            }
        }
    }

    func testDefaultBuilderDisablesCaching() throws {
        let request = try TestEndpoint().makeRequest()
        XCTAssertEqual(request.cachePolicy, .reloadIgnoringLocalCacheData)
    }
}

// MARK: - Authorization

final class AuthorizationTests: XCTestCase {
    
    override func setUp() {
        super.setUp()
        Container.shared.reset()
        Scope.singleton.reset()
    }

    func testMissingBearerTokenThrowsAndSendsNothing() async {
        let transport = FakeTransport()
        let service = makeService(transport: transport)
        var endpoint = TestEndpoint()
        endpoint.authentication = .bearer

        do {
            let _: Thing = try await service.send(endpoint)
            XCTFail("expected failure")
        } catch let error as NetworkError {
            guard case .unauthenticated = error else {
                return XCTFail("expected unauthenticated, got \(error)")
            }
        } catch {
            XCTFail("unexpected error \(error)")
        }

        XCTAssertEqual(transport.callCount, 0)
    }

    func testBearerTokenIsAttached() async throws {
        let transport = FakeTransport(body: Data(#"{"name":"ok"}"#.utf8))
        let service = makeService(transport: transport, credentials: FixedCredentials())
        var endpoint = TestEndpoint()
        endpoint.authentication = .bearer

        let _: Thing = try await service.send(endpoint)

        XCTAssertEqual(transport.lastRequest?.value(forHTTPHeaderField: "Authorization"),
                       "Bearer token-123")
    }

    func testExpiredOAuthTokenWithoutRefreshThrows() async {
        struct ExpiredOnly: CredentialsServiceType {
            func oauthToken() async -> OAuthToken? {
                OAuthToken(accessToken: "stale", expiresAt: Date(timeIntervalSince1970: 0))
            }
            func refreshOAuthToken() async throws -> OAuthToken? { nil }
        }

        let transport = FakeTransport()
        let service = makeService(transport: transport, credentials: ExpiredOnly())
        var endpoint = TestEndpoint()
        endpoint.authentication = .oauth

        do {
            let _: Thing = try await service.send(endpoint)
            XCTFail("expected failure")
        } catch let error as NetworkError {
            guard case .unauthenticated = error else {
                return XCTFail("expected unauthenticated, got \(error)")
            }
        } catch {
            XCTFail("unexpected error \(error)")
        }
        XCTAssertEqual(transport.callCount, 0)
    }

    func testTokenInsideSkewWindowIsInvalid() {
        let now = Date(timeIntervalSince1970: 1_000)
        let token = OAuthToken(accessToken: "x", expiresAt: now.addingTimeInterval(10))
        XCTAssertFalse(token.isValid(at: now, offset: 30))
        XCTAssertTrue(token.isValid(at: now, offset: 0))
    }

    func testBasicAuthRejectsColonInUsername() async {
        struct ColonUser: CredentialsServiceType {
            func basicCredentials() async -> (username: String, password: String)? {
                ("user:name", "secret")
            }
        }

        Container.shared.reset()
        Container.shared.credentialsService.register { ColonUser() }
        let service = AuthorizationService()

        do {
            var request = try TestEndpoint().makeRequest()
            _ = try await service.authorize(&request, for: .basic)
            XCTFail("expected failure")
        } catch let error as NetworkError {
            guard case .unauthenticated = error else {
                return XCTFail("expected unauthenticated, got \(error)")
            }
        } catch {
            XCTFail("unexpected error \(error)")
        }
    }

    func testNoneSchemeAttachesNothing() async throws {
        Container.shared.reset()
        var request = try TestEndpoint().makeRequest()
        let authorized = try await AuthorizationService().authorize(&request, for: .none)

        XCTAssertNil(authorized.value(forHTTPHeaderField: "Authorization"))
    }

    func testEmptyCredentialsServiceThrowsForEveryScheme() async {
        Container.shared.reset()
        let service = AuthorizationService()
        var request = try! TestEndpoint().makeRequest()

        for scheme in [AuthenticationScheme.bearer, .oauth, .basic] {
            do {
                _ = try await service.authorize(&request, for: scheme)
                XCTFail("expected \(scheme) to throw")
            } catch let error as NetworkError {
                guard case .unauthenticated = error else {
                    return XCTFail("expected unauthenticated for \(scheme), got \(error)")
                }
            } catch {
                XCTFail("unexpected error \(error)")
            }
        }
    }
}

// MARK: - Responses

final class ResponseTests: XCTestCase {

    func testDecodesSuccessBody() async throws {
        let service = makeService(transport: FakeTransport(body: Data(#"{"name":"widget"}"#.utf8)))
        let thing: Thing = try await service.send(TestEndpoint())
        XCTAssertEqual(thing, Thing(name: "widget"))
    }

    func testUnauthorizedStatusHasItsOwnCase() async {
        let service = makeService(transport: FakeTransport(statusCode: 401))

        do {
            let _: Thing = try await service.send(TestEndpoint())
            XCTFail("expected failure")
        } catch let error as NetworkError {
            guard case .unauthorized(let code, _) = error else {
                return XCTFail("expected unauthorized, got \(error)")
            }
            XCTAssertEqual(code, 401)
        } catch {
            XCTFail("unexpected error \(error)")
        }
    }

    func testErrorDescriptionExcludesTheResponseBody() async {
        let secret = #"{"access_token":"super-secret"}"#
        let service = makeService(transport: FakeTransport(body: Data(secret.utf8), statusCode: 500))

        do {
            let _: Thing = try await service.send(TestEndpoint())
            XCTFail("expected failure")
        } catch {
            XCTAssertFalse("\(error)".contains("super-secret"))
        }
    }

    func testEmptyReplyFromNoContent() async throws {
        let service = makeService(transport: FakeTransport(statusCode: 204))
        let _: EmptyReply = try await service.send(TestEndpoint())
    }

    func testEmptyBodyForANonEmptyTypeThrows() async {
        let service = makeService(transport: FakeTransport(body: Data(), statusCode: 200))

        do {
            let _: Thing = try await service.send(TestEndpoint())
            XCTFail("expected failure")
        } catch let error as NetworkError {
            guard case .emptyResponse = error else {
                return XCTFail("expected emptyResponse, got \(error)")
            }
        } catch {
            XCTFail("unexpected error \(error)")
        }
    }

    func testCompletionHandlerRunsOnce() {
        let service = makeService(transport: FakeTransport(statusCode: 204))

        let expectation = expectation(description: "completion")
        expectation.assertForOverFulfill = true

        service.send(TestEndpoint()) { (result: Result<EmptyReply, NetworkError>) in
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 2)
    }
}
