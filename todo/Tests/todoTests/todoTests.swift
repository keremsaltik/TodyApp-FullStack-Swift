@testable import todo
import Foundation
import JWT
import Testing

// These tests need no database, no environment variables and no running app.
@Suite("Auth and configuration")
struct todoTests {
    @Test("A missing or blank variable stops startup and is named in the error", arguments: [nil, "", "  \n"])
    func rejectsMissingValue(value: String?) throws {
        let error = #expect(throws: ConfigurationError.self) {
            try requireValue(value, for: "JWT_SECRET")
        }
        #expect(error?.description.contains("JWT_SECRET") == true)
    }

    @Test("A valid token returns the same user, and another key rejects it")
    func tokenIsTiedToItsKey() async throws {
        let payload = makePayload(expiresIn: 3600)
        let keys = await makeKeys()
        let token = try await keys.sign(payload)

        let verified = try await keys.verify(token, as: UserPayload.self)
        #expect(verified.userID == payload.userID)
        #expect(verified.mail == payload.mail)

        let otherKeys = await makeKeys()
        await #expect(throws: JWTError.self) {
            try await otherKeys.verify(token, as: UserPayload.self)
        }
    }

    @Test("An expired token is rejected")
    func rejectsExpiredToken() async throws {
        let keys = await makeKeys()
        let token = try await keys.sign(makePayload(expiresIn: -3600))

        await #expect(throws: JWTError.self) {
            try await keys.verify(token, as: UserPayload.self)
        }
    }

    private func makePayload(expiresIn seconds: TimeInterval) -> UserPayload {
        UserPayload(userID: UUID(), mail: "test@example.com", exp: .init(value: Date().addingTimeInterval(seconds)))
    }

    /// Uses a new random key on every call, so no key is stored in the code.
    private func makeKeys() async -> JWTKeyCollection {
        await JWTKeyCollection().add(hmac: HMACKey(from: UUID().uuidString), digestAlgorithm: .sha256)
    }
}
