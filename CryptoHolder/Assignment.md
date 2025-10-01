# Mini‑Challenge: Crypto Holdings Tracker

Use FreeCryptoAPI to track 3–4 symbols. Show current price, your buy price/time, delta, and export/import JSON.

**API key (2 min)**
1) Sign up: https://freecryptoapi.com/documentation/
2) Put key in Info.plist as `FREECRYPTO_API_KEY`; read from `Bundle.main`.

**Requirements**
- **Watchlist (UserDefaults):** array of tickers (max 4). Add/remove UI.
- **Holdings (Core Data, `Holding`):** `id`, `symbol`, `buyPrice: Double`, `buyAt: Date`, `note: String?`.
- **Networking (async/await):** fetch current prices for selected symbols; build URLs with URLComponents; check 2xx before decoding; friendly errors.
- **Compare:** show Δ and % between current and buy price.
- **Export/Import:** `FileDocument` + `.fileExporter`/`.fileImporter` with JSON `[{symbol,buyPrice,buyAtISO,currentPrice,currentAtISO,note}]`. Merge by (`symbol`+`buyAt`).

**Stretch (~30m):** add quantity and show per‑symbol + total P/L.


Friendly error mapping & UI states (Crypto + Holdings + Watchlist)
Do: Centralize error → user message (reuse APIClientError.localizedDescription), ensure each screen shows Loading / Empty / Error with Retry.
Touch: CryptoVM, HoldingVM, WatchlistVM, their views.
Done when: No red console-only errors; users always see a readable message + Retry.
Join holdings with prices in VM
Do: In HoldingVM, compute per-holding currentPrice, delta, % from prices map (derive a light RowModel).
Touch: HoldingVM, HoldingRow (switch to RowModel).
Done when: Each row shows Current, Δ, and %, correct math, correct for 0 buyPrice.
Row polish: arrows, color, accessibility
Do: Green ↑ for gains, red ↓ for losses; VoiceOver-friendly labels (“up 2.3%”).
Touch: HoldingRow.
Done when: Colors & icons match sign; VoiceOver reads full summary.
Cancellation & throttling for price refresh
Do: Cancel in-flight requests when symbol set changes; debounce 300–500 ms.
Touch: HoldingVM.refreshPrices, WatchlistVM.refreshPrices (keep a Task? and cancel() before starting a new one).
Done when: Rapid edits don’t spam the API and UI stays responsive.
FileDocument for exporting
Do: Create HoldingsDocument: FileDocument that wraps [HoldingDTO] (include currentPrice/currentAtISO snapshot at export time).
Touch: new HoldingsDocument.swift, HoldingVM (method to build DTOs with snapshots).
Done when: Share sheet exports a .json file with the exact shape required.
Import/merge via .fileImporter
Do: Present importer, read [HoldingDTO], call HoldingStore.merge, show toast/alert “added/updated/skipped”.
Touch: HoldingView toolbar; reuse HoldingVM.importFromJSONData.
Done when: Import recreates/merges holdings; duplicates (symbol+buyAt) are skipped/updated.
Update AllCryptoView .onChange to iOS 17+ API
Do: Replace deprecated single-arg onChange(of:) with the newer overload (or the closure-only variant), ensure rebuilds windowed list on search.
Touch: AllCryptoView.
Done when: No deprecation warning; search works identically.
Watchlist actions from AllCrypto list
Do: Add a trailing button or context menu on each crypto row to Add/Remove from Watchlist; visually mark if already selected.
Touch: AllCryptoView, WatchlistStore methods.
Done when: Tapping toggles and persists; items already on the list are visibly indicated.
Previews with in-memory Core Data
Do: Use PersistenceController.preview in HoldingView / HoldingFormView / HoldingsRow previews; seed a few holdings.
Touch: Previews in those files.
Done when: Xcode previews render meaningful sample data.
App plumbing review
Do: Ensure managedObjectContext is injected where needed; @StateObject vs @ObservedObject used correctly; no force-unwraps.
Touch: CryptoHolderApp, ContentView, HoldingView, WatchlistView.
Done when: No runtime crashes from context/VM lifetimes; refresh tasks don’t leak.
Light tests (optional but quick)
Do: Unit tests for DTO round-trip, merge de-dupe (symbol+buyAt), and price join math (delta/%).
Touch: CryptoHolderTests.
Done when: Tests pass locally and catch a regression if DTO shape changes.
