//
//  ErrorMapper.swift
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/25/25.
//
import Foundation

enum AppError {
    static func userMessage(_ error: any Error) -> String {
        if let e = error as? APIClientError {
            switch e {
            case .missingToken: return "Missing API key. Add FREECRYPTO_API_KEY to Info.plist."
            case .badStatusCode(let code, _): return "The server returned HTTP \(code). Please try again."
            case .apiError(let msg):
                let t = msg.trimmingCharacters(in: .whitespacesAndNewlines)
                return t.isEmpty ? "The server reported an error." : (t.lowercased().contains("invalid api key") ? "Your API key is invalid. Check FREECRYPTO_API_KEY in Info.plist." : t)
            case .notJSON: return "The server sent an unexpected response."
            case .decodeFailed: return "We couldn't read the data from the server."
            }
        }
        if let e = error as? URLError {
            switch e.code {
            case .notConnectedToInternet: return "You're offline. Check your internet connection."
            case .timedOut: return "The request timed out. Please try again."
            case .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed: return "Can't reach the server. Please try again later."
            case .networkConnectionLost: return "Network connection was lost. Please retry."
            default: break
            }
        }
        if error is DecodingError { return "We couldn't read the data from the server." }
        return (error as NSError).localizedDescription
    }
}
