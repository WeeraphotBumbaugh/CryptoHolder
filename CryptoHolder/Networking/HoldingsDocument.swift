//
//  HoldingsDocument.swift
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/25/25.
//
import SwiftUI
import UniformTypeIdentifiers

struct HoldingsDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var items: [HoldingDTO]
    init(items: [HoldingDTO]) { self.items = items }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.items = try JSONDecoder().decode([HoldingDTO].self, from: data)
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try enc.encode(items)
        return .init(regularFileWithContents: data)
    }
}
