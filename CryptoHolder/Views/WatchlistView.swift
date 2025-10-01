//
//  WatchlistView.swift
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/25/25.
//
import SwiftUI

struct WatchlistView: View {
    @EnvironmentObject private var vm: WatchlistVM
    @State private var singleInput: String = ""
    @State private var bulkInput: String = ""

    private var limitText: String { "\(vm.symbols.count)/\(WatchlistStore.maxCount)" }
    private var canAddMore: Bool { vm.symbols.count < WatchlistStore.maxCount }
    private var alertBinding: Binding<Bool> {
        Binding(get: { vm.alertMessage != nil }, set: { if !$0 { vm.alertMessage = nil } })
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 8) {
                        TextField("Add symbol (e.g. BTC)", text: $singleInput)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                        Button("Add") { addSingle() }
                            .buttonStyle(.borderedProminent)
                            .disabled(singleInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !canAddMore)
                    }
                    HStack {
                        Text("Limit")
                        Spacer()
                        Text(limitText)
                            .monospaced()
                            .foregroundStyle(canAddMore ? AnyShapeStyle(.secondary) : AnyShapeStyle(.red))
                    }
                } footer: {
                    Text("Symbols are uppercased, deduplicated, and limited to \(WatchlistStore.maxCount).")
                }

                Section("Prices") {
                    switch vm.state {
                    case .idle, .loading:
                        HStack { ProgressView(); Text("Loading…") }
                    case .empty:
                        ContentUnavailableView("No symbols yet", systemImage: "star", description: Text("Add up to \(WatchlistStore.maxCount) to track prices."))
                    case .failed(let msg):
                        ErrorStateView(message: msg) { vm.refreshPrices() }
                            .listRowInsets(EdgeInsets())
                    case .loaded:
                        ForEach(vm.symbols, id: \.self) { sym in
                            PriceRow(symbol: sym, snapshot: vm.prices[sym])
                                .swipeActions {
                                    Button(role: .destructive) { vm.remove(sym) } label: { Label("Remove", systemImage: "trash") }
                                }
                        }
                    }
                }

                Section("Paste a list (comma or space separated)") {
                    TextField("e.g. btc, eth  sol   usdt", text: $bulkInput, axis: .vertical)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                    HStack {
                        Button("Replace with list") { vm.setFromList(bulkInput) }.buttonStyle(.bordered)
                        Button("Clear input") { bulkInput = "" }.buttonStyle(.bordered)
                        Spacer()
                        Button("Remove All", role: .destructive) { vm.removeAll() }.disabled(vm.symbols.isEmpty)
                    }
                }
            }
            .navigationTitle("Watchlist")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { vm.refreshPrices() } label: { Image(systemName: "arrow.clockwise") }
                        .disabled(vm.symbols.isEmpty)
                }
            }

            .task(id: vm.symbolsKey) {
                vm.refreshPrices()
            }
            .refreshable {
                vm.refreshPrices()
            }

            .alert("Oops", isPresented: alertBinding) {
                Button("OK") { vm.alertMessage = nil }
            } message: {
                Text(vm.alertMessage ?? "")
            }
        }
    }

    private func addSingle() {
        let raw = singleInput
        singleInput = ""
        vm.add(raw)
    }
}

private struct PriceRow: View {
    let symbol: String
    let snapshot: PriceSnapshot?

    var body: some View {
        HStack {
            Text(symbol).font(.headline)
            Spacer()
            if let snap = snapshot {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(Fmt.money(snap.price)).bold()
                    Text(ISO.string(snap.fetchedAt)).font(.caption).foregroundStyle(.secondary)
                }
            } else {
                ProgressView().controlSize(.mini)
            }
        }
    }
}


#Preview {
    let vm = WatchlistVM()
    vm.previewSetSymbols(["BTC","ETH","SOL"])
    vm.previewInjectPrices(["BTC": 109_521.70, "ETH": 3_964.16, "SOL": 175.22])
    return NavigationStack { WatchlistView().environmentObject(vm) }
}
