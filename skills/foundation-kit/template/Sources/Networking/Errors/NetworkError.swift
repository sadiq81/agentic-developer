//
//  NetworkError.swift
//  Networking
//

import Foundation
import os

/// Logger for the networking stack. Interpolated values are private in release
/// builds.
/// Uses the host app's bundle identifier as prefix, or the process name
/// where there is none (tests, command line).
let networkLog = Logger(
    subsystem: "\(Bundle.main.bundleIdentifier ?? ProcessInfo.processInfo.processName).networking",
    category: "http"
)

/// Failures raised by the networking stack.
///
/// Cases carry a status code and URL, not the response body. Errors reach
/// logs, crash reports and analytics; bodies can contain tokens and personal
/// data. Read the body at the call site when it is needed.
public enum NetworkError: Error, CustomStringConvertible {

    /// The endpoint produced a malformed URL, or one that is not HTTPS.
    case insecureOrInvalidURL(String)

    /// No credential was available, or it had expired. The request was not
    /// sent.
    case unauthenticated(reason: String)

    /// The server replied 401 or 403.
    case unauthorized(statusCode: Int, url: URL?)

    /// The server replied outside 2xx.
    case unsuccessful(statusCode: Int, url: URL?)

    /// The reply was not an HTTP response.
    case nonHTTPResponse(url: URL?)

    /// Offline, timeout, TLS or pinning failure. The `URLError` is preserved so
    /// callers can branch on its code.
    case transport(URLError)

    /// The request was cancelled.
    case cancelled

    /// The body did not decode into the requested type. `underlying` is a
    /// `DecodingError` and does not include the payload.
    case decoding(type: String, underlying: Error)

    /// A success status arrived with no body where one was required.
    case emptyResponse(type: String)
    
    /// A required configuration value was absent. `key` is the Info.plist key.
    case missingConfiguration(key: String)

    public var description: String {
        switch self {
            case .insecureOrInvalidURL(let detail):
                return "Invalid or insecure URL: \(detail)"
            case .unauthenticated(let reason): 
                return "Not sent, no valid credential: \(reason)"
            case .unauthorized(let code, _): 
                return "Unauthorized (HTTP \(code))"
            case .unsuccessful(let code, _): 
                return "Unsuccessful (HTTP \(code))"
            case .nonHTTPResponse: 
                return "Response was not an HTTP response"
            case .transport(let error): 
                return "Transport failure (URLError \(error.code.rawValue))"
            case .cancelled: 
                return "Cancelled"
            case .decoding(let type, _): 
                return "Failed to decode \(type)"
            case .emptyResponse(let type): 
                return "Empty response where \(type) was expected"
            case .missingConfiguration(let key):
                return "Missing configuration: \(key)"
        }
    }

    /// Maps a thrown error onto a `NetworkError`, separating cancellation.
    static func from(_ error: Error) -> NetworkError {
        if let networkError = error as? NetworkError { return networkError }
        if error is CancellationError { return .cancelled }
        if let urlError = error as? URLError {
            return urlError.code == .cancelled ? .cancelled : .transport(urlError)
        }
        return .transport(URLError(.unknown))
    }
}
