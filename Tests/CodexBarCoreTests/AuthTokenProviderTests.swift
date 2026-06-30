import Foundation
import Testing
@testable import CodexBarCore

@Test func readsAccessTokenFromTopLevelField() throws {
    let data = #"{"access_token":"token-top-level"}"#.data(using: .utf8)!

    let token = try AuthTokenProvider.extractToken(from: data)

    #expect(token == "token-top-level")
}

@Test func readsAccessTokenFromNestedTokensField() throws {
    let data = #"{"tokens":{"access_token":"token-nested"}}"#.data(using: .utf8)!

    let token = try AuthTokenProvider.extractToken(from: data)

    #expect(token == "token-nested")
}

@Test func reportsMissingToken() throws {
    let data = #"{"tokens":{}}"#.data(using: .utf8)!

    #expect(throws: AuthTokenError.missingAccessToken) {
        try AuthTokenProvider.extractToken(from: data)
    }
}
