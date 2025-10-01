//
//  HoldingDTO.swift
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/24/25.
//
import Foundation
import CoreData

struct HoldingDTO: Codable, Hashable {
    let symbol: String
    let buyPrice: Double
    let buyAtISO: String
    let note: String?

    let currentPrice: Double?
    let currentAtISO: String?
}

enum ISO {
    static let fmt: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
    static func string(_ date: Date) -> String {
        fmt.string(from: date)
    }
    static func date(_ iso: String) -> Date? {
        if let d = fmt.date(from: iso) { return d }
        let f2 = ISO8601DateFormatter()
        f2.formatOptions = [.withInternetDateTime]
        return f2.date(from: iso)
    }
}


extension Holding {
    
    var wrappedSymbol: String { (symbol ?? "").uppercased() }
        var wrappedBuyAt: Date { buyAt ?? .distantPast }
        var cleanedNote: String? {
            let trimmed = note?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return trimmed.isEmpty ? nil : trimmed
        }
    
    var stableKey: String {
            "\(wrappedSymbol)|\(wrappedBuyAt.timeIntervalSince1970)"
    }

    func toDTO(current: (price: Double, at: Date)? = nil) -> HoldingDTO {
        HoldingDTO(
            symbol: wrappedSymbol,
            buyPrice: buyPrice,
            buyAtISO: ISO.string(wrappedBuyAt),
            note: cleanedNote,
            currentPrice: current?.price,
            currentAtISO: current.map { ISO.string($0.at) }
        )
    }

    @discardableResult
    static func upsert(from dto: HoldingDTO, in ctx: NSManagedObjectContext) throws -> Holding {
        guard let buyAt = ISO.date(dto.buyAtISO) else {
            throw NSError(domain: "HoldingDTO", code: 1, userInfo: [NSLocalizedDescriptionKey: "Invalid buyAtISO: \(dto.buyAtISO)"])
        }

        let req: NSFetchRequest<Holding> = Holding.fetchRequest()
        req.fetchLimit = 1
        req.predicate = NSPredicate(format: "symbol ==[c] %@ AND buyAt == %@", dto.symbol, buyAt as NSDate)

        let existing = try ctx.fetch(req).first
        let obj = existing ?? Holding(context: ctx)

        if existing == nil { obj.id = UUID() }
        obj.symbol = dto.symbol.uppercased()
        obj.buyPrice = dto.buyPrice
        obj.buyAt = buyAt
        obj.note = dto.note

        return obj
    }
}
