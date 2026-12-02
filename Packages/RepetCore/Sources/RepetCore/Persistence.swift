import Foundation

/// Абстракция хранилища — позволяет подменять его в тестах.
public protocol DataStorage {
    func load() -> AppData
    func save(_ data: AppData) throws
}

/// Хранение данных в JSON-файле в папке Documents.
public final class JSONFileStorage: DataStorage {
    private let url: URL

    public init(url: URL) { self.url = url }

    public static func `default`() -> JSONFileStorage {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return JSONFileStorage(url: dir.appendingPathComponent("repetpro.json"))
    }

    public func load() -> AppData {
        guard let data = try? Data(contentsOf: url) else { return AppData() }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode(AppData.self, from: data)) ?? AppData()
    }

    public func save(_ data: AppData) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(data).write(to: url, options: .atomic)
    }
}

/// Хранилище в памяти — для тестов и превью.
public final class InMemoryStorage: DataStorage {
    public private(set) var saved: AppData
    public init(_ data: AppData = AppData()) { saved = data }
    public func load() -> AppData { saved }
    public func save(_ data: AppData) throws { saved = data }
}
