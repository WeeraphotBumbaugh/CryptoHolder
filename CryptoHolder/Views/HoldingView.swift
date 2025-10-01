//
//  HoldingView.swift
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/25/25.
//
import SwiftUI
import UniformTypeIdentifiers

private enum HoldingSheet: Identifiable {
    case add
    case edit(Holding)
    var id: String {
        switch self {
        case .add: return "add"
        case .edit(let h): return "edit-\(h.objectID.uriRepresentation().absoluteString)"
        }
    }
}

@MainActor
struct HoldingView: View {
    @StateObject private var vm: HoldingVM
    @State private var sheet: HoldingSheet? = nil
    @State private var confirmDelete: Holding? = nil
    @State private var isExporting = false
    @State private var isImporting = false

    init(vm: HoldingVM? = nil) {
        _vm = StateObject(wrappedValue: vm ?? HoldingVM())
    }

    private var alertBinding: Binding<Bool> {
        Binding(get: { vm.alertMessage != nil }, set: { if !$0 { vm.alertMessage = nil } })
    }

    var body: some View {
        NavigationStack {
            Group {
                switch vm.state {
                case .idle, .loading:
                    LoadingStateView()
                case .empty:
                    EmptyStateView(title: "No holdings yet", systemImage: "wallet.bifold", subtitle: "Tap + to add your first one.")
                case .loaded:
                    List {
                        ForEach(vm.rows) { row in
                            HoldingRow(row: row)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    if let h = vm.holdings.first(where: { $0.stableKey == row.id }) {
                                        sheet = .edit(h)
                                    }
                                }
                                .swipeActions {
                                    if let h = vm.holdings.first(where: { $0.stableKey == row.id }) {
                                        Button(role: .destructive) { confirmDelete = h } label: { Label("Delete", systemImage: "trash") }
                                        Button { sheet = .edit(h) } label: { Label("Edit", systemImage: "pencil") }
                                    }
                                }
                        }
                        .onDelete { offsets in
                            let ids = offsets.map { vm.rows[$0].id }
                            let targets = vm.holdings.enumerated().filter { ids.contains($0.element.stableKey) }.map(\.offset)
                            vm.delete(at: IndexSet(targets))
                        }
                    }
                    .task(id: vm.holdings.map(\.wrappedSymbol).sorted().joined(separator: ",")) {
                        vm.refreshPricesForHoldings(max: 4)
                    }
                    .refreshable {
                        vm.refreshPricesForHoldings(max: 4)
                    }

                case .failed(let msg):
                    ErrorStateView(message: msg) { vm.reload() }
                }
            }
            .navigationTitle("Holdings")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 16) {
                        Button { isExporting = true } label: { Image(systemName: "square.and.arrow.up") }
                            .disabled(vm.rows.isEmpty)
                        Button { isImporting = true } label: { Image(systemName: "tray.and.arrow.down") }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { sheet = .add } label: { Image(systemName: "plus") }
                }
            }
            .sheet(item: $sheet) { s in
                switch s {
                case .add:
                    HoldingFormView(mode: .add, vm: vm)
                case .edit(let h):
                    HoldingFormView(mode: .edit(h), vm: vm)
                }
            }
            .fileExporter(isPresented: $isExporting,
                          document: vm.makeExportDocument(includeCurrent: true),
                          contentType: .json,
                          defaultFilename: "holdings") { result in
                if case .failure(let error) = result { vm.alertMessage = AppError.userMessage(error) }
            }
            .fileImporter(isPresented: $isImporting, allowedContentTypes: [.json], allowsMultipleSelection: false) { result in
                do {
                    guard case .success(let urls) = result, let url = urls.first else { return }
                    let data = try Data(contentsOf: url)
                    _ = vm.importFromJSONData(data)
                    vm.alertMessage = "Imported"
                } catch {
                    vm.alertMessage = AppError.userMessage(error)
                }
            }
            .alert("Delete holding?", isPresented: .constant(confirmDelete != nil), actions: {
                Button("Cancel", role: .cancel) { confirmDelete = nil }
                Button("Delete", role: .destructive) {
                    if let h = confirmDelete { vm.delete(h) }
                    confirmDelete = nil
                }
            }, message: {
                if let h = confirmDelete {
                    Text("\(h.wrappedSymbol) @ \(Fmt.money(h.buyPrice)) on \(Fmt.shortDateTime.string(from: h.wrappedBuyAt))")
                } else { Text("") }
            })
            .alert("Info", isPresented: alertBinding) {
                Button("OK") { vm.alertMessage = nil }
            } message: {
                Text(vm.alertMessage ?? "")
            }
        }
        .task {
            if case .idle = vm.state { vm.reload() }
        }
    }
}

private struct HoldingRow: View {
    let row: HoldingRowModel

    private var isGain: Bool { (row.delta ?? 0) >= 0 }
    private var arrowName: String { isGain ? "arrow.up.right" : "arrow.down.right" }
    private var trendColor: Color { isGain ? .green : .red }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(row.symbol).font(.headline)
                Text("\(Fmt.money(row.buyPrice)) • \(Fmt.shortDateTime.string(from: row.buyAt))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if let current = row.currentPrice {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(Fmt.money(current)).bold().monospacedDigit()
                    HStack(spacing: 6) {
                        Image(systemName: arrowName).symbolRenderingMode(.hierarchical)
                        Text(row.delta.map { Fmt.money(abs($0)) } ?? "—").monospacedDigit()
                        Text(row.pct.map(Fmt.pct) ?? "").monospacedDigit()
                    }
                    .font(.caption)
                    .foregroundStyle(trendColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .allowsTightening(true)
                }
            } else {
                ProgressView().controlSize(.mini)
            }
        }
        .padding(.vertical, 2)
    }
}


#Preview {
    let pc = PersistenceController.preview
    let vm = HoldingVM(container: pc.container)
    vm.reload()
    vm.previewInjectPrices(["BTC": 109_521.70, "ETH": 3_964.16])
    return HoldingView(vm: vm)
}
