import Foundation

public enum AppLanguage: String, Codable, CaseIterable, Identifiable {
    case system = "system"
    case spanish = "es"
    case english = "en"

    public var id: String { rawValue }

    public var resolvedIsEnglish: Bool {
        switch self {
        case .spanish:
            return false
        case .english:
            return true
        case .system:
            let preferred = Locale.preferredLanguages.first?.lowercased() ?? "en"
            return !preferred.hasPrefix("es")
        }
    }
}

public enum AppTheme: String, Codable, CaseIterable, Identifiable {
    case system = "system"
    case light = "light"
    case dark = "dark"

    public var id: String { rawValue }
}

public struct FanInfo: Identifiable, Codable, Equatable {
    public var id: Int { index }
    public let index: Int
    public let name: String
    public let currentRPM: Double
    public let minRPM: Double
    public let maxRPM: Double
    public let targetRPM: Double
    public let isManualHardwareMode: Bool

    public init(
        index: Int,
        name: String,
        currentRPM: Double,
        minRPM: Double,
        maxRPM: Double,
        targetRPM: Double,
        isManualHardwareMode: Bool
    ) {
        self.index = index
        self.name = name
        self.currentRPM = currentRPM
        self.minRPM = minRPM
        self.maxRPM = maxRPM
        self.targetRPM = targetRPM
        self.isManualHardwareMode = isManualHardwareMode
    }

    public var speedPercentage: Double {
        let range = max(maxRPM - minRPM, 1.0)
        let clamped = min(max(currentRPM - minRPM, 0.0), range)
        return (clamped / range) * 100.0
    }
}

public enum SensorCategory: String, Codable, CaseIterable {
    case cpu = "CPU"
    case gpu = "GPU"
    case battery = "Batería"
    case storage = "Almacenamiento"
    case system = "Sistema"
}

public struct TempSensor: Identifiable, Codable, Equatable {
    public var id: String { key }
    public let key: String
    public let name: String
    public let celsius: Double
    public let category: SensorCategory

    public init(key: String, name: String, celsius: Double, category: SensorCategory) {
        self.key = key
        self.name = name
        self.celsius = celsius
        self.category = category
    }

    public func formatted(fahrenheit: Bool) -> String {
        if fahrenheit {
            let f = celsius * 9.0 / 5.0 + 32.0
            return String(format: "%.1f °F", f)
        }
        return String(format: "%.1f °C", celsius)
    }
}

public enum FanControlMode: Codable, Equatable {
    case automatic
    case constant(rpm: Double)
    case sensorBased(sensorKey: String, minTemp: Double, maxTemp: Double)

    public var displayName: String {
        switch self {
        case .automatic:
            return "Automático"
        case .constant(let rpm):
            return "Fijo (\(Int(rpm)) RPM)"
        case .sensorBased(let key, let minT, let maxT):
            return "Sensor \(key) (\(Int(minT))°–\(Int(maxT))°C)"
        }
    }

    public var shortBadge: String {
        switch self {
        case .automatic: return "AUTO"
        case .constant: return "MANUAL"
        case .sensorBased: return "CURVA"
        }
    }
}

public enum FanPreset: String, Codable, CaseIterable, Identifiable {
    case automatic = "Automático"
    case silent = "Silencioso"
    case balanced = "Equilibrado"
    case performance = "Alto Rendimiento"
    case fullBlast = "Turbo Máximo"
    case custom = "Personalizado"

    public var id: String { rawValue }

    public var iconName: String {
        switch self {
        case .automatic: return "applelogo"
        case .silent: return "moon.fill"
        case .balanced: return "gauge.medium"
        case .performance: return "flame.fill"
        case .fullBlast: return "wind"
        case .custom: return "slider.horizontal.3"
        }
    }

    public var subtitle: String {
        switch self {
        case .automatic: return "Control original de macOS"
        case .silent: return "Velocidad mínima y silenciosa"
        case .balanced: return "Curva térmica 55°C → 85°C"
        case .performance: return "Curva fría 45°C → 72°C"
        case .fullBlast: return "100% de ventilación constante"
        case .custom: return "Configuración personalizada"
        }
    }
}

public struct AppSettings: Codable, Equatable {
    public var pollingInterval: Double = 2.0
    public var useFahrenheit: Bool = false
    public var showRPMInMenuBar: Bool = true
    public var showTempInMenuBar: Bool = true
    public var emergencyOverrideEnabled: Bool = true
    public var emergencyTempCelsius: Double = 96.0
    public var activePreset: FanPreset = .automatic
    public var fanModes: [Int: FanControlMode] = [:]
    public var language: AppLanguage = .system
    public var theme: AppTheme = .system

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        pollingInterval = try c.decodeIfPresent(Double.self, forKey: .pollingInterval) ?? 2.0
        useFahrenheit = try c.decodeIfPresent(Bool.self, forKey: .useFahrenheit) ?? false
        showRPMInMenuBar = try c.decodeIfPresent(Bool.self, forKey: .showRPMInMenuBar) ?? true
        showTempInMenuBar = try c.decodeIfPresent(Bool.self, forKey: .showTempInMenuBar) ?? true
        emergencyOverrideEnabled = try c.decodeIfPresent(Bool.self, forKey: .emergencyOverrideEnabled) ?? true
        emergencyTempCelsius = try c.decodeIfPresent(Double.self, forKey: .emergencyTempCelsius) ?? 96.0
        activePreset = try c.decodeIfPresent(FanPreset.self, forKey: .activePreset) ?? .automatic
        fanModes = try c.decodeIfPresent([Int: FanControlMode].self, forKey: .fanModes) ?? [:]
        language = try c.decodeIfPresent(AppLanguage.self, forKey: .language) ?? .system
        theme = try c.decodeIfPresent(AppTheme.self, forKey: .theme) ?? .system
    }
}

public struct SystemSnapshot: Codable {
    public let fans: [FanInfo]
    public let sensors: [TempSensor]
    public let smcAvailable: Bool
    public let errorMessage: String?

    public init(fans: [FanInfo], sensors: [TempSensor], smcAvailable: Bool, errorMessage: String? = nil) {
        self.fans = fans
        self.sensors = sensors
        self.smcAvailable = smcAvailable
        self.errorMessage = errorMessage
    }
}
