import SpriteKit

// Prototip için tüm sayılar burada. Denge ayarı yaparken yalnızca bu dosyayı değiştirmek yeterli.

enum GameConfig {
    static let sceneSize = CGSize(width: 390, height: 844)
    static let startingLives = 20
    static let startingGold = 250
    static let sellRefundRate = 0.7

    // Şimşek asası (kurallar sonra belirlenecek; şimdilik 30 sn bekleme)
    static let lightningCooldown: TimeInterval = 30
    static let lightningRadius: CGFloat = 75
    static let lightningDamage = 3          // kaç "yakalama" değerinde hasar
    static let lightningStun: TimeInterval = 1.2

    // Yem atma (kurallar sonra belirlenecek)
    static let baitStockMax = 3
    static let baitRegenTime: TimeInterval = 8
    static let baitPileDuration: TimeInterval = 3
    static let baitPileRadius: CGFloat = 48

    static func waveBonus(waveNumber: Int) -> Int { 20 + waveNumber * 5 }
}

// MARK: - Yakalama şansı

enum CatchLevel {
    case high, medium, low, never

    var chance: Double {
        switch self {
        case .high: return 0.8
        case .medium: return 0.5
        case .low: return 0.2
        case .never: return 0
        }
    }
}

// MARK: - Oltalar (kuleler)

enum TowerKind: CaseIterable {
    case lrf, surf, spin, jig, aji

    var title: String {
        switch self {
        case .lrf: return "LRF"
        case .surf: return "Surf"
        case .spin: return "Spin"
        case .jig: return "Jig"
        case .aji: return "Aji"
        }
    }

    var baitName: String {
        switch self {
        case .lrf: return "küçük silikon"
        case .surf: return "kum kurdu"
        case .spin: return "döner kaşık"
        case .jig: return "metal jig"
        case .aji: return "mikro jig"
        }
    }

    var cost: Int {
        switch self {
        case .lrf: return 70
        case .surf: return 110
        case .spin: return 90
        case .jig: return 120
        case .aji: return 100
        }
    }

    var range: CGFloat {
        switch self {
        case .lrf: return 105
        case .surf: return 185
        case .spin: return 125
        case .jig: return 115
        case .aji: return 120
        }
    }

    /// İki atış arasındaki süre (saniye)
    var cooldown: TimeInterval {
        switch self {
        case .lrf: return 0.55
        case .surf: return 1.6
        case .spin: return 1.0
        case .jig: return 1.3
        case .aji: return 0.8
        }
    }

    /// Başarılı yakalamada canlıdan düşen "can" miktarı
    var power: Int {
        switch self {
        case .surf, .jig: return 2
        default: return 1
        }
    }

    var baitSpeed: CGFloat {
        switch self {
        case .surf: return 320
        case .jig: return 300
        default: return 420
        }
    }

    /// Havadaki (zıplayan) canlıyı yalnızca bunlar yakalar
    var canHitAirborne: Bool { self == .aji || self == .surf }

    /// Spin: yemin düştüğü yerdeki canlıları yavaşlatır
    var slowsArea: Bool { self == .spin }

    var color: UIColor {
        switch self {
        case .lrf: return UIColor(red: 0.95, green: 0.55, blue: 0.20, alpha: 1)
        case .surf: return UIColor(red: 0.85, green: 0.25, blue: 0.30, alpha: 1)
        case .spin: return UIColor(red: 0.90, green: 0.85, blue: 0.30, alpha: 1)
        case .jig: return UIColor(red: 0.60, green: 0.65, blue: 0.75, alpha: 1)
        case .aji: return UIColor(red: 0.55, green: 0.35, blue: 0.85, alpha: 1)
        }
    }
}

// MARK: - Su canlıları

enum CreatureKind: CaseIterable {
    case hamsi, istavrit, yengec, ucanBalik

    var title: String {
        switch self {
        case .hamsi: return "Hamsi"
        case .istavrit: return "İstavrit"
        case .yengec: return "Yengeç"
        case .ucanBalik: return "Uçan balık"
        }
    }

    var emoji: String {
        switch self {
        case .hamsi: return "🐟"
        case .istavrit: return "🐠"
        case .yengec: return "🦀"
        case .ucanBalik: return "🐟"
        }
    }

    var emojiSize: CGFloat {
        switch self {
        case .hamsi: return 18
        case .istavrit: return 22
        case .yengec: return 28
        case .ucanBalik: return 24
        }
    }

    /// Kaç yakalama gerektiği (küçükler 1, büyükler birkaç)
    var hp: Int {
        switch self {
        case .hamsi: return 1
        case .istavrit: return 1
        case .yengec: return 4
        case .ucanBalik: return 1
        }
    }

    var speed: CGFloat {
        switch self {
        case .hamsi: return 55
        case .istavrit: return 105
        case .yengec: return 32
        case .ucanBalik: return 75
        }
    }

    var reward: Int {
        switch self {
        case .hamsi: return 3
        case .istavrit: return 6
        case .yengec: return 12
        case .ucanBalik: return 5
        }
    }

    /// Bu kadar saniye yem yerse çatlar
    var satietyMax: CGFloat {
        switch self {
        case .yengec: return 6
        default: return 4
        }
    }

    var jumps: Bool { self == .ucanBalik }
}

/// Tasarım dokümanındaki yakalama tablosu
func catchLevel(tower: TowerKind, creature: CreatureKind) -> CatchLevel {
    switch (tower, creature) {
    case (.lrf, .hamsi): return .high
    case (.lrf, .istavrit): return .medium
    case (.lrf, .yengec): return .never
    case (.lrf, .ucanBalik): return .low

    case (.surf, .hamsi): return .low
    case (.surf, .istavrit): return .low
    case (.surf, .yengec): return .medium
    case (.surf, .ucanBalik): return .medium

    case (.spin, .hamsi): return .medium
    case (.spin, .istavrit): return .high
    case (.spin, .yengec): return .never
    case (.spin, .ucanBalik): return .low

    case (.jig, .hamsi): return .never
    case (.jig, .istavrit): return .low
    case (.jig, .yengec): return .high
    case (.jig, .ucanBalik): return .never

    case (.aji, .hamsi): return .medium
    case (.aji, .istavrit): return .high
    case (.aji, .yengec): return .never
    case (.aji, .ucanBalik): return .high
    }
}

// MARK: - Dalgalar

struct SpawnGroup {
    let kind: CreatureKind
    let count: Int
    let interval: TimeInterval
    let startDelay: TimeInterval
}

enum Waves {
    static let all: [[SpawnGroup]] = [
        // 1
        [SpawnGroup(kind: .hamsi, count: 8, interval: 1.0, startDelay: 0)],
        // 2
        [SpawnGroup(kind: .hamsi, count: 14, interval: 0.7, startDelay: 0)],
        // 3
        [SpawnGroup(kind: .hamsi, count: 8, interval: 0.8, startDelay: 0),
         SpawnGroup(kind: .istavrit, count: 6, interval: 1.0, startDelay: 3)],
        // 4
        [SpawnGroup(kind: .hamsi, count: 10, interval: 0.7, startDelay: 0),
         SpawnGroup(kind: .yengec, count: 4, interval: 2.5, startDelay: 2)],
        // 5
        [SpawnGroup(kind: .istavrit, count: 8, interval: 0.8, startDelay: 0),
         SpawnGroup(kind: .ucanBalik, count: 7, interval: 1.2, startDelay: 2)],
        // 6
        [SpawnGroup(kind: .hamsi, count: 16, interval: 0.5, startDelay: 0),
         SpawnGroup(kind: .istavrit, count: 8, interval: 0.9, startDelay: 3),
         SpawnGroup(kind: .yengec, count: 5, interval: 2.0, startDelay: 5),
         SpawnGroup(kind: .ucanBalik, count: 8, interval: 1.0, startDelay: 8)],
    ]
}
