//
//  HoldingStore.swift
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/25/25.
//
import CoreData

struct HoldingStore {

    let container: NSPersistentContainer
    init(container: NSPersistentContainer) { self.container = container }

    var viewContext: NSManagedObjectContext { container.viewContext }

    func fetchAll() throws -> [Holding] {
        let req: NSFetchRequest<Holding> = Holding.fetchRequest()
        req.sortDescriptors = [NSSortDescriptor(keyPath: \Holding.buyAt, ascending: false)]
        return try viewContext.fetch(req)
    }

    @discardableResult
    func create(symbol: String, buyPrice: Double, buyAt: Date, note: String?) throws -> Holding {
        let h = Holding(context: viewContext)
        h.id = UUID()
        h.symbol = symbol.uppercased()
        h.buyPrice = buyPrice
        h.buyAt = buyAt
        h.note = note
        try save()
        return h
    }

    func update(_ h: Holding, symbol: String, buyPrice: Double, buyAt: Date, note: String?) throws {
        h.symbol = symbol.uppercased()
        h.buyPrice = buyPrice
        h.buyAt = buyAt
        h.note = note
        try save()
    }

    func delete(_ h: Holding) throws {
        viewContext.delete(h)
        try save()
    }

    func delete(at offsets: IndexSet, in items: [Holding]) throws {
        for idx in offsets { viewContext.delete(items[idx]) }
        try save()
    }

    struct MergeReport {
        let added: Int
        let updated: Int
        let skipped: Int
    }

    @discardableResult
    func merge(from dtos: [HoldingDTO]) throws -> MergeReport {
        var added = 0, updated = 0, skipped = 0

        for dto in dtos {
            guard let buyAt = ISO.date(dto.buyAtISO) else {
                skipped += 1
                continue
            }

            let req: NSFetchRequest<Holding> = Holding.fetchRequest()
            req.fetchLimit = 1
            req.predicate = NSPredicate(format: "symbol ==[c] %@ AND buyAt == %@", dto.symbol, buyAt as NSDate)
            let existed = try viewContext.count(for: req) > 0

            _ = try Holding.upsert(from: dto, in: viewContext)

            if existed { updated += 1 } else { added += 1 }
        }

        try save()
        return MergeReport(added: added, updated: updated, skipped: skipped)
    }

    func save() throws {
        if viewContext.hasChanges {
            try viewContext.save()
        }
    }
}
