//
//  StateViews.swift
//  CryptoHolder
//
//  Created by Weeraphot Bumbaugh on 9/25/25.
//
import SwiftUI

struct LoadingStateView: View {
    var text: String = "Loading…"
    var body: some View {
        VStack(spacing: 8) { ProgressView(); Text(text).padding(.top, 2) }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct EmptyStateView: View {
    var title: String
    var systemImage: String = "tray"
    var subtitle: String? = nil
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil
    var body: some View {
        VStack(spacing: 10) {
            ContentUnavailableView(title, systemImage: systemImage, description: subtitle.map(Text.init))
            if let actionTitle, let action { Button(actionTitle, action: action).buttonStyle(.borderedProminent) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ErrorStateView: View {
    var message: String
    var retry: (() -> Void)? = nil
    var body: some View {
        VStack(spacing: 10) {
            Text("Something went wrong").font(.headline).foregroundStyle(.red)
            Text(message).font(.caption).multilineTextAlignment(.center).foregroundStyle(.secondary).padding(.horizontal)
            if let retry { Button("Retry", action: retry).buttonStyle(.borderedProminent) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity).padding()
    }
}
