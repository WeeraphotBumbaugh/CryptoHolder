//
//  HoldingFormView.swift
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/25/25.
//
import SwiftUI
import CoreData

struct HoldingFormView: View {
    enum Mode { case add, edit(Holding) }

    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var vm: HoldingVM

    private let mode: Mode

    @State private var symbol: String = ""
    @State private var buyPrice: String = ""
    @State private var buyAt: Date = Date()
    @State private var note: String = ""

    init(mode: Mode, vm: HoldingVM) {
        self.mode = mode
        self._vm = ObservedObject(initialValue: vm)
        if case .edit(let h) = mode {
            _symbol   = State(initialValue: h.wrappedSymbol)
            _buyPrice = State(initialValue: String(h.buyPrice))
            _buyAt    = State(initialValue: h.wrappedBuyAt)
            _note     = State(initialValue: h.note ?? "")
        }
    }

    private var parsedPrice: Double? {
        Double(buyPrice.replacingOccurrences(of: ",", with: ""))
    }

    private var canSave: Bool {
        !symbol.trimmingCharacters(in: .whitespaces).isEmpty && parsedPrice != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Symbol") {
                    TextField("e.g. BTC", text: $symbol)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                }
                Section("Buy Price") {
                    TextField("e.g. 42000", text: $buyPrice)
                        .keyboardType(.decimalPad)
                }
                Section("Buy Time") {
                    DatePicker("Date & Time", selection: $buyAt, displayedComponents: [.date, .hourAndMinute])
                }
                Section("Note (optional)") {
                    TextField("Notes…", text: $note)
                }
            }
            .navigationTitle(modeTitle)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }.disabled(!canSave)
                }
            }
        }
    }

    private var modeTitle: String {
        switch mode { case .add: return "New Holding"; case .edit: return "Edit Holding" }
    }

    private func save() {
        let sym = symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let price = parsedPrice ?? 0

        switch mode {
        case .add:
            vm.add(symbol: sym, buyPrice: price, buyAt: buyAt, note: note.isEmpty ? nil : note)
        case .edit(let h):
            vm.update(h, symbol: sym, buyPrice: price, buyAt: buyAt, note: note.isEmpty ? nil : note)
        }
        dismiss()
    }
}
