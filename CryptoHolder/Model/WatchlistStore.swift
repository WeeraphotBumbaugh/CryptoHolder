//
//  WatchlistStore.swift
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/25/25.
//
import Foundation
import Combine

enum WatchlistError: LocalizedError {
    case invalidSymbol(String)
    case duplicate(String)
    case limitReached(Int)
    case emptyInput

    var errorDescription: String? {
        switch self {
        case .invalidSymbol(let s): return "Invalid symbol: \(s)"
        case .duplicate(let s):     return "Already on watchlist: \(s)"
        case .limitReached(let n):  return "Watchlist is limited to \(n) symbols"
        case .emptyInput:           return "Please enter at least one symbol"
        }
    }
}

@MainActor
final class WatchlistStore: ObservableObject {
    static let key = "watchlistSymbols"
    static let maxCount = 4

    private let defaults: UserDefaults
    @Published private(set) var symbols: [String] = []

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    func load() {
        let raw = defaults.array(forKey: Self.key) as? [String] ?? []
        symbols = normalizeMany(raw).prefix(Self.maxCount).map { $0 }
        persist()
    }

    @discardableResult
    func add(_ raw: String) throws -> [String] {
        let sym = try normalizeOrThrow(raw)
        guard !symbols.contains(sym) else { throw WatchlistError.duplicate(sym) }
        guard symbols.count < Self.maxCount else { throw WatchlistError.limitReached(Self.maxCount) }

        symbols.append(sym)
        persist()
        return symbols
    }

    @discardableResult
    func toggle(_ raw: String) throws -> [String] {
        let sym = try normalizeOrThrow(raw)
        if let idx = symbols.firstIndex(of: sym) {
            symbols.remove(at: idx)
            persist()
            return symbols
        } else {
            return try add(sym)
        }
    }

    @discardableResult
    func remove(_ raw: String) -> [String] {
        let sym = normalize(raw)
        symbols.removeAll { $0 == sym }
        persist()
        return symbols
    }

    @discardableResult
    func setFromList(_ input: String) throws -> [String] {
        let pieces = splitInput(input)
        let cleaned = try pieces.map { try normalizeOrThrow(String($0)) }
        let unique = Array(NSOrderedSet(array: cleaned)) as! [String]
        let limited = Array(unique.prefix(Self.maxCount))
        guard !limited.isEmpty else { throw WatchlistError.emptyInput }

        symbols = limited
        persist()
        return symbols
    }

    func contains(_ raw: String) -> Bool {
        let sym = normalize(raw)
        return symbols.contains(sym)
    }


    private func persist() {
        defaults.set(symbols, forKey: Self.key)
    }

    private func splitInput(_ input: String) -> [Substring] {
        input.split { $0 == "," || $0.isWhitespace }.filter { !$0.isEmpty }
    }

    private func normalize(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
    }

    private func isValid(_ sym: String) -> Bool {
        let allowed = CharacterSet.alphanumerics
        return (2...10).contains(sym.count) && sym.unicodeScalars.allSatisfy(allowed.contains)
    }

    private func normalizeOrThrow(_ raw: String) throws -> String {
        let sym = normalize(raw)
        guard isValid(sym) else { throw WatchlistError.invalidSymbol(raw) }
        return sym
    }

    private func normalizeMany(_ arr: [String]) -> [String] {
        let mapped = arr.map(normalize).filter(isValid)
        return Array(NSOrderedSet(array: mapped)) as! [String]
    }
}
