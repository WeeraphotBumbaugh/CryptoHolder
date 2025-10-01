//
//  APIClient.swift
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/24/25.
//
import Foundation

enum APIClientError: Error, LocalizedError {
    case missingToken
    case badStatusCode(Int, String?)
    case apiError(String)
    case notJSON(String)
    case decodeFailed(String)

    var errorDescription: String? {
        switch self {
        case .missingToken: return "Missing FREECRYPTO_API_KEY in Info.plist"
        case .badStatusCode(let code, let body): return "HTTP \(code). Body: \(body ?? "<no body>")"
        case .apiError(let msg): return "API error: \(msg)"
        case .notJSON(let body): return "Response not JSON. Body: \(body)"
        case .decodeFailed(let detail): return "Decoding failed: \(detail)"
        }
    }
}

struct APIClient {
    let baseURL = URL(string: "https://api.freecryptoapi.com/v1")!
    private let session: URLSession
    private let authToken: String

    private struct CryptoListEnvelope: Codable {
        let status: APIStatus
        let resultset_size: Int?
        let result: [CryptoObject]?
        let results: [CryptoObject]?
        let data: [CryptoObject]?
        let message: String?
    }

    init(session: URLSession = .shared) throws {
        guard let token = Bundle.main.object(forInfoDictionaryKey: "FREECRYPTO_API_KEY") as? String,
              !token.isEmpty else {
            throw APIClientError.missingToken
        }
        self.authToken = token
        self.session = session
    }

    func get(_ path: String, query: [URLQueryItem]? = nil) async throws -> Data {
        guard var comps = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false) else {
            throw URLError(.badURL)
        }
        comps.queryItems = query
        guard let url = comps.url else { throw URLError(.badURL) }

        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.setValue("Bearer \(authToken)", forHTTPHeaderField: "Authorization")

        let (data, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw URLError(.badServerResponse) }

        if !(200..<300).contains(http.statusCode) {
            let snippet = String(data: data, encoding: .utf8)?.prefix(500)
            throw APIClientError.badStatusCode(http.statusCode, snippet.map(String.init))
        }

        if http.value(forHTTPHeaderField: "Content-Type")?.contains("json") != true {
            if (try? JSONSerialization.jsonObject(with: data)) == nil {
                let snippet = String(data: data, encoding: .utf8) ?? "<non-utf8 body>"
                throw APIClientError.notJSON(String(snippet.prefix(500)))
            }
        }
        return data
    }

    func fetchCryptoList(resultsetSize: Int?, symbol: String?) async throws -> CryptoListResponse {
        var items: [URLQueryItem] = []
        if let symbol, !symbol.isEmpty { items.append(URLQueryItem(name: "symbol", value: symbol)) }
        if let resultsetSize { items.append(URLQueryItem(name: "resultset_size", value: String(resultsetSize))) }

        let data = try await get("getCryptoList", query: items.isEmpty ? nil : items)

        let dec = JSONDecoder()
        do {
            let env = try dec.decode(CryptoListEnvelope.self, from: data)
            guard env.status == .success else {
                throw APIClientError.apiError(env.message ?? "status=false")
            }
            let arr = env.result ?? env.results ?? env.data ?? []
            let size = env.resultset_size ?? arr.count
            return CryptoListResponse(status: .success, resultsetSize: size, result: arr)
        } catch let DecodingError.keyNotFound(key, ctx) {
            throw APIClientError.decodeFailed("Missing key '\(key.stringValue)' at \(ctx.codingPath.map(\.stringValue).joined(separator: " → "))")
        } catch let DecodingError.typeMismatch(type, ctx) {
            throw APIClientError.decodeFailed("Type mismatch for \(type) at \(ctx.codingPath.map(\.stringValue).joined(separator: " → ")): \(ctx.debugDescription)")
        } catch let DecodingError.valueNotFound(type, ctx) {
            throw APIClientError.decodeFailed("Value not found for \(type) at \(ctx.codingPath.map(\.stringValue).joined(separator: " → ")): \(ctx.debugDescription)")
        } catch let DecodingError.dataCorrupted(ctx) {
            let preview = String(data: data, encoding: .utf8)?.prefix(500) ?? "<non-utf8>"
            throw APIClientError.decodeFailed("Data corrupted at \(ctx.codingPath.map(\.stringValue).joined(separator: " → ")). Body: \(preview)")
        }
    }

    func fetchPriceSnapshotsGetDataBatch(for symbols: [String]) async throws -> [String: PriceSnapshot] {
        let joined = symbols.map { $0.uppercased() }.joined(separator: " & ")
        let data = try await get("getData", query: [URLQueryItem(name: "symbol", value: joined)])
        let resp = try JSONDecoder().decode(GetDataResponse.self, from: data)
        guard resp.status == .success else { throw APIClientError.apiError("status=false") }

        var out: [String: PriceSnapshot] = [:]
        for t in resp.symbols {
            guard let price = parseDouble(t.last) ?? parseDouble(t.highest) ?? parseDouble(t.lowest) else { continue }
            let at = parseServerDate(t.date)
            let sym = t.symbol.uppercased()
            out[sym] = PriceSnapshot(symbol: sym, price: price, fetchedAt: at)
        }
        return out
    }
}

private struct GetDataResponse: Codable {
    let status: APIStatus
    let symbols: [Ticker]

    struct Ticker: Codable {
        let symbol: String
        let last: String?
        let last_btc: String?
        let lowest: String?
        let highest: String?
        let date: String?
        let daily_change_percentage: String?
        let source_exchange: String?
    }
}

extension APIClient {
    private func parseServerDate(_ s: String?) -> Date {
        guard let s, !s.isEmpty else { return Date() }
        if let d = ISO.date(s) { return d }
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd HH:mm:ss"
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone(secondsFromGMT: 0)
        return df.date(from: s) ?? Date()
    }

    private func parseDouble(_ s: String?) -> Double? {
        guard let s else { return nil }
        return Double(s)
    }

    func fetchPrice_viaGetData(for symbol: String) async throws -> PriceSnapshot {
        let sym = symbol.uppercased()
        let data = try await get("getData", query: [URLQueryItem(name: "symbol", value: sym)])
        let resp = try JSONDecoder().decode(GetDataResponse.self, from: data)
        guard resp.status == .success else { throw APIClientError.apiError("status=false") }

        guard let t = resp.symbols.first(where: { $0.symbol.caseInsensitiveCompare(sym) == .orderedSame }) ?? resp.symbols.first else {
            throw APIClientError.decodeFailed("No symbols array in response.")
        }

        guard let price = parseDouble(t.last) ?? parseDouble(t.highest) ?? parseDouble(t.lowest) else {
            let preview = String(data: data, encoding: .utf8) ?? "<non-utf8>"
            throw APIClientError.decodeFailed("No numeric price in 'last/highest/lowest'. Body: \(preview.prefix(200))")
        }

        let at = parseServerDate(t.date)
        return PriceSnapshot(symbol: sym, price: price, fetchedAt: at)
    }

    func fetchPrices_viaGetData(for symbols: [String]) async throws -> [String: PriceSnapshot] {
        let uniqueSyms = Array(NSOrderedSet(array: symbols.map { $0.uppercased() })) as! [String]
        guard !uniqueSyms.isEmpty else { return [:] }

        return try await withThrowingTaskGroup(of: PriceSnapshot.self) { group in
            for sym in uniqueSyms {
                group.addTask {
                    try Task.checkCancellation()
                    return try await fetchPrice_viaGetData(for: sym)
                }
            }
            var out: [String: PriceSnapshot] = [:]
            do {
                while let snap = try await group.next() {
                    out[snap.symbol] = snap
                }
                return out
            } catch {
                group.cancelAll()
                throw error
            }
        }
    }
}
