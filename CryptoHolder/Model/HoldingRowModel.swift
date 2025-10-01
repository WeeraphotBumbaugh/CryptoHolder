//
//  HoldingRowModel.swift
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/25/25.
//
import Foundation

struct HoldingRowModel: Identifiable, Hashable {
    let id: String
    let symbol: String
    let buyPrice: Double
    let buyAt: Date
    let currentPrice: Double?
    let delta: Double?
    let pct: Double?
    let note: String?

    init(h: Holding, snap: PriceSnapshot?) {
        self.id = h.stableKey
        self.symbol = h.wrappedSymbol
        self.buyPrice = h.buyPrice
        self.buyAt = h.wrappedBuyAt
        self.currentPrice = snap?.price
        if let c = snap?.price {
            self.delta = c - h.buyPrice
            self.pct = h.buyPrice != 0 ? (c - h.buyPrice) / h.buyPrice : nil
        } else {
            self.delta = nil
            self.pct = nil
        }
        self.note = h.cleanedNote
    }
}
