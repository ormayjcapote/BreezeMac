import SwiftUI
import AppKit
import BreezeCore

extension AppTheme {
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var nsAppearance: NSAppearance? {
        switch self {
        case .system: return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        }
    }

    var iconName: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }

    func next() -> AppTheme {
        switch self {
        case .system: return .light
        case .light: return .dark
        case .dark: return .system
        }
    }
}

struct L10n {
    let en: Bool

    init(_ language: AppLanguage) {
        self.en = language.resolvedIsEnglish
    }

    // MARK: - General / Header / Footer
    var appBadge: String { en ? "FREE · OPEN SOURCE" : "GRATUITO · OPEN SOURCE" }
    var simBadge: String { en ? "SIMULATION MODE" : "MODO SIMULACIÓN" }
    var appSubtitle: String { en ? "SMC thermal & fan controller for macOS" : "Control térmico y de ventiladores SMC para macOS" }
    var donate: String { en ? "Donate" : "Donar" }
    var donatePayPal: String { en ? "Donate via PayPal" : "Donar por PayPal" }
    var donateHelp: String { en ? "Support BreezeMac with a PayPal donation" : "Apoyar BreezeMac con una donación por PayPal" }
    var automatic: String { en ? "Automatic" : "Automático" }
    var restoreAutoHelp: String { en ? "Restore all fans to native macOS automatic control" : "Devolver todos los ventiladores al control automático de macOS" }
    var settingsHelp: String { en ? "Settings, theme, language & SMC permissions" : "Ajustes, tema, idioma y permisos SMC" }
    var settingsTitle: String { en ? "BreezeMac Settings" : "Ajustes de BreezeMac" }
    var done: String { en ? "Done" : "Listo" }
    var close: String { en ? "Close" : "Cerrar" }
    var cancel: String { en ? "Cancel" : "Cancelar" }
    var apply: String { en ? "Apply" : "Aplicar" }
    var copy: String { en ? "Copy" : "Copiar" }
    var copied: String { en ? "Copied" : "Copiado" }
    var quit: String { en ? "Quit" : "Salir" }
    var mainPanel: String { en ? "Dashboard" : "Panel Principal" }
    var quickProfile: String { en ? "Quick Profile" : "Perfil rápido" }
    var quickProfiles: String { en ? "Quick Profiles" : "Perfiles rápidos" }
    var versionFooter: String { "BreezeMac v1.1 · MIT" }

    // MARK: - Banners & Status
    var emergencyBanner: String {
        en ? "Thermal protection active: high temperature detected. Fans ramped to maximum."
           : "Protección térmica activa: temperatura alta detectada. Ventiladores al máximo."
    }
    var helperBannerTitle: String {
        en ? "Enable smooth passwordless fan control"
           : "Activa el control fluido sin pedir contraseña"
    }
    var helperBannerSubtitle: String {
        en ? "macOS requires admin rights to write to AppleSMC. Install the secure helper once for automatic thermal curves."
           : "macOS exige permisos de administrador para escribir al SMC. Instala el ayudante una sola vez para usar curvas térmicas automáticas."
    }
    var installHelper: String { en ? "Install Helper" : "Instalar ayudante" }
    var simActive: String { en ? "Simulation active" : "Simulación activa" }
    var smcConnected: String { en ? "Connected to AppleSMC" : "Conectado a AppleSMC" }
    var smcDisconnected: String { en ? "AppleSMC unavailable" : "Sin conexión a AppleSMC" }

    // MARK: - Fans Section
    func fansHeading(_ count: Int) -> String {
        en ? "Fans (\(count))" : "Ventiladores (\(count))"
    }
    func avgRPM(_ rpm: Int) -> String {
        en ? "Average: \(rpm) RPM" : "Promedio: \(rpm) RPM"
    }
    var noFansDetected: String { en ? "No physical fans detected" : "No se detectaron ventiladores físicos" }
    var noFansMenuBar: String { en ? "No fans detected" : "Sin ventiladores detectados" }
    var noFansDesc: String {
        en ? "Some Macs (such as fanless Apple Silicon MacBook Air) have no internal fan, or AppleSMC access is restricted."
           : "Algunos Mac (como MacBook Air con Apple Silicon) no tienen ventilador, o el entorno actual bloquea el acceso a AppleSMC."
    }
    var enableSimButton: String {
        en ? "Enable Simulation Mode to preview UI"
           : "Activar Modo Simulación para probar la interfaz"
    }
    func minLabel(_ rpm: Int) -> String { en ? "Min: \(rpm)" : "Mín: \(rpm)" }
    func targetLabel(_ rpm: Int) -> String { en ? "Target: \(rpm)" : "Objetivo: \(rpm)" }
    func maxLabel(_ rpm: Int) -> String { en ? "Max: \(rpm)" : "Máx: \(rpm)" }
    var customize: String { en ? "Customize..." : "Personalizar..." }

    // MARK: - Sensors & Chart
    func sensorsHeading(_ count: Int) -> String {
        en ? "Temperature Sensors (\(count))" : "Sensores de Temperatura (\(count))"
    }
    func maxTempSummary(name: String, formatted: String) -> String {
        en ? "Max: \(name) · \(formatted)" : "Máxima: \(name) · \(formatted)"
    }
    var noSensors: String {
        en ? "No SMC thermal sensors detected." : "No se detectaron sensores térmicos SMC."
    }
    var liveHistory: String { en ? "Real-time history" : "Historial en tiempo real" }
    var maxTempLegend: String { en ? "Max Temp" : "Temp. Máx" }
    var avgRPMLegend: String { en ? "Avg RPM" : "RPM Media" }

    // MARK: - Presets & Modes
    func presetTitle(_ preset: FanPreset) -> String {
        if !en { return preset.rawValue }
        switch preset {
        case .automatic: return "Automatic"
        case .silent: return "Silent"
        case .balanced: return "Balanced"
        case .performance: return "Performance"
        case .fullBlast: return "Full Blast"
        case .custom: return "Custom"
        }
    }

    func presetSubtitle(_ preset: FanPreset) -> String {
        if !en { return preset.subtitle }
        switch preset {
        case .automatic: return "Native macOS SMC control"
        case .silent: return "Quiet minimum speed"
        case .balanced: return "Thermal curve 55°C → 85°C"
        case .performance: return "Cool curve 45°C → 72°C"
        case .fullBlast: return "Constant 100% cooling"
        case .custom: return "Custom fan settings"
        }
    }

    func modeDisplayName(_ mode: FanControlMode) -> String {
        switch mode {
        case .automatic:
            return en ? "Automatic" : "Automático"
        case .constant(let rpm):
            return en ? "Fixed (\(Int(rpm)) RPM)" : "Fijo (\(Int(rpm)) RPM)"
        case .sensorBased(let key, let minT, let maxT):
            return "Sensor \(key) (\(Int(minT))°–\(Int(maxT))°C)"
        }
    }

    func modeBadge(_ mode: FanControlMode) -> String {
        switch mode {
        case .automatic: return "AUTO"
        case .constant: return "MANUAL"
        case .sensorBased: return en ? "CURVE" : "CURVA"
        }
    }

    // MARK: - Fan Control Sheet
    var modeTabAuto: String { en ? "Automatic" : "Automático" }
    var modeTabConstant: String { en ? "Constant RPM" : "RPM Fija" }
    var modeTabSensor: String { en ? "Sensor Curve" : "Curva por Sensor" }
    func fanCurrentRange(current: Int, min: Int, max: Int) -> String {
        en ? "Current: \(current) RPM  •  Range: \(min)–\(max) RPM"
           : "Actual: \(current) RPM  •  Rango: \(min)–\(max) RPM"
    }
    var nativeControlTitle: String { en ? "Native macOS control" : "Control nativo de macOS" }
    var nativeControlDesc: String {
        en ? "Apple's SMC controller will automatically manage this fan speed using the factory thermal profile."
           : "El controlador SMC de Apple gestionará automáticamente la velocidad de este ventilador según el perfil térmico de fábrica."
    }
    var targetSpeed: String { en ? "Target speed" : "Velocidad objetivo" }
    var minShort: String { en ? "Min" : "Mín" }
    var maxShort: String { en ? "Max" : "Máx" }
    var safeRangeHint: String {
        en ? "RPM values are always safely clamped to your hardware's physical limits."
           : "Las RPM siempre se limitan automáticamente al rango seguro del hardware."
    }
    var referenceSensor: String { en ? "Reference sensor" : "Sensor de referencia" }
    func startTemp(_ t: Int) -> String { en ? "Start temp: \(t) °C" : "Temp. inicio: \(t) °C" }
    func maxCurveTemp(_ t: Int) -> String { en ? "Max temp: \(t) °C" : "Temp. máxima: \(t) °C" }
    var curveHelperNotice: String {
        en ? "Install the privileged helper in Settings so thermal curves adjust automatically in the background without password prompts."
           : "Instala el ayudante en Ajustes para que la curva se ajuste automáticamente en segundo plano sin pedir contraseña."
    }

    // MARK: - Settings
    var appearanceAndLangSection: String { en ? "Appearance & Language" : "Apariencia e Idioma" }
    var languageLabel: String { en ? "Language" : "Idioma" }
    var themeLabel: String { en ? "Theme" : "Tema" }
    func languageOption(_ lang: AppLanguage) -> String {
        switch lang {
        case .system: return en ? "System" : "Sistema"
        case .spanish: return "Español"
        case .english: return "English"
        }
    }
    func themeOption(_ theme: AppTheme) -> String {
        switch theme {
        case .system: return en ? "System" : "Sistema"
        case .light: return en ? "Light" : "Claro"
        case .dark: return en ? "Dark" : "Oscuro"
        }
    }
    var themeHelp: String {
        en ? "Switch theme (System / Light / Dark)" : "Cambiar tema (Sistema / Claro / Oscuro)"
    }
    var langHelp: String {
        en ? "Switch language (English / Español)" : "Cambiar idioma (Español / English)"
    }

    var smcPermissionsSection: String { en ? "SMC Control Permissions" : "Permisos de control SMC" }
    var helperInstalledTitle: String { en ? "SMC helper installed (passwordless)" : "Ayudante SMC instalado (sin contraseña)" }
    var helperNotInstalledTitle: String { en ? "SMC helper not installed" : "Ayudante SMC no instalado" }
    var helperInstalledDesc: String {
        en ? "BreezeMac can adjust thermal curves smoothly in the background without password prompts."
           : "BreezeMac puede ajustar curvas térmicas en segundo plano sin pedir contraseña."
    }
    var helperNotInstalledDesc: String {
        en ? "Install the isolated helper to /usr/local/libexec/breezemac-helper to allow automatic background control."
           : "Instala el binario seguro en /usr/local/libexec/breezemac-helper para permitir ajustes automáticos sin contraseña."
    }
    var install: String { en ? "Install" : "Instalar" }
    var uninstall: String { en ? "Uninstall" : "Desinstalar" }

    var generalSection: String { en ? "General & Menu Bar" : "General y Barra de Menú" }
    var pollingInterval: String { en ? "Polling interval" : "Intervalo de actualización" }
    var poll1s: String { en ? "1 second (Fast)" : "1 segundo (Rápido)" }
    var poll2s: String { en ? "2 seconds (Recommended)" : "2 segundos (Recomendado)" }
    var poll5s: String { en ? "5 seconds (Low power)" : "5 segundos (Ahorro)" }
    var useFahrenheit: String { en ? "Use Fahrenheit (°F)" : "Usar grados Fahrenheit (°F)" }
    var showRPMMenuBar: String { en ? "Show RPM in menu bar" : "Mostrar RPM en la barra de menú" }
    var showTempMenuBar: String { en ? "Show temperature in menu bar" : "Mostrar temperatura en la barra de menú" }

    var safetySection: String { en ? "Thermal Safety" : "Seguridad Térmica" }
    var emergencyToggle: String { en ? "Automatic overheat protection" : "Protección automática ante sobrecalentamiento" }
    func criticalTemp(_ t: Int) -> String { en ? "Critical temperature: \(t) °C" : "Temperatura crítica: \(t) °C" }

    var diagnosticsSection: String { en ? "Testing / Diagnostics" : "Pruebas / Diagnóstico" }
    var simToggle: String { en ? "Simulation Mode (no real hardware changes)" : "Modo Simulación (sin modificar hardware real)" }

    // MARK: - Donation
    var supportSection: String { en ? "Support BreezeMac (Donation)" : "Apoyar BreezeMac (Donación)" }
    var donateSheetTitle: String { en ? "Support BreezeMac Development" : "Apoya el desarrollo de BreezeMac" }
    var donateSheetBody: String {
        en ? "BreezeMac is 100% free and ad-free. If it keeps your Mac cooler and quieter, you can support the project with a voluntary PayPal donation."
           : "BreezeMac es 100 % gratuito y sin anuncios. Si te resulta útil, puedes apoyar el proyecto con una donación voluntaria por PayPal."
    }
    var donateButton: String { en ? "Donate with PayPal" : "Donar con PayPal" }
    var openPayPal: String { en ? "Open PayPal" : "Abrir PayPal" }
    func accountLabel(_ email: String) -> String { en ? "Account: \(email)" : "Cuenta: \(email)" }

    // MARK: - Hardware Name Localization
    func categoryName(_ category: SensorCategory) -> String {
        if !en { return category.rawValue }
        switch category {
        case .cpu: return "CPU"
        case .gpu: return "GPU"
        case .battery: return "Battery"
        case .storage: return "Storage"
        case .system: return "System"
        }
    }

    func fanName(_ fan: FanInfo) -> String {
        guard en else { return fan.name }
        let raw = fan.name
        if raw == "Ventilador Izquierdo" { return "Left Fan" }
        if raw == "Ventilador Derecho" { return "Right Fan" }
        if raw == "Ventilador Principal (Exhaust)" { return "Main Exhaust Fan" }
        if raw == "Ventilador Principal" { return "Main Fan" }
        if raw == "Ventilador CPU" { return "CPU Fan" }
        if raw == "Ventilador GPU" { return "GPU Fan" }
        if raw.hasPrefix("Ventilador ") {
            return raw.replacingOccurrences(of: "Ventilador ", with: "Fan ")
        }
        return raw
    }

    func sensorName(_ sensor: TempSensor) -> String {
        guard en else { return sensor.name }
        switch sensor.key {
        case "TC0P": return "CPU Proximity"
        case "TC0D": return "CPU Die"
        case "TC0E": return "CPU PECI"
        case "TC0F": return "CPU Package"
        case "TC0C": return "CPU Core 1"
        case "TC1C": return "CPU Core 2"
        case "TC2C": return "CPU Core 3"
        case "TC3C": return "CPU Core 4"
        case "TCXC": return "CPU PECI Die"
        case "TCSA": return "CPU System Agent"
        case "Tp09": return "CPU Efficiency 1"
        case "Tp0T": return "CPU Efficiency 2"
        case "Tp01": return "CPU Performance 1"
        case "Tp05": return "CPU Performance 2"
        case "Tp0D": return "CPU Performance 3"
        case "Tp0H": return "CPU Performance 4"
        case "Tp0L": return "CPU Performance 5"
        case "Tp0P": return "CPU Performance 6"
        case "Tc0a": return "CPU Cluster A"
        case "Tc0b": return "CPU Cluster B"
        case "TG0P": return "GPU Proximity"
        case "TG0D": return "GPU Die"
        case "TG0E": return "GPU Core"
        case "TGDD": return "Discrete GPU"
        case "Tg05": return "GPU Core 1"
        case "Tg0D": return "GPU Core 2"
        case "Tg0L": return "GPU Core 3"
        case "Tg0T": return "GPU Core 4"
        case "TB0T": return "Main Battery"
        case "TB1T": return "Battery Sensor 1"
        case "TB2T": return "Battery Sensor 2"
        case "TH0P": return "SSD Storage"
        case "TH0a": return "SSD Sensor A"
        case "TH0b": return "SSD Sensor B"
        case "TH0x": return "SSD NAND"
        case "TM0P": return "RAM Memory"
        case "TM0S": return "Memory Slot"
        case "Ts0P": return "Palm Rest"
        case "Ts0S": return "Chassis / Logic Board"
        case "TA0P": return "Ambient Air"
        case "TA1P": return "Air Intake"
        case "TW0P": return "Wi-Fi Module"
        case "Tp0C": return "Power Supply"
        case "TL0P": return "LCD Display"
        case "TN0P": return "Northbridge / Chipset"
        default: return sensor.name
        }
    }
}
