//
//  CryptoVM.swift
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/24/25.
//
import Foundation

enum LoadState: Equatable { case idle, loading, loaded, failed(String) }

@MainActor
final class CryptoVM: ObservableObject {
    @Published private(set) var all: [CryptoObject] = []

    @Published var state: LoadState = .idle
    @Published var search: String = ""

    // Windowing for "infinite" scroll
    @Published private(set) var visible: [CryptoObject] = []
    private var visibleCount: Int = 0
    private let chunkSize: Int = 50

    private lazy var api: APIClient? = {
        do { return try APIClient() }
        catch {
            Task { @MainActor in
                self.state = .failed(AppError.userMessage(error))
            }
            return nil
        }
    }()

    func firstLoad() async {
        guard case .idle = state else { return }
        state = .loading
        do {
            guard let api else { return }
            let resp = try await api.fetchCryptoList(resultsetSize: nil, symbol: nil)
            self.all = resp.result
            self.state = .loaded
            rebuildVisible(resetWindow: true)
        } catch {
            self.state = .failed(AppError.userMessage(error)) 
        }
    }

    private var filteredAll: [CryptoObject] {
        let searchText = search.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !searchText.isEmpty else { return all }
        return all.filter { item in
            item.symbol.lowercased().contains(searchText) || item.name.lowercased().contains(searchText)
        }
    }

    func rebuildVisible(resetWindow: Bool) {
        let source = filteredAll
        if resetWindow {
            visibleCount = min(chunkSize, source.count)
        } else {
            visibleCount = min(visibleCount, source.count)
        }
        visible = Array(source.prefix(visibleCount))
    }

    func loadMoreIfNeeded(current item: CryptoObject) {
        guard case .loaded = state else { return }
        guard let last = visible.last, last.id == item.id else { return }

        let source = filteredAll
        if visibleCount < source.count {
            visibleCount = min(visibleCount + chunkSize, source.count)
            visible = Array(source.prefix(visibleCount))
        }
    }
}

