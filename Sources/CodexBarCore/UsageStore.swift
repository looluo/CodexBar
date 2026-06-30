import Foundation
import Observation

public protocol UsageFetching: Sendable {
    func fetchUsage() async throws -> UsageSnapshot
}

extension UsageService: UsageFetching {}

public struct UsageViewState: Equatable, Sendable {
    public var snapshot: UsageSnapshot?
    public var isRefreshing: Bool
    public var isStale: Bool
    public var errorMessage: String?

    public init(
        snapshot: UsageSnapshot? = nil,
        isRefreshing: Bool = false,
        isStale: Bool = false,
        errorMessage: String? = nil
    ) {
        self.snapshot = snapshot
        self.isRefreshing = isRefreshing
        self.isStale = isStale
        self.errorMessage = errorMessage
    }
}

@MainActor
@Observable
public final class UsageStore {
    public private(set) var state: UsageViewState

    private let fetcher: UsageFetching

    public init(fetcher: UsageFetching = UsageService(), initialState: UsageViewState = UsageViewState()) {
        self.fetcher = fetcher
        self.state = initialState
    }

    public func refresh() async {
        state.isRefreshing = true
        state.errorMessage = nil

        do {
            let snapshot = try await fetcher.fetchUsage()
            state = UsageViewState(
                snapshot: snapshot,
                isRefreshing: false,
                isStale: false,
                errorMessage: nil
            )
        } catch {
            state = UsageViewState(
                snapshot: state.snapshot,
                isRefreshing: false,
                isStale: state.snapshot != nil,
                errorMessage: (error as? LocalizedError)?.errorDescription ?? String(describing: error)
            )
        }
    }
}
