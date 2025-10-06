import Foundation

struct JSONManager {
    static func getDocumentsDirectory() -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    // Bestehend
    static func save<T: Codable>(_ object: T, to filename: String) {
        let url = getDocumentsDirectory().appendingPathComponent(filename)
        do {
            let data = try JSONEncoder().encode(object)
            try data.write(to: url)
        } catch {
            print("⚠️ Fehler beim Speichern: \(error)")
        }
    }

    // Bestehend
    static func load<T: Codable>(_ filename: String, as type: T.Type) -> T? {
        let url = getDocumentsDirectory().appendingPathComponent(filename)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    // 🔸 Neu: Speichere in tmp und gib URL zurück
    @discardableResult
    static func saveTemporary<T: Codable>(_ object: T, filename: String) -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        do {
            let data = try JSONEncoder().encode(object)
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            print("⚠️ Fehler beim Speichern (tmp): \(error)")
            return nil
        }
    }

    // 🔸 Neu: direkt von URL laden
    static func loadFromURL<T: Codable>(_ url: URL, as type: T.Type) -> T? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }
}
