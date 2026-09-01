import Foundation
import SQLite3

private let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

/// One row of a query result — thin accessors over a live statement.
struct Row {
    fileprivate let stmt: OpaquePointer?
    func int(_ i: Int32) -> Int { Int(sqlite3_column_int64(stmt, i)) }
    func int64(_ i: Int32) -> Int64 { sqlite3_column_int64(stmt, i) }
    func double(_ i: Int32) -> Double { sqlite3_column_double(stmt, i) }
    func bool(_ i: Int32) -> Bool { sqlite3_column_int64(stmt, i) != 0 }
    func isNull(_ i: Int32) -> Bool { sqlite3_column_type(stmt, i) == SQLITE_NULL }
    func string(_ i: Int32) -> String {
        guard let c = sqlite3_column_text(stmt, i) else { return "" }
        return String(cString: c)
    }
    func optString(_ i: Int32) -> String? { isNull(i) ? nil : string(i) }
    /// Epoch-millis column -> Date (the unit the Flutter app stores).
    func date(_ i: Int32) -> Date { Date(timeIntervalSince1970: double(i) / 1000) }
    func optDate(_ i: Int32) -> Date? { isNull(i) ? nil : date(i) }
}

/// Owns the SQLite connection and schema. Uses `SQLite3` directly (no ORM),
/// mirroring the Flutter app's sqflite schema table-for-table.
final class Database {
    private var db: OpaquePointer?
    private let queue = DispatchQueue(label: "finapp.db")
    static let schemaVersion: Int32 = 3

    init(url: URL) throws {
        if sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, nil) != SQLITE_OK {
            throw err("open")
        }
        try exec("PRAGMA foreign_keys = ON;")
        try exec("PRAGMA journal_mode = WAL;")
        try migrate()
    }

    deinit { sqlite3_close(db) }

    private func err(_ what: String) -> NSError {
        let msg = db.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "unknown"
        return NSError(domain: "finapp.db", code: 1, userInfo: [NSLocalizedDescriptionKey: "\(what): \(msg)"])
    }

    func exec(_ sql: String) throws {
        try queue.sync {
            if sqlite3_exec(db, sql, nil, nil, nil) != SQLITE_OK { throw err("exec") }
        }
    }

    @discardableResult
    func run(_ sql: String, _ params: [Any?] = []) throws -> Int64 {
        try queue.sync {
            let stmt = try prepare(sql, params)
            defer { sqlite3_finalize(stmt) }
            if sqlite3_step(stmt) != SQLITE_DONE { throw err("run") }
            return sqlite3_last_insert_rowid(db)
        }
    }

    func query<T>(_ sql: String, _ params: [Any?] = [], _ map: (Row) -> T) throws -> [T] {
        try queue.sync {
            let stmt = try prepare(sql, params)
            defer { sqlite3_finalize(stmt) }
            var out: [T] = []
            while sqlite3_step(stmt) == SQLITE_ROW { out.append(map(Row(stmt: stmt))) }
            return out
        }
    }

    private func prepare(_ sql: String, _ params: [Any?]) throws -> OpaquePointer? {
        var stmt: OpaquePointer?
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) != SQLITE_OK { throw err("prepare") }
        var idx: Int32 = 1
        for p in params {
            switch p {
            case nil, is NSNull: sqlite3_bind_null(stmt, idx)
            case let v as Bool: sqlite3_bind_int64(stmt, idx, v ? 1 : 0)
            case let v as Int: sqlite3_bind_int64(stmt, idx, Int64(v))
            case let v as Int64: sqlite3_bind_int64(stmt, idx, v)
            case let v as Double: sqlite3_bind_double(stmt, idx, v)
            case let v as Date: sqlite3_bind_int64(stmt, idx, Int64(v.timeIntervalSince1970 * 1000))
            case let v as String: sqlite3_bind_text(stmt, idx, (v as NSString).utf8String, -1, SQLITE_TRANSIENT)
            default: sqlite3_bind_text(stmt, idx, ("\(p!)" as NSString).utf8String, -1, SQLITE_TRANSIENT)
            }
            idx += 1
        }
        return stmt
    }

    private func migrate() throws {
        var version = try query("PRAGMA user_version;") { $0.int(0) }.first ?? 0
        if version >= Int(Self.schemaVersion) { return }
        if version == 0 {
            try exec("""
                CREATE TABLE accounts (
                  id TEXT PRIMARY KEY,
                  name TEXT NOT NULL,
                  type TEXT NOT NULL,
                  currency TEXT NOT NULL,
                  opening_balance REAL NOT NULL DEFAULT 0,
                  color INTEGER NOT NULL,
                  icon TEXT NOT NULL,
                  archived INTEGER NOT NULL DEFAULT 0,
                  sort_order INTEGER NOT NULL DEFAULT 0,
                  credit_daily REAL NOT NULL DEFAULT 0,
                  credit_start_date INTEGER,
                  credit_principal REAL NOT NULL DEFAULT 0
                );
                CREATE TABLE categories (
                  id TEXT PRIMARY KEY,
                  name TEXT NOT NULL,
                  kind TEXT NOT NULL,
                  color INTEGER NOT NULL,
                  icon TEXT NOT NULL,
                  parent_id TEXT,
                  archived INTEGER NOT NULL DEFAULT 0,
                  sort_order INTEGER NOT NULL DEFAULT 0,
                  FOREIGN KEY (parent_id) REFERENCES categories(id) ON DELETE SET NULL
                );
                CREATE TABLE transactions_t (
                  id TEXT PRIMARY KEY,
                  type TEXT NOT NULL,
                  amount REAL NOT NULL,
                  account_id TEXT NOT NULL,
                  category_id TEXT,
                  to_account_id TEXT,
                  date INTEGER NOT NULL,
                  note TEXT,
                  payee TEXT,
                  created_at INTEGER NOT NULL,
                  FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE CASCADE,
                  FOREIGN KEY (to_account_id) REFERENCES accounts(id) ON DELETE SET NULL,
                  FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL
                );
                CREATE INDEX idx_tx_date ON transactions_t(date);
                CREATE INDEX idx_tx_account ON transactions_t(account_id);
                CREATE INDEX idx_tx_category ON transactions_t(category_id);
                CREATE TABLE budgets (
                  id TEXT PRIMARY KEY,
                  category_id TEXT NOT NULL,
                  amount REAL NOT NULL,
                  period TEXT NOT NULL,
                  start_date INTEGER NOT NULL,
                  FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE CASCADE
                );
            """)
            version = Int(Self.schemaVersion)   // fresh install already has every column
        }
        if version == 1 {
            // v1 -> v2: credit line (daily accrual) so an account can start negative.
            try exec("ALTER TABLE accounts ADD COLUMN credit_daily REAL NOT NULL DEFAULT 0;")
            try exec("ALTER TABLE accounts ADD COLUMN credit_start_date INTEGER;")
            version = 2
        }
        if version == 2 {
            // v2 -> v3: the credit's principal (loan amount), owed from the start date.
            try exec("ALTER TABLE accounts ADD COLUMN credit_principal REAL NOT NULL DEFAULT 0;")
            version = 3
        }
        try exec("PRAGMA user_version = \(Self.schemaVersion);")
    }
}

/// Where the database lives.
enum AppPaths {
    static var documentsDirectory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    }
    static var databaseURL: URL { documentsDirectory.appendingPathComponent("finapp.db") }
}
