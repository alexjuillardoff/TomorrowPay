import Foundation

/// Helpers de persistance Codable dans `UserDefaults`. Centralise le pattern
/// `JSONEncoder().encode → set` et `data → JSONDecoder().decode` que les stores
/// réécrivent indépendamment. Repris tel quel de RideXplorers.
enum UserDefaultsCodec {
    /// Encode `value` en JSON et le stocke sous `key`. Échec silencieux (la
    /// persistance d'une préférence n'est jamais critique pour le runtime).
    static func saveJSON<T: Encodable>(_ value: T, key: String, defaults: UserDefaults = .standard) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        defaults.set(data, forKey: key)
    }

    /// Décode `T` depuis `key`. Renvoie `nil` si la clé est vide ou si le
    /// décodage échoue (forme migrée, schéma incompatible, etc.).
    static func loadJSON<T: Decodable>(_ type: T.Type, key: String, defaults: UserDefaults = .standard) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
