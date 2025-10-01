//
//  ContentView.swift
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/24/25.
//
import SwiftUI

struct ContentView: View {
    @StateObject private var watch = WatchlistVM()

    var body: some View {
        TabView {
            WatchlistView()
                .tabItem { Label("WatchList", systemImage: "eye.fill") }
            HoldingView()
                .tabItem { Label("Holding", systemImage: "wallet.bifold.fill") }
            AllCryptoView()
                .tabItem { Label("Crypto", systemImage: "bitcoinsign.circle.fill") }
        }
        .environmentObject(watch)
    }
}

#Preview { ContentView() }
