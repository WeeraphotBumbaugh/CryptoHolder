//
//  PriceModels.swift
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/25/25.
//
import Foundation

/// Canonical price snapshot you can join to rows later.
public struct PriceSnapshot: Hashable, Codable {
    public let symbol: String
    public let price: Double
    public let fetchedAt: Date
}
