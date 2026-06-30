import Foundation
import Testing
@testable import CodexBarCore

@MainActor
@Test func refreshStoresLoadedSnapshot() async {
    let snapshot = UsageSnapshot(
        primary: UsageWindow(usedPercent: 3, windowMinutes: 300, resetDate: Date(timeIntervalSince1970: 100)),
        secondary: UsageWindow(usedPercent: 49, windowMinutes: 10080, resetDate: Date(timeIntervalSince1970: 200))
    )
    let store = UsageStore(fetcher: StubUsageFetcher(results: [.success(snapshot)]))

    await store.refresh()

    #expect(store.state.snapshot == snapshot)
    #expect(store.state.errorMessage == nil)
    #expect(store.state.isStale == false)
}

@MainActor
@Test func refreshFailureKeepsPreviousSnapshotAsStale() async {
    let snapshot = UsageSnapshot(
        primary: UsageWindow(usedPercent: 3, windowMinutes: 300, resetDate: Date(timeIntervalSince1970: 100)),
        secondary: UsageWindow(usedPercent: 49, windowMinutes: 10080, resetDate: Date(timeIntervalSince1970: 200))
    )
    let store = UsageStore(fetcher: StubUsageFetcher(results: [.success(snapshot), .failure(AuthTokenError.missingAccessToken)]))

    await store.refresh()
    await store.refresh()

    #expect(store.state.snapshot == snapshot)
    #expect(store.state.isStale == true)
    #expect(store.state.errorMessage == "Auth file does not contain an access token.")
}

private actor StubUsageFetcher: UsageFetching {
    private var results: [Result<UsageSnapshot, Error>]

    init(results: [Result<UsageSnapshot, Error>]) {
        self.results = results
    }

    func fetchUsage() async throws -> UsageSnapshot {
        let result = results.removeFirst()
        return try result.get()
    }
}
