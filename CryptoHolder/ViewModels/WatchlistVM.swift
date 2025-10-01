//
//  WatchlistVM.swift
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/25/25.
//
import SwiftUI
import Combine

enum WatchlistState: Equatable { case idle, loading, loaded, empty, failed(String) }

@MainActor
final class WatchlistVM: ObservableObject {
    @Published private(set) var symbols: [String] = []
    @Published private(set) var prices: [String: PriceSnapshot] = [:]
    @Published var state: WatchlistState = .idle
    @Published var alertMessage: String?

    let store: WatchlistStore
    private var refreshTask: Task<Void, Never>?
    private var lastSymbolsKey: String = ""

    init(store: WatchlistStore) {
        self.store = store
        self.symbols = store.symbols
        self.state = symbols.isEmpty ? .empty : .loaded
    }

    convenience init() { self.init(store: WatchlistStore()) }

    deinit { refreshTask?.cancel() }

    func add(_ raw: String) {
        do { try store.add(raw); syncFromStore() }
        catch { alertMessage = AppError.userMessage(error) }
    }

    func toggle(_ raw: String) {
        do { _ = try store.toggle(raw); syncFromStore() }
        catch { alertMessage = AppError.userMessage(error) }
    }

    func setFromList(_ input: String) {
        do { _ = try store.setFromList(input); syncFromStore() }
        catch { alertMessage = AppError.userMessage(error) }
    }

    func remove(_ sym: String) {
        _ = store.remove(sym)
        syncFromStore()
    }

    func removeAll() {
        for s in store.symbols { _ = store.remove(s) }
        syncFromStore()
    }

    func refreshPrices() {
        let syms = Array(symbols.prefix(WatchlistStore.maxCount))
        guard !syms.isEmpty else {
            prices = [:]
            state = .empty
            return
        }
        schedulePriceRefresh(for: syms)
    }

    private func schedulePriceRefresh(for syms: [String], debounce: UInt64 = 350_000_000) {
        let key = syms.joined(separator: ",")
        lastSymbolsKey = key
        state = .loading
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
                    self.state = .loaded
                }
            } catch {
                if key != self.lastSymbolsKey { return }
                await MainActor.run {
                    let msg = AppError.userMessage(error)
                    self.alertMessage = msg
                    self.state = .failed(msg)
                }
            }
        }
    }

    private func syncFromStore() {
        symbols = store.symbols
        state = symbols.isEmpty ? .empty : .loaded
        refreshPrices()
    }

    var symbolsKey: String { symbols.joined(separator: ",") }
}


#if DEBUG
extension WatchlistVM {
    func previewSetSymbols(_ syms: [String]) {
        self.symbols = syms.map { $0.uppercased() }
        self.state = symbols.isEmpty ? .empty : .loaded
    }
    func previewInjectPrices(_ map: [String: Double], at: Date = .now) {
        var snaps: [String: PriceSnapshot] = [:]
        for (sym, price) in map {
            snaps[sym.uppercased()] = PriceSnapshot(symbol: sym.uppercased(), price: price, fetchedAt: at)
        }
        self.prices = snaps
        self.state = symbols.isEmpty ? .empty : .loaded
    }
}
#endif
