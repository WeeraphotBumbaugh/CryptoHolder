//
//  CryptoHolderTests.swift
//  CryptoHolderTests
//
//  Created by Weeraphot Bumbaugh on 9/25/25.
//
import XCTest
@testable import CryptoHolder

@MainActor
final class CryptoHolderTests: XCTestCase {
        
    func makePreviewPC() -> PersistenceController {
        PersistenceController.preview
    }
        
    func test_ISO_RoundTrip() {
        let now = Date()
        let s = ISO.string(now)
        let d = ISO.date(s)
        XCTAssertNotNil(d)
    }
        
    func test_HoldingDTO_RoundTrip_And_Merge() throws {
        let pc = makePreviewPC()
        let ctx = pc.container.viewContext
        
        let h = Holding(context: ctx)
        h.id = UUID()
        h.symbol = "BTC"
        h.buyPrice = 42000
        h.buyAt = Date(timeIntervalSince1970: 1_700_000_000)
        h.note = "dip"
        try ctx.save()
        
        let dto = h.toDTO(current: (price: 45123.45, at: Date(timeIntervalSince1970: 1_700_000_100)))
        let data = try JSONEncoder().encode([dto])
        let decoded = try JSONDecoder().decode([HoldingDTO].self, from: data)
        XCTAssertEqual(decoded.count, 1)
        
        let store = HoldingStore(container: pc.container)
        let countBefore = try store.fetchAll().count
        _ = try store.merge(from: decoded)
        let all = try store.fetchAll()
        XCTAssertGreaterThanOrEqual(all.count, countBefore)
        XCTAssertTrue(all.contains { $0.wrappedSymbol == "BTC" })
    }
        
    func test_HoldingStore_Dedup_ByStableKey() throws {
        let pc = makePreviewPC()
        let store = HoldingStore(container: pc.container)
        
        let buyAt = Date(timeIntervalSince1970: 1_700_123_456)
        _ = try store.create(symbol: "ETH", buyPrice: 2000, buyAt: buyAt, note: nil)
        
        let dup = HoldingDTO(symbol: "ETH",
                             buyPrice: 2000,
                             buyAtISO: ISO.string(buyAt),
                             note: nil,
                             currentPrice: nil,
                             currentAtISO: nil)
        
        let countBefore = try store.fetchAll().count
        _ = try store.merge(from: [dup])
        let countAfter = try store.fetchAll().count
        
        XCTAssertEqual(countAfter, countBefore)
    }
        
    func test_RowModel_Delta_Percent() {
        let pc = makePreviewPC()
        let ctx = pc.container.viewContext
        
        let h = Holding(context: ctx)
        h.id = UUID()
        h.symbol = "SOL"
        h.buyPrice = 100
        h.buyAt = Date()
        
        let snap = PriceSnapshot(symbol: "SOL", price: 120, fetchedAt: Date())
        let row = HoldingRowModel(h: h, snap: snap)
        
        XCTAssertEqual(row.delta ?? .infinity, 20, accuracy: 0.0001)
        XCTAssertEqual(row.pct ?? .infinity, 0.2, accuracy: 0.0001)
    }
    
    
    func test_Watchlist_Normalize_And_Cap() throws {
        let suite = "test.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suite) else {
            XCTFail("Failed to make test defaults"); return
        }
        defaults.removePersistentDomain(forName: suite)
        
        let s = WatchlistStore(defaults: defaults)
        
        try s.add(" eth ")
        try s.add("BTC")
        try s.add("sol")
        try s.add("Usdt")
        XCTAssertEqual(s.symbols.count, 4)
        XCTAssertEqual(Set(s.symbols), Set(["ETH","BTC","SOL","USDT"]))
        
        do {
            try s.add("xrp")
            XCTFail("Should not allow > 4")
        } catch {
        }
        
        _ = s.remove("USDT")
        try s.add("xrp")
        XCTAssertTrue(s.symbols.contains("XRP"))
    }
}
