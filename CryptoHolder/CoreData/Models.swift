//
//  Models.swift
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/24/25.
import Foundation

public enum APIStatus: Codable, Hashable {
    case success, failure
    public init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if let s = try? c.decode(String.self) {
            self = s.lowercased() == "success" ? .success : .failure
        } else if let b = try? c.decode(Bool.self) {
            self = b ? .success : .failure
        } else {
            throw DecodingError.dataCorruptedError(in: c, debugDescription: "status not String/Bool")
        }
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self { case .success: try c.encode("success"); case .failure: try c.encode("false") }
    }
}

public struct CryptoListResponse: Hashable {
    public let status: APIStatus
    public let resultsetSize: Int
    public let result: [CryptoObject]
}

public struct CryptoObject: Codable, Identifiable, Hashable {
    public let symbol: String
    public let name: String
    public let source: String
    public var id: String { symbol }
}
