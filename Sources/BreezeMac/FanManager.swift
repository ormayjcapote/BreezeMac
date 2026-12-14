import Foundation
import SwiftUI
import AppKit
import Combine
import BreezeCore

struct HistoryPoint: Identifiable {
    let id = UUID()
    let timestamp: Date
    let maxTemp: Double
    let avgRPM: Double
}

@MainActor
final class FanManager: ObservableObject {
    @Published var fans: [FanInfo] = []
    @Published var sensors: [TempSensor] = []
    @Published var settings: AppSettings = AppSettings()
    @Published var smcAvailable: Bool = false
    @Published var isSimulationMode: Bool = false
    @Published var isPrivilegedHelperInstalled: Bool = false
    @Published var isApplyingCommand: Bool = false
    @Published var emergencyActive: Bool = false
    @Published var statusMessage: String? = nil
    @Published var errorMessage: String? = nil
    @Published var history: [HistoryPoint] = []

    private let smc = SMCController()
    private var timer: Timer?
    private var lastAppliedCurveRPM: [Int: Double] = [:]
    private let settingsKey = "com.breezemac.settings.v1"
    private let installedHelperPath = "/usr/local/libexec/breezemac-helper"

    // Simulation state (used only if user enables simulation or Mac has no fans)
    private var simTick: Double = 0
    private var simTargets: [Int: Double] = [:]
    private var simManual: [Int: Bool] = [:]

    init() {
        loadSettings()
        applyAppearance()
        refreshHelperStatus()
        pollHardware()
        startPolling()
    }

    var l10n: L10n {
        L10n(settings.language)
    }

    func applyAppearance() {
        NSApp?.appearance = settings.theme.nsAppearance
    }

    func cycleTheme() {
        settings.theme = settings.theme.next()
        applyAppearance()
        saveSettings()
    }

    func toggleLanguage() {
        settings.language = settings.language.resolvedIsEnglish ? .spanish : .english
        saveSettings()
    }

    deinit {
        timer?.invalidate()
    }

    // MARK: - Computed Summaries

    var primarySensor: TempSensor? {
        sensors.first(where: { $0.category == .cpu }) ?? sensors.first
    }

    var hottestSensor: TempSensor? {
        sensors.max(by: { $0.celsius < $1.celsius })
    }

    var averageRPM: Int {
        guard !fans.isEmpty else { return 0 }
        let sum = fans.reduce(0.0) { $0 + $1.currentRPM }
        return Int((sum / Double(fans.count)).rounded())
    }

    var menuBarLabel: String {
        var parts: [String] = []
        if settings.showRPMInMenuBar, let firstFan = fans.first {
            parts.append("\(Int(firstFan.currentRPM.rounded())) RPM")
        }
        if settings.showTempInMenuBar, let temp = primarySensor {
            if settings.useFahrenheit {
                let f = temp.celsius * 9.0 / 5.0 + 32.0
                parts.append(String(format: "%.0f°F", f))
            } else {
                parts.append(String(format: "%.0f°C", temp.celsius))
            }
        }
        return parts.joined(separator: " · ")
    }

    var bundledHelperPath: String? {
        if let resPath = Bundle.main.resourcePath {
            let candidate = (resPath as NSString).appendingPathComponent("breezemac-helper")
            if FileManager.default.isExecutableFile(atPath: candidate) {
                return candidate
            }
        }
        // Fallback: sibling executable when running via `swift run`
        let execURL = Bundle.main.executableURL?.deletingLastPathComponent()
        if let sibling = execURL?.appendingPathComponent("breezemac-helper").path,
           FileManager.default.isExecutableFile(atPath: sibling) {
            return sibling
        }
        return nil
    }

    // MARK: - Persistence

    func loadSettings() {
        guard let data = UserDefaults.standard.data(forKey: settingsKey),
              let decoded = try? JSONDecoder().decode(AppSettings.self, from: data) else {
            return
        }
        self.settings = decoded
    }

    func saveSettings() {
        if let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: settingsKey)
        }
        applyAppearance()
        restartPolling()
    }

    // MARK: - Polling & Thermal Curve Engine

    func startPolling() {
        timer?.invalidate()
        let interval = max(1.0, min(settings.pollingInterval, 10.0))
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            guard let strongSelf = self else { return }
            Task { @MainActor in
                strongSelf.pollHardware()
            }
        }
    }

    func restartPolling() {
        startPolling()
    }

    func pollHardware() {
        if isSimulationMode {
            pollSimulated()
            return
        }

        let snapshot = smc.readSnapshot()
        self.smcAvailable = snapshot.smcAvailable

        if snapshot.smcAvailable {
            self.fans = snapshot.fans
            self.sensors = snapshot.sensors
            if snapshot.fans.isEmpty {
                self.errorMessage = "Este Mac no reporta ventiladores físicos (p. ej. MacBook Air sin ventilador)."
            } else if self.errorMessage?.contains("no reporta ventiladores") == true {
                self.errorMessage = nil
            }
            recordHistory()
            evaluateThermalSafetyAndCurves()
        } else {
            self.errorMessage = snapshot.errorMessage ?? "No se pudo leer AppleSMC."
        }
    }

    private func pollSimulated() {
        simTick += 0.35
        let baseCPU = 52.0 + sin(simTick) * 9.0 + cos(simTick * 0.4) * 5.0
        let baseGPU = 46.0 + cos(simTick * 0.8) * 7.0
        let baseBat = 33.5 + sin(simTick * 0.2) * 1.5

        let simSensors = [
            TempSensor(key: "TC0P", name: "CPU Proximidad", celsius: baseCPU, category: .cpu),
            TempSensor(key: "TC0D", name: "CPU Die", celsius: baseCPU + 4.2, category: .cpu),
            TempSensor(key: "TG0P", name: "GPU Proximidad", celsius: baseGPU, category: .gpu),
            TempSensor(key: "TB0T", name: "Batería Principal", celsius: baseBat, category: .battery),
            TempSensor(key: "TH0P", name: "Almacenamiento SSD", celsius: 39.0 + sin(simTick * 0.3) * 2.0, category: .storage),
            TempSensor(key: "Ts0P", name: "Reposamanos", celsius: 31.0 + cos(simTick * 0.25) * 1.2, category: .system)
        ]

        let fanDefs: [(Int, String, Double, Double)] = [
            (0, "Ventilador Izquierdo", 1250, 5800),
            (1, "Ventilador Derecho", 1250, 5800)
        ]

        var newFans: [FanInfo] = []
        for (idx, name, minR, maxR) in fanDefs {
            let manual = simManual[idx] ?? false
            let autoRPM = minR + max(0, (baseCPU - 45.0) / 45.0) * (maxR - minR) * 0.65
            let target = manual ? (simTargets[idx] ?? minR) : autoRPM
            let prev = fans.first(where: { $0.index == idx })?.currentRPM ?? target
            let current = prev + (target - prev) * 0.45 + Double.random(in: -18...18)
            newFans.append(FanInfo(
                index: idx,
                name: name,
                currentRPM: min(max(current, minR), maxR),
                minRPM: minR,
                maxRPM: maxR,
                targetRPM: target,
                isManualHardwareMode: manual
            ))
        }

        self.smcAvailable = true
        self.sensors = simSensors
        self.fans = newFans
        recordHistory()
        evaluateThermalSafetyAndCurves()
    }

    private func recordHistory() {
        let maxT = hottestSensor?.celsius ?? 0
        let avgR = fans.isEmpty ? 0 : fans.reduce(0.0) { $0 + $1.currentRPM } / Double(fans.count)
        history.append(HistoryPoint(timestamp: Date(), maxTemp: maxT, avgRPM: avgR))
        if history.count > 40 {
            history.removeFirst(history.count - 40)
        }
    }

    private func evaluateThermalSafetyAndCurves() {
        guard !fans.isEmpty else { return }

        // Emergency overheat override
        if settings.emergencyOverrideEnabled,
           let maxSensor = hottestSensor,
           maxSensor.celsius >= settings.emergencyTempCelsius {
            if !emergencyActive {
                emergencyActive = true
                statusMessage = "⚠️ Protección térmica activada (\(Int(maxSensor.celsius))°C): ventiladores al máximo."
                if isSimulationMode || isPrivilegedHelperInstalled {
                    let pairs = fans.map { ($0.index, $0.maxRPM) }
                    applyBatchRPM(pairs, silent: true)
                }
            }
            return
        } else if emergencyActive,
                  let maxSensor = hottestSensor,
                  maxSensor.celsius < settings.emergencyTempCelsius - 5.0 {
            emergencyActive = false
            statusMessage = "Temperatura normalizada."
        }

        // Sensor-based curve adjustments (automatic background updates require installed helper or simulation mode)
        guard isSimulationMode || isPrivilegedHelperInstalled else { return }

        var batchUpdates: [(Int, Double)] = []
        for fan in fans {
            guard let mode = settings.fanModes[fan.index],
                  case let .sensorBased(sensorKey, minTemp, maxTemp) = mode else {
                continue
            }
            let temp = sensors.first(where: { $0.key == sensorKey })?.celsius
                ?? primarySensor?.celsius
                ?? 50.0
            let target = computeCurveRPM(temp: temp, minTemp: minTemp, maxTemp: maxTemp, minRPM: fan.minRPM, maxRPM: fan.maxRPM)
            let lastRPM = lastAppliedCurveRPM[fan.index] ?? -1000
            // Hysteresis: only write to SMC when target changes by >= 120 RPM
            if abs(target - lastRPM) >= 120 {
                batchUpdates.append((fan.index, target))
                lastAppliedCurveRPM[fan.index] = target
            }
        }

        if !batchUpdates.isEmpty {
            applyBatchRPM(batchUpdates, silent: true)
        }
    }

    func computeCurveRPM(temp: Double, minTemp: Double, maxTemp: Double, minRPM: Double, maxRPM: Double) -> Double {
        let span = max(maxTemp - minTemp, 1.0)
        let ratio = min(max((temp - minTemp) / span, 0.0), 1.0)
        // Smooth slightly quadratic response for quieter low-end operation
        let curved = pow(ratio, 1.15)
        return (minRPM + curved * (maxRPM - minRPM)).rounded()
    }

    // MARK: - User Actions: Modes & Presets

    func mode(for fanIndex: Int) -> FanControlMode {
        settings.fanModes[fanIndex] ?? .automatic
    }

    func setMode(_ mode: FanControlMode, for fanIndex: Int) {
        settings.fanModes[fanIndex] = mode
        settings.activePreset = .custom
        lastAppliedCurveRPM.removeValue(forKey: fanIndex)
        saveSettings()

        switch mode {
        case .automatic:
            setFanAuto(fanIndex: fanIndex)
        case .constant(let rpm):
            setFanRPM(fanIndex: fanIndex, rpm: rpm)
        case .sensorBased(let sensorKey, let minT, let maxT):
            guard let fan = fans.first(where: { $0.index == fanIndex }) else { return }
            let temp = sensors.first(where: { $0.key == sensorKey })?.celsius ?? primarySensor?.celsius ?? 50.0
            let target = computeCurveRPM(temp: temp, minTemp: minT, maxTemp: maxT, minRPM: fan.minRPM, maxRPM: fan.maxRPM)
            lastAppliedCurveRPM[fanIndex] = target
            setFanRPM(fanIndex: fanIndex, rpm: target)
        }
    }

    func applyPreset(_ preset: FanPreset) {
        settings.activePreset = preset
        lastAppliedCurveRPM.removeAll()

        let defaultSensorKey = primarySensor?.key ?? "TC0P"

        switch preset {
        case .automatic:
            for fan in fans {
                settings.fanModes[fan.index] = .automatic
            }
            saveSettings()
            setAllFansAuto()

        case .silent:
            var batch: [(Int, Double)] = []
            for fan in fans {
                let rpm = (fan.minRPM + (fan.maxRPM - fan.minRPM) * 0.08).rounded()
                settings.fanModes[fan.index] = .constant(rpm: rpm)
                batch.append((fan.index, rpm))
            }
            saveSettings()
            applyBatchRPM(batch, silent: false)

        case .balanced:
            var batch: [(Int, Double)] = []
            for fan in fans {
                settings.fanModes[fan.index] = .sensorBased(sensorKey: defaultSensorKey, minTemp: 55, maxTemp: 85)
                let temp = primarySensor?.celsius ?? 55.0
                let rpm = computeCurveRPM(temp: temp, minTemp: 55, maxTemp: 85, minRPM: fan.minRPM, maxRPM: fan.maxRPM)
                lastAppliedCurveRPM[fan.index] = rpm
                batch.append((fan.index, rpm))
            }
            saveSettings()
            applyBatchRPM(batch, silent: false)

        case .performance:
            var batch: [(Int, Double)] = []
            for fan in fans {
                settings.fanModes[fan.index] = .sensorBased(sensorKey: defaultSensorKey, minTemp: 45, maxTemp: 72)
                let temp = primarySensor?.celsius ?? 55.0
                let rpm = computeCurveRPM(temp: temp, minTemp: 45, maxTemp: 72, minRPM: fan.minRPM, maxRPM: fan.maxRPM)
                lastAppliedCurveRPM[fan.index] = rpm
                batch.append((fan.index, rpm))
            }
            saveSettings()
            applyBatchRPM(batch, silent: false)

        case .fullBlast:
            var batch: [(Int, Double)] = []
            for fan in fans {
                settings.fanModes[fan.index] = .constant(rpm: fan.maxRPM)
                batch.append((fan.index, fan.maxRPM))
            }
            saveSettings()
            applyBatchRPM(batch, silent: false)

        case .custom:
            saveSettings()
        }
    }

    // MARK: - Helper Execution

    func refreshHelperStatus() {
        let fm = FileManager.default
        guard fm.isExecutableFile(atPath: installedHelperPath),
              let attrs = try? fm.attributesOfItem(atPath: installedHelperPath),
              let owner = attrs[.ownerAccountID] as? NSNumber,
              let perms = attrs[.posixPermissions] as? NSNumber else {
            isPrivilegedHelperInstalled = false
            return
        }
        // Must be owned by root (0) and have setuid bit (0o4000)
        isPrivilegedHelperInstalled = (owner.intValue == 0) && ((perms.intValue & 0o4000) != 0)
    }

    func installPrivilegedHelper() {
        guard let source = bundledHelperPath else {
            errorMessage = "No se encontró el binario auxiliar 'breezemac-helper' dentro de la aplicación."
            return
        }
        isApplyingCommand = true
        errorMessage = nil
        let dest = installedHelperPath
        let shellCmd = "mkdir -p /usr/local/libexec && cp \(shellEscape(source)) \(shellEscape(dest)) && chown root:wheel \(shellEscape(dest)) && chmod 4755 \(shellEscape(dest))"

        runWithAdminPrompt(shellCommand: shellCmd) { [weak self] result in
            Task { @MainActor in
                guard let self else { return }
                self.isApplyingCommand = false
                self.refreshHelperStatus()
                switch result {
                case .success:
                    self.statusMessage = "Control sin contraseña activado correctamente."
                case .failure(let err):
                    self.errorMessage = err.localizedDescription
                }
            }
        }
    }

    func uninstallPrivilegedHelper() {
        isApplyingCommand = true
        errorMessage = nil
        let dest = installedHelperPath
        let shellCmd = "rm -f \(shellEscape(dest))"

        runWithAdminPrompt(shellCommand: shellCmd) { [weak self] result in
            Task { @MainActor in
                guard let self else { return }
                self.isApplyingCommand = false
                self.refreshHelperStatus()
                switch result {
                case .success:
                    self.statusMessage = "Ayudante privilegiado desinstalado."
                case .failure(let err):
                    self.errorMessage = err.localizedDescription
                }
            }
        }
    }

    func restoreAutoOnQuitIfPossible() {
        guard !isSimulationMode, isPrivilegedHelperInstalled else { return }
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: installedHelperPath)
        proc.arguments = ["auto-all"]
        try? proc.run()
        proc.waitUntilExit()
    }

    private func setFanRPM(fanIndex: Int, rpm: Double) {
        if isSimulationMode {
            simManual[fanIndex] = true
            simTargets[fanIndex] = rpm
            statusMessage = "Ventilador #\(fanIndex + 1) ajustado a \(Int(rpm.rounded())) RPM (simulación)."
            pollSimulated()
            return
        }
        runHelper(arguments: ["set", "\(fanIndex)", "\(Int(rpm.rounded()))"], silent: false)
    }

    private func applyBatchRPM(_ pairs: [(Int, Double)], silent: Bool) {
        guard !pairs.isEmpty else { return }
        if isSimulationMode {
            for (idx, rpm) in pairs {
                simManual[idx] = true
                simTargets[idx] = rpm
            }
            if !silent {
                statusMessage = "Velocidad aplicada en modo simulación."
            }
            pollSimulated()
            return
        }
        let args = ["set-batch"] + pairs.map { "\($0.0):\(Int($0.1.rounded()))" }
        runHelper(arguments: args, silent: silent)
    }

    private func setFanAuto(fanIndex: Int) {
        if isSimulationMode {
            simManual[fanIndex] = false
            statusMessage = "Ventilador #\(fanIndex + 1) restaurado a Automático (simulación)."
            pollSimulated()
            return
        }
        runHelper(arguments: ["auto", "\(fanIndex)"], silent: false)
    }

    func setAllFansAuto() {
        if isSimulationMode {
            simManual.removeAll()
            statusMessage = "Todos los ventiladores restaurados a Automático (simulación)."
            pollSimulated()
            return
        }
        runHelper(arguments: ["auto-all"], silent: false)
    }

    private func runHelper(arguments: [String], silent: Bool) {
        if isPrivilegedHelperInstalled {
            runDirectHelper(path: installedHelperPath, arguments: arguments, silent: silent)
            return
        }

        // Without installed helper, avoid popping up password dialog for background curve ticks
        if silent { return }

        guard let helper = bundledHelperPath else {
            errorMessage = "No se encontró 'breezemac-helper'. Recompila la aplicación con build_app.sh."
            return
        }

        let cmd = ([shellEscape(helper)] + arguments.map { shellEscape($0) }).joined(separator: " ")
        isApplyingCommand = true
        errorMessage = nil

        runWithAdminPrompt(shellCommand: cmd) { [weak self] result in
            Task { @MainActor in
                guard let self else { return }
                self.isApplyingCommand = false
                switch result {
                case .success:
                    self.statusMessage = "Cambios aplicados en el controlador SMC."
                    self.pollHardware()
                case .failure(let err):
                    self.errorMessage = err.localizedDescription
                }
            }
        }
    }

    private func runDirectHelper(path: String, arguments: [String], silent: Bool) {
        if !silent {
            isApplyingCommand = true
            errorMessage = nil
        }
        DispatchQueue.global(qos: .userInitiated).async {
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: path)
            proc.arguments = arguments
            let errPipe = Pipe()
            proc.standardError = errPipe
            proc.standardOutput = Pipe()

            do {
                try proc.run()
                proc.waitUntilExit()
                let exitCode = proc.terminationStatus
                let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
                let errText = String(data: errData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

                Task { @MainActor in
                    if !silent { self.isApplyingCommand = false }
                    if exitCode == 0 {
                        if !silent {
                            self.statusMessage = "Ajuste aplicado al SMC."
                        }
                        self.pollHardware()
                    } else {
                        self.errorMessage = errText.isEmpty ? "El ayudante SMC devolvió código \(exitCode)." : errText
                    }
                }
            } catch {
                Task { @MainActor in
                    if !silent { self.isApplyingCommand = false }
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    private func runWithAdminPrompt(shellCommand: String, completion: @escaping (Result<String, Error>) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let escapedForAppleScript = shellCommand
                .replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "\"", with: "\\\"")

            let script = "do shell script \"\(escapedForAppleScript)\" with administrator privileges"
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            proc.arguments = ["-e", script]

            let outPipe = Pipe()
            let errPipe = Pipe()
            proc.standardOutput = outPipe
            proc.standardError = errPipe

            do {
                try proc.run()
                proc.waitUntilExit()
                let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
                let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
                let outStr = String(data: outData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let errStr = String(data: errData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

                if proc.terminationStatus == 0 {
                    completion(.success(outStr))
                } else if errStr.contains("User canceled") || errStr.contains("-128") {
                    completion(.failure(NSError(domain: "BreezeMac", code: -128, userInfo: [
                        NSLocalizedDescriptionKey: "Autorización cancelada por el usuario."
                    ])))
                } else {
                    completion(.failure(NSError(domain: "BreezeMac", code: Int(proc.terminationStatus), userInfo: [
                        NSLocalizedDescriptionKey: errStr.isEmpty ? "No se pudo ejecutar el comando con privilegios." : errStr
                    ])))
                }
            } catch {
                completion(.failure(error))
            }
        }
    }

    private func shellEscape(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}
