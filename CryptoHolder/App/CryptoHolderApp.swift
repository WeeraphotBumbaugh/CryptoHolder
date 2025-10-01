//
//  CryptoHolderApp.swift
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/24/25.
//

import SwiftUI

@main
struct CryptoHolderApp: App {
    let persistenceController = PersistenceController.shared
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
