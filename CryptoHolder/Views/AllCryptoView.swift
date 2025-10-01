//
//  AllCryptoView.swift
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/24/25.
//
import SwiftUI

struct AllCryptoView: View {
    @StateObject private var viewModel = CryptoVM()
    @EnvironmentObject private var watch: WatchlistVM
    @State private var showWatchAlert = false

    var body: some View {
        NavigationStack {
            Group {
                switch viewModel.state {
                case .idle:
                    EmptyStateView(title: "CryptoHoard", systemImage: "text.document", subtitle: "Tap to load the list.", actionTitle: "Load") {
                        Task { await viewModel.firstLoad() }
                    }
                case .loading:
                    LoadingStateView()
                case .loaded:
                    List(viewModel.visible) { crypto in
                        Row(crypto: crypto,
                            isWatched: watch.symbols.contains(crypto.symbol.uppercased()),
                            canAddMore: watch.symbols.count < WatchlistStore.maxCount,
                            toggle: {
                                let sym = crypto.symbol.uppercased()
                                if watch.symbols.contains(sym) {
                                    watch.remove(sym)
                                } else if watch.symbols.count < WatchlistStore.maxCount {
                                    watch.add(sym)
                                } else {
                                    watch.alertMessage = "You can track up to \(WatchlistStore.maxCount) symbols."
                                }
                            })
                        .onAppear { viewModel.loadMoreIfNeeded(current: crypto) }
                    }
                    .listStyle(.plain)
                case .failed(let message):
                    ErrorStateView(message: message) {
                        Task { await viewModel.firstLoad() }
                    }
                }
            }
            .navigationTitle("CryptoHoard")
        }
        .searchable(text: $viewModel.search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search symbol or name")
        .onChange(of: viewModel.search) { _, _ in
            viewModel.rebuildVisible(resetWindow: true)
        }
        .task {
            if case .idle = viewModel.state { await viewModel.firstLoad() }
        }
        .onChange(of: watch.alertMessage) { _, newValue in
            showWatchAlert = (newValue != nil)
        }
        .alert("Oops", isPresented: $showWatchAlert) {
            Button("OK") {
                showWatchAlert = false
                watch.alertMessage = nil
            }
        } message: {
            Text(watch.alertMessage ?? "")
        }
    }
}

private struct Row: View {
    let crypto: CryptoObject
    let isWatched: Bool
    let canAddMore: Bool
    let toggle: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(crypto.symbol).font(.headline)
                if !crypto.name.isEmpty { Text(crypto.name).font(.subheadline) }
                Text(crypto.source).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button(action: toggle) {
                Image(systemName: isWatched ? "eye.fill" : "eye").imageScale(.large)
            }
            .buttonStyle(.plain)
            .tint(isWatched ? .blue : .secondary)
            .disabled(!isWatched && !canAddMore)
        }
        .contentShape(Rectangle())
    }
}

#Preview {
    let watch = WatchlistVM()
    watch.previewSetSymbols(["BTC","ETH"])
    return AllCryptoView().environmentObject(watch)
}
