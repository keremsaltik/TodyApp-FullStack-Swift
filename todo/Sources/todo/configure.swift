import NIOSSL
import Fluent
import FluentPostgresDriver
import Vapor
import JWT

// configures your application
public func configure(_ app: Application) async throws {
    // uncomment to serve files from /Public folder
    // app.middleware.use(FileMiddleware(publicDirectory: app.directory.publicDirectory))

    app.databases.use(DatabaseConfigurationFactory.postgres(configuration: .init(
        hostname: Environment.get("DATABASE_HOST") ?? "localhost",
        port: Environment.get("DATABASE_PORT").flatMap(Int.init(_:)) ?? SQLPostgresConfiguration.ianaPortNumber,
        username: Environment.get("DATABASE_USERNAME") ?? "YOUR_DB_USERNAME",
        password: Environment.get("DATABASE_PASSWORD") ?? "",
        database: Environment.get("DATABASE_NAME") ?? "YOUR_DB_NAME",
        tls: .prefer(try .init(configuration: .clientDefault)))
                                                            
        // Eğer hata verirse
        //tls:.disable
    ), as: .psql)

    
    // JWT signing key. There is deliberately no default: the app must not start without it.
    let jwtSecret = try requireValue(Environment.get("JWT_SECRET"), for: "JWT_SECRET")
    await app.jwt.keys.add(hmac: HMACKey(from: jwtSecret), digestAlgorithm: .sha256)
    
    app.migrations.add(CreateUser())
    app.migrations.add(CreateTodo())
    
    

    // register routes
    try routes(app)
}

/// Returns the value, or throws if the environment variable is missing or blank.
func requireValue(_ value: String?, for name: String) throws -> String {
    guard let value, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
        throw ConfigurationError.missingEnvironmentVariable(name)
    }
    return value
}

enum ConfigurationError: LocalizedError, CustomStringConvertible {
    case missingEnvironmentVariable(String)

    var description: String {
        switch self {
        case .missingEnvironmentVariable(let name):
            return "Environment variable \(name) is missing or empty. Set it before starting the app (see README.md)."
        }
    }

    var errorDescription: String? { description }
}
