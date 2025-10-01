//
//  HoldingVM.swift
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/25/25.
//
import SwiftUI
import CoreData

enum HoldingState: Equatable { case idle, loading, loaded, empty, failed(String) }

@MainActor
final class HoldingVM: ObservableObject {
    @Published private(set) var holdings: [Holding] = []
    @Published private(set) var rows: [HoldingRowModel] = []
    @Published var state: HoldingState = .idle
    @Published var alertMessage: String?
    @Published private(set) var prices: [String: PriceSnapshot] = [:]

    private let store: HoldingStore
    private var refreshTask: Task<Void, Never>?
    private var lastSymbolsKey: String = ""

    init(container: NSPersistentContainer = PersistenceController.shared.container) {
        self.store = HoldingStore(container: container)
    }

    deinit { refreshTask?.cancel() }

    func reload() {
        state = .loading
        do {
            let items = try store.fetchAll()
            holdings = items
            rebuildRows()
            state = items.isEmpty ? .empty : .loaded
        } catch {
            state = .failed(AppError.userMessage(error))
        }
    }

    func add(symbol: String, buyPrice: Double, buyAt: Date, note: String?) {
        do { _ = try store.create(symbol: symbol, buyPrice: buyPrice, buyAt: buyAt, note: note); reload() }
        catch { alertMessage = AppError.userMessage(error) }
    }

    func update(_ h: Holding, symbol: String, buyPrice: Double, buyAt: Date, note: String?) {
        do { try store.update(h, symbol: symbol, buyPrice: buyPrice, buyAt: buyAt, note: note); reload() }
        catch { alertMessage = AppError.userMessage(error) }
    }

    func delete(_ h: Holding) {
        do { try store.delete(h); reload() }
        catch { alertMessage = AppError.userMessage(error) }
    }

    func delete(at offsets: IndexSet) {
        do { try store.delete(at: offsets, in: holdings); reload() }
        catch { alertMessage = AppError.userMessage(error) }
    }

    func makeExportDTOs(includeCurrent: Bool = true) -> [HoldingDTO] {
        holdings.map { h in
            let snap = includeCurrent ? prices[h.wrappedSymbol] : nil
            return h.toDTO(current: snap.map { ($0.price, $0.fetchedAt) })
        }
    }

    func makeExportDocument(includeCurrent: Bool = true) -> HoldingsDocument {
        HoldingsDocument(items: makeExportDTOs(includeCurrent: includeCurrent))
    }

    func exportJSONData(pretty: Bool = true) -> Data? {
        let enc = JSONEncoder(); if pretty { enc.outputFormatting = [.prettyPrinted, .sortedKeys] }
        do { return try enc.encode(makeExportDTOs()) } catch { alertMessage = AppError.userMessage(error); return nil }
    }

    @discardableResult
    func importFromJSONData(_ data: Data) -> HoldingStore.MergeReport? {
        do {
            let dtos = try JSONDecoder().decode([HoldingDTO].self, from: data)
            let rep = try store.merge(from: dtos)
            reload()
            return rep
        } catch { alertMessage = AppError.userMessage(error); return nil }
    }

    func refreshPrices(for symbols: [String]) {
        let syms = Array(symbols.map { $0.uppercased() }.prefix(4))
        guard !syms.isEmpty else { return }
        schedulePriceRefresh(for: syms)
    }

    func refreshPricesForHoldings(max: Int = 4) {
        let syms = Array(Set(holdings.map { $0.wrappedSymbol })).sorted().prefix(max)
        refreshPrices(for: Array(syms))
    }

    private func schedulePriceRefresh(for syms: [String], debounce: UInt64 = 350_000_000) {
        let key = syms.joined(separator: ",")
        lastSymbolsKey = key
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: debounce)
            guard let self else { return }
            if Task.isCancelled { return }
            do {
                let snaps = try await APIClient().fetchPriceSnapshotsGetDataBatch(for: syms)
                if key != self.lastSymbolsKey { return }
                await MainActor.run {
                    self.prices = snaps
                    self.rebuildRows()
                }
            } catch {
                if key != self.lastSymbolsKey { return }
                await MainActor.run {
                    self.alertMessage = AppError.userMessage(error)
                }
            }
        }
    }

    private func rebuildRows() {
        rows = holdings.map { HoldingRowModel(h: $0, snap: prices[$0.wrappedSymbol]) }
    }
}


#if DEBUG
extension HoldingVM {
    func previewInjectPrices(_ map: [String: Double], at: Date = .now) {
        var snaps: [String: PriceSnapshot] = [:]
        for (sym, price) in map {
            snaps[sym.uppercased()] = PriceSnapshot(symbol: sym.uppercased(), price: price, fetchedAt: at)
        }
        self.prices = snaps
        self.rows = holdings.map { HoldingRowModel(h: $0, snap: snaps[$0.wrappedSymbol]) }
    }
}
#endif
