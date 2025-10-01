//
//  Persistence.swift
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/24/25.
//
import CoreData

struct PersistenceController {
    static let shared = PersistenceController()

    @MainActor
    static let preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        let viewContext = result.container.viewContext
        let seed: [(String, Double, String?)] = [("BTC", 42000, "Bought dip"), ("ETH", 2600, nil)]
        for (sym, price, note) in seed {
            let h = Holding(context: viewContext)
            h.id = UUID()
            h.symbol = sym
            h.buyPrice = price
            h.buyAt = Date().addingTimeInterval(-86_400)
            h.note = note
        }
        try? viewContext.save()
        return result
    }()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "Model")
        if inMemory {
            if let desc = container.persistentStoreDescriptions.first {
                desc.url = URL(fileURLWithPath: "/dev/null")
            }
        }
        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                assertionFailure("Unresolved Core Data error: \(error), \(error.userInfo)")
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
    }
}
