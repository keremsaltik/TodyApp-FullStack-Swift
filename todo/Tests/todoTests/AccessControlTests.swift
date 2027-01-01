@testable import todo
import Fluent
import FluentSQLiteDriver
import Foundation
import JWT
import Testing
import VaporTesting

// Uses a new in-memory database and a random key for every test. No real database, no environment variables.
@Suite("Access control", .serialized)
struct AccessControlTests {
    // MARK: - Users

    @Test("User details: 401 without login, 404 for another user, 200 for yourself")
    func readUser() async throws {
        try await withApp { app in
            let (me, other) = try await (signUp("me", app), signUp("other", app))

            #expect(try await send(.GET, "users/\(me.id)", app).status == .unauthorized)
            #expect(try await send(.GET, "users/me", app).status == .unauthorized)

            let foreign = try await send(.GET, "users/\(other.id)", app, token: me.token)
            #expect(foreign.status == .notFound)
            #expect(!foreign.body.string.contains(other.mail))

            for path in ["users/\(me.id)", "users/me"] {
                let own = try await send(.GET, path, app, token: me.token)
                #expect(own.status == .ok)
                #expect(try own.content.decode(UserResponseContent.self).mail == me.mail)
                #expect(!own.body.string.lowercased().contains("password"))
            }
        }
    }

    @Test("Delete user: 401 without login, 404 for another user, nothing is deleted")
    func deleteUserIsRefused() async throws {
        try await withApp { app in
            let (me, other) = try await (signUp("me", app), signUp("other", app))

            // The old endpoint took a mail prefix from the body. It must be ignored now.
            let body = ["mail": "other"]
            #expect(try await send(.DELETE, "users/\(other.id)", app, body: body).status == .unauthorized)
            #expect(try await send(.DELETE, "users/\(other.id)", app, token: me.token, body: body).status == .notFound)
            #expect(try await User.query(on: app.db).count() == 2)
        }
    }

    @Test("Deleting your account removes you and your todos, and nobody else's")
    func deleteOwnUser() async throws {
        try await withApp { app in
            // "me" is a prefix of "me2": the old prefix match would have deleted both.
            let (me, other) = try await (signUp("me", app), signUp("me2", app))
            _ = try await addTodo("mine", app, me)
            let otherTodo = try await addTodo("theirs", app, other)

            #expect(try await send(.DELETE, "users/\(me.id)", app, token: me.token, body: ["mail": "me"]).status == .noContent)

            #expect(try await User.query(on: app.db).all().map(\.id) == [other.id])
            #expect(try await Todo.query(on: app.db).all().map(\.id) == [otherTodo])

            // The token is still valid for a while, but the account is gone.
            #expect(try await send(.GET, "users/me", app, token: me.token).status == .notFound)
            #expect(try await send(.POST, "todos", app, token: me.token, body: todoBody("late")).status == .unauthorized)
        }
    }

    // MARK: - Todos

    @Test("Every todo address needs login")
    func todosNeedLogin() async throws {
        try await withApp { app in
            let me = try await signUp("me", app)
            let id = try await addTodo("mine", app, me)

            #expect(try await send(.GET, "todos", app).status == .unauthorized)
            #expect(try await send(.POST, "todos", app, body: todoBody("x")).status == .unauthorized)
            #expect(try await send(.GET, "todos/\(id)", app).status == .unauthorized)
            #expect(try await send(.PUT, "todos/\(id)", app, body: todoBody("x")).status == .unauthorized)
            #expect(try await send(.DELETE, "todos/\(id)", app).status == .unauthorized)
            #expect(try await Todo.query(on: app.db).all().map(\.title) == ["mine"])
        }
    }

    @Test("Another user's todo looks exactly like a missing one")
    func foreignTodo() async throws {
        try await withApp { app in
            let (me, other) = try await (signUp("me", app), signUp("other", app))
            let id = try await addTodo("theirs", app, other)

            for method in [HTTPMethod.GET, .PUT, .DELETE] {
                let body = method == .PUT ? todoBody("stolen", done: true) : nil
                let foreign = try await send(method, "todos/\(id)", app, token: me.token, body: body)
                let missing = try await send(method, "todos/\(UUID())", app, token: me.token, body: body)
                #expect(foreign.status == .notFound)
                #expect(foreign.status == missing.status)
                #expect(try json(foreign) == json(missing))
            }

            let list = try await send(.GET, "todos", app, token: me.token)
            #expect(try list.content.decode(Page<TodoResponseContent>.self).items.isEmpty)

            let todo = try #require(try await Todo.find(id, on: app.db))
            #expect(todo.title == "theirs")
            #expect(todo.isCompleted == false)
        }
    }

    @Test("You can read, complete and delete your own todo")
    func ownTodo() async throws {
        try await withApp { app in
            let me = try await signUp("me", app)
            let id = try await addTodo("mine", app, me)

            let read = try await send(.GET, "todos/\(id)", app, token: me.token)
            #expect(read.status == .ok)
            #expect(try read.content.decode(TodoResponseContent.self).user?.id == me.id)

            let list = try await send(.GET, "todos", app, token: me.token)
            #expect(try list.content.decode(Page<TodoResponseContent>.self).items.map(\.id) == [id])

            let update = try await send(.PUT, "todos/\(id)", app, token: me.token, body: todoBody("mine", done: true))
            #expect(update.status == .ok)
            #expect(try update.content.decode(TodoResponseContent.self).isCompleted == true)

            #expect(try await send(.DELETE, "todos/\(id)", app, token: me.token).status == .noContent)
            #expect(try await Todo.query(on: app.db).count() == 0)
        }
    }

    // MARK: - Login

    @Test("Login gives the same answer for a wrong password and an unknown mail")
    func loginDoesNotRevealAccounts() async throws {
        try await withApp { app in
            let me = try await signUp("me", app)
            let wrong = try await send(.POST, "users/login", app, body: ["mail": me.mail, "password": "wrong"])
            let unknown = try await send(.POST, "users/login", app, body: ["mail": "nobody@example.com", "password": "wrong"])

            #expect(wrong.status == .unauthorized)
            #expect(unknown.status == .unauthorized)
            #expect(try json(wrong) == json(unknown))
        }
    }

    // MARK: - Helpers

    private struct Account {
        let id: UUID
        let mail: String
        let token: String
    }

    /// Vapor loads `.env` files from the working directory. An empty one keeps the real files out of the tests.
    private static let leaveProjectFolder: Void = {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("todoTests-\(UUID())")
        try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        precondition(FileManager.default.changeCurrentDirectoryPath(folder.path))
    }()

    private func withApp(_ test: (Application) async throws -> Void) async throws {
        Self.leaveProjectFolder
        let app = try await Application.make(.testing)
        do {
            app.databases.use(.sqlite(.memory), as: .sqlite)
            app.passwords.use(.bcrypt(cost: 4))
            await app.jwt.keys.add(hmac: HMACKey(from: UUID().uuidString), digestAlgorithm: .sha256)
            app.migrations.add(CreateUser(), CreateTodo())
            try await app.autoMigrate()
            try routes(app)
            try await test(app)
        } catch {
            try await app.asyncShutdown()
            throw error
        }
        try await app.asyncShutdown()
    }

    private func send(
        _ method: HTTPMethod, _ path: String, _ app: Application,
        token: String? = nil, body: (any Content)? = nil
    ) async throws -> TestingHTTPResponse {
        var headers = HTTPHeaders()
        if let token { headers.bearerAuthorization = .init(token: token) }
        return try await app.testing().sendRequest(method, path, headers: headers) { request in
            if let body { try request.content.encode(body) }
        }
    }

    /// The whole decoded body, so every field is compared but the order of the keys does not matter.
    private func json(_ response: TestingHTTPResponse) throws -> NSDictionary {
        try #require(try JSONSerialization.jsonObject(with: Data(response.body.string.utf8)) as? NSDictionary)
    }

    private func signUp(_ name: String, _ app: Application) async throws -> Account {
        let mail = "\(name)@example.com"
        let register = try await send(.POST, "users", app, body: ["mail": mail, "password": "made-up", "fullName": name])
        #expect(register.status == .ok)
        #expect(!register.body.string.lowercased().contains("password"))

        let login = try await send(.POST, "users/login", app, body: ["mail": mail, "password": "made-up"])
        #expect(!login.body.string.lowercased().contains("password"))
        let content = try login.content.decode(LoginResponseContent.self)
        return Account(id: content.user.id, mail: mail, token: content.token)
    }

    private func todoBody(_ title: String, done: Bool = false) -> TodoRequestContent {
        TodoRequestContent(title: title, description: "", startDate: Date(), endDate: nil, isCompleted: done)
    }

    private func addTodo(_ title: String, _ app: Application, _ account: Account) async throws -> UUID {
        let response = try await send(.POST, "todos", app, token: account.token, body: todoBody(title))
        #expect(response.status == .ok)
        return try #require(try response.content.decode(TodoResponseContent.self).id)
    }
}
