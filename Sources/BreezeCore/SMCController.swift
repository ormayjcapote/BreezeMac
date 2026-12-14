import Foundation
import CSMC

public enum SMCError: LocalizedError {
    case openFailed(Int32)
    case readFailed(String, Int32)
    case writeFailed(String, Int32)
    case keyNotFound(String)
    case unsupportedDataType(String, String)
    case invalidFanIndex(Int)

    public var errorDescription: String? {
        switch self {
        case .openFailed(let code):
            return "No se pudo abrir AppleSMC (código \(code))."
        case .readFailed(let key, let code):
            return "Error al leer la clave SMC '\(key)' (código \(code))."
        case .writeFailed(let key, let code):
            return "Error al escribir la clave SMC '\(key)' (código \(code)). ¿Se requieren permisos de administrador?"
        case .keyNotFound(let key):
            return "Clave SMC '\(key)' no disponible en este Mac."
        case .unsupportedDataType(let key, let type):
            return "Tipo de dato SMC no soportado '\(type)' para '\(key)'."
        case .invalidFanIndex(let idx):
            return "Índice de ventilador inválido: \(idx)."
        }
    }
}

public final class SMCController {
    private var conn: io_connect_t = 0
    private var isOpen = false
    private let lock = NSLock()

    // Known temperature sensor keys across Intel & Apple Silicon Macs
    private static let knownTempSensors: [(key: String, name: String, category: SensorCategory)] = [
        // Intel CPU
        ("TC0P", "CPU Proximidad", .cpu),
        ("TC0D", "CPU Die", .cpu),
        ("TC0E", "CPU PECI", .cpu),
        ("TC0F", "CPU Paquete", .cpu),
        ("TC0C", "CPU Núcleo 1", .cpu),
        ("TC1C", "CPU Núcleo 2", .cpu),
        ("TC2C", "CPU Núcleo 3", .cpu),
        ("TC3C", "CPU Núcleo 4", .cpu),
        ("TCXC", "CPU PECI Die", .cpu),
        ("TCSA", "CPU System Agent", .cpu),
        // Apple Silicon CPU (M1 / M2 / M3 / M4)
        ("Tp09", "CPU Eficiencia 1", .cpu),
        ("Tp0T", "CPU Eficiencia 2", .cpu),
        ("Tp01", "CPU Rendimiento 1", .cpu),
        ("Tp05", "CPU Rendimiento 2", .cpu),
        ("Tp0D", "CPU Rendimiento 3", .cpu),
        ("Tp0H", "CPU Rendimiento 4", .cpu),
        ("Tp0L", "CPU Rendimiento 5", .cpu),
        ("Tp0P", "CPU Rendimiento 6", .cpu),
        ("Tc0a", "CPU Cluster A", .cpu),
        ("Tc0b", "CPU Cluster B", .cpu),
        // GPU (Intel & Apple Silicon)
        ("TG0P", "GPU Proximidad", .gpu),
        ("TG0D", "GPU Die", .gpu),
        ("TG0E", "GPU Núcleo", .gpu),
        ("TGDD", "GPU Dedicada", .gpu),
        ("Tg05", "GPU Núcleo 1", .gpu),
        ("Tg0D", "GPU Núcleo 2", .gpu),
        ("Tg0L", "GPU Núcleo 3", .gpu),
        ("Tg0T", "GPU Núcleo 4", .gpu),
        // Battery
        ("TB0T", "Batería Principal", .battery),
        ("TB1T", "Batería Sensor 1", .battery),
        ("TB2T", "Batería Sensor 2", .battery),
        // Storage
        ("TH0P", "Almacenamiento SSD", .storage),
        ("TH0a", "SSD Sensor A", .storage),
        ("TH0b", "SSD Sensor B", .storage),
        ("TH0x", "SSD NAND", .storage),
        // System / Memory / Enclosure
        ("TM0P", "Memoria RAM", .system),
        ("TM0S", "Ranura Memoria", .system),
        ("Ts0P", "Reposamanos", .system),
        ("Ts0S", "Chasis / Placa", .system),
        ("TA0P", "Aire Ambiente", .system),
        ("TA1P", "Entrada de Aire", .system),
        ("TW0P", "Módulo Wi-Fi", .system),
        ("Tp0C", "Fuente de Alimentación", .system),
        ("TL0P", "Pantalla LCD", .system),
        ("TN0P", "Northbridge / Chipset", .system)
    ]

    public init() {}

    deinit {
        close()
    }

    public func open() throws {
        lock.lock()
        defer { lock.unlock() }
        if isOpen { return }
        var c: io_connect_t = 0
        let res = smc_open(&c)
        guard res == 0 else {
            throw SMCError.openFailed(res)
        }
        conn = c
        isOpen = true
    }

    public func close() {
        lock.lock()
        defer { lock.unlock() }
        if isOpen {
            _ = smc_close(conn)
            conn = 0
            isOpen = false
        }
    }

    // MARK: - Low-level Read / Write

    private func readRaw(key: String) throws -> SMCVal_t {
        guard isOpen else { throw SMCError.openFailed(-1) }
        var val = SMCVal_t()
        let res = key.withCString { cstr in
            smc_read_key(conn, cstr, &val)
        }
        if res != 0 {
            throw SMCError.readFailed(key, res)
        }
        return val
    }

    private func keyInfo(key: String) -> (size: UInt32, type: String)? {
        guard isOpen else { return nil }
        var size: UInt32 = 0
        var typeBuf = [CChar](repeating: 0, count: 5)
        let res = key.withCString { cstr in
            smc_get_key_info(conn, cstr, &size, &typeBuf)
        }
        guard res == 0 else { return nil }
        let typeStr = String(cString: typeBuf)
        return (size, typeStr)
    }

    private func writeRaw(key: String, bytes: [UInt8]) throws {
        guard isOpen else { throw SMCError.openFailed(-1) }
        let res = key.withCString { cstr in
            bytes.withUnsafeBufferPointer { ptr in
                smc_write_key(conn, cstr, ptr.baseAddress, UInt32(bytes.count))
            }
        }
        if res != 0 {
            throw SMCError.writeFailed(key, res)
        }
    }

    private func dataTypeString(from val: SMCVal_t) -> String {
        var copy = val.dataType
        return withUnsafePointer(to: &copy) { ptr in
            ptr.withMemoryRebound(to: CChar.self, capacity: 5) { cptr in
                String(cString: cptr)
            }
        }
    }

    private func bytesArray(from val: SMCVal_t) -> [UInt8] {
        var copy = val.bytes
        let count = Int(min(val.dataSize, 32))
        return withUnsafePointer(to: &copy) { ptr in
            ptr.withMemoryRebound(to: UInt8.self, capacity: 32) { uptr in
                Array(UnsafeBufferPointer(start: uptr, count: count))
            }
        }
    }

    // MARK: - Type Decoders

    private func decodeNumeric(val: SMCVal_t) -> Double? {
        let type = dataTypeString(from: val)
        let bytes = bytesArray(from: val)

        switch type {
        case "fpe2":
            guard bytes.count >= 2 else { return nil }
            let raw = (UInt16(bytes[0]) << 8) | UInt16(bytes[1])
            return Double(raw >> 2) + Double(raw & 0x3) * 0.25

        case "flt ":
            guard bytes.count >= 4 else { return nil }
            let bitPattern = UInt32(bytes[0])
                | (UInt32(bytes[1]) << 8)
                | (UInt32(bytes[2]) << 16)
                | (UInt32(bytes[3]) << 24)
            let f = Float32(bitPattern: bitPattern)
            return f.isFinite ? Double(f) : nil

        case "sp78":
            guard bytes.count >= 2 else { return nil }
            let raw = Int16(bitPattern: (UInt16(bytes[0]) << 8) | UInt16(bytes[1]))
            return Double(raw) / 256.0

        case "ui8 ", "flag":
            guard bytes.count >= 1 else { return nil }
            return Double(bytes[0])

        case "ui16":
            guard bytes.count >= 2 else { return nil }
            return Double((UInt16(bytes[0]) << 8) | UInt16(bytes[1]))

        case "ui32":
            guard bytes.count >= 4 else { return nil }
            let v = (UInt32(bytes[0]) << 24)
                | (UInt32(bytes[1]) << 16)
                | (UInt32(bytes[2]) << 8)
                | UInt32(bytes[3])
            return Double(v)

        case "si8 ":
            guard bytes.count >= 1 else { return nil }
            return Double(Int8(bitPattern: bytes[0]))

        case "si16":
            guard bytes.count >= 2 else { return nil }
            let raw = Int16(bitPattern: (UInt16(bytes[0]) << 8) | UInt16(bytes[1]))
            return Double(raw)

        default:
            return nil
        }
    }

    private func decodeFanName(val: SMCVal_t, fallbackIndex: Int) -> String {
        let type = dataTypeString(from: val)
        let bytes = bytesArray(from: val)
        let slice: ArraySlice<UInt8>
        if type == "flds" && bytes.count > 4 {
            slice = bytes[4...]
        } else {
            slice = bytes[...]
        }
        let asciiBytes = slice.prefix { $0 != 0 }
        let rawName = String(bytes: asciiBytes, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if rawName.isEmpty {
            return "Ventilador \(fallbackIndex + 1)"
        }
        return localizeFanName(rawName, index: fallbackIndex)
    }

    private func localizeFanName(_ raw: String, index: Int) -> String {
        let lower = raw.lowercased()
        if lower.contains("left") { return "Ventilador Izquierdo" }
        if lower.contains("right") { return "Ventilador Derecho" }
        if lower.contains("exhaust") { return "Ventilador Principal (Exhaust)" }
        if lower.contains("main") { return "Ventilador Principal" }
        if lower.contains("cpu") { return "Ventilador CPU" }
        if lower.contains("gpu") { return "Ventilador GPU" }
        return raw
    }

    // MARK: - Public Readers

    public func readFanCount() throws -> Int {
        lock.lock()
        defer { lock.unlock() }
        let val = try readRaw(key: "FNum")
        guard let count = decodeNumeric(val: val) else { return 0 }
        return max(0, min(Int(count), 10))
    }

    public func readAllFans() throws -> [FanInfo] {
        lock.lock()
        defer { lock.unlock() }

        let countVal = try readRaw(key: "FNum")
        let fanCount = Int(decodeNumeric(val: countVal) ?? 0)
        guard fanCount > 0 else { return [] }

        // Read legacy force bitmask FS!  if available
        var forceBitmask: UInt16 = 0
        if let fsVal = try? readRaw(key: "FS! "), let num = decodeNumeric(val: fsVal) {
            forceBitmask = UInt16(num)
        }

        var fans: [FanInfo] = []
        for i in 0..<min(fanCount, 10) {
            let acKey = "F\(i)Ac"
            let mnKey = "F\(i)Mn"
            let mxKey = "F\(i)Mx"
            let tgKey = "F\(i)Tg"
            let mdKey = "F\(i)Md"
            let idKey = "F\(i)ID"

            let currentRPM = (try? readRaw(key: acKey)).flatMap { decodeNumeric(val: $0) } ?? 0
            let minRPM = (try? readRaw(key: mnKey)).flatMap { decodeNumeric(val: $0) } ?? 1200
            let maxRPM = (try? readRaw(key: mxKey)).flatMap { decodeNumeric(val: $0) } ?? 6000
            let targetRPM = (try? readRaw(key: tgKey)).flatMap { decodeNumeric(val: $0) } ?? currentRPM

            var isManual = (forceBitmask & (1 << i)) != 0
            if let mdVal = try? readRaw(key: mdKey), let mdNum = decodeNumeric(val: mdVal) {
                isManual = isManual || (Int(mdNum) == 1)
            }

            let name: String
            if let idVal = try? readRaw(key: idKey) {
                name = decodeFanName(val: idVal, fallbackIndex: i)
            } else {
                name = "Ventilador \(i + 1)"
            }

            fans.append(FanInfo(
                index: i,
                name: name,
                currentRPM: max(0, currentRPM),
                minRPM: max(0, minRPM),
                maxRPM: max(minRPM + 100, maxRPM),
                targetRPM: max(0, targetRPM),
                isManualHardwareMode: isManual
            ))
        }
        return fans
    }

    public func readTemperatureSensors() -> [TempSensor] {
        lock.lock()
        defer { lock.unlock() }
        guard isOpen else { return [] }

        var sensors: [TempSensor] = []
        for entry in Self.knownTempSensors {
            guard let val = try? readRaw(key: entry.key),
                  let temp = decodeNumeric(val: val) else {
                continue
            }
            // Filter out bogus/unconnected sensors
            if temp >= 5.0 && temp <= 125.0 {
                sensors.append(TempSensor(
                    key: entry.key,
                    name: entry.name,
                    celsius: temp,
                    category: entry.category
                ))
            }
        }
        return sensors
    }

    public func readSnapshot() -> SystemSnapshot {
        do {
            try open()
            let fans = try readAllFans()
            let sensors = readTemperatureSensors()
            return SystemSnapshot(fans: fans, sensors: sensors, smcAvailable: true, errorMessage: nil)
        } catch {
            return SystemSnapshot(fans: [], sensors: [], smcAvailable: false, errorMessage: error.localizedDescription)
        }
    }

    // MARK: - Privileged Fan Control Writers (requires root)

    public func setFanManualRPM(fanIndex: Int, requestedRPM: Double) throws {
        lock.lock()
        defer { lock.unlock() }

        let countVal = try readRaw(key: "FNum")
        let fanCount = Int(decodeNumeric(val: countVal) ?? 0)
        guard fanIndex >= 0 && fanIndex < fanCount else {
            throw SMCError.invalidFanIndex(fanIndex)
        }

        let minRPM = (try? readRaw(key: "F\(fanIndex)Mn")).flatMap { decodeNumeric(val: $0) } ?? 1200
        let maxRPM = (try? readRaw(key: "F\(fanIndex)Mx")).flatMap { decodeNumeric(val: $0) } ?? 6000
        let safeRPM = min(max(requestedRPM, minRPM), maxRPM)

        // Apple Silicon thermalmonitord unlock key if present
        if let ftstInfo = keyInfo(key: "Ftst"), ftstInfo.size == 1 {
            _ = try? writeRaw(key: "Ftst", bytes: [1])
        }

        // Enable manual mode via F{i}Md (modern Intel T2 / Apple Silicon) and/or FS!  (classic Intel)
        var modeSet = false
        let mdKey = "F\(fanIndex)Md"
        if let mdInfo = keyInfo(key: mdKey), mdInfo.size == 1 {
            if (try? writeRaw(key: mdKey, bytes: [1])) != nil {
                modeSet = true
            }
        }

        if let fsInfo = keyInfo(key: "FS! "), fsInfo.size == 2 {
            let currentMask: UInt16
            if let fsVal = try? readRaw(key: "FS! "), let num = decodeNumeric(val: fsVal) {
                currentMask = UInt16(num)
            } else {
                currentMask = 0
            }
            let newMask = currentMask | UInt16(1 << fanIndex)
            let maskBytes: [UInt8] = [UInt8((newMask >> 8) & 0xFF), UInt8(newMask & 0xFF)]
            if (try? writeRaw(key: "FS! ", bytes: maskBytes)) != nil {
                modeSet = true
            }
        }

        // Write target RPM to F{i}Tg respecting native dataType (fpe2 or flt )
        let tgKey = "F\(fanIndex)Tg"
        guard let tgInfo = keyInfo(key: tgKey) else {
            throw SMCError.keyNotFound(tgKey)
        }

        let rpmBytes: [UInt8]
        switch tgInfo.type {
        case "fpe2":
            let shifted = UInt16(min(max(Int(safeRPM.rounded()), 0), 16383)) << 2
            rpmBytes = [UInt8((shifted >> 8) & 0xFF), UInt8(shifted & 0xFF)]
        case "flt ":
            let f = Float32(safeRPM)
            let bits = f.bitPattern
            rpmBytes = [
                UInt8(bits & 0xFF),
                UInt8((bits >> 8) & 0xFF),
                UInt8((bits >> 16) & 0xFF),
                UInt8((bits >> 24) & 0xFF)
            ]
        default:
            throw SMCError.unsupportedDataType(tgKey, tgInfo.type)
        }

        try writeRaw(key: tgKey, bytes: rpmBytes)

        // If neither F{i}Md nor FS!  succeeded and writing F{i}Tg somehow worked, still fine;
        // otherwise F{i}Tg write would have already thrown.
        _ = modeSet
    }

    public func setFanAutomatic(fanIndex: Int) throws {
        lock.lock()
        defer { lock.unlock() }

        let countVal = try readRaw(key: "FNum")
        let fanCount = Int(decodeNumeric(val: countVal) ?? 0)
        guard fanIndex >= 0 && fanIndex < fanCount else {
            throw SMCError.invalidFanIndex(fanIndex)
        }

        var anySucceeded = false
        let mdKey = "F\(fanIndex)Md"
        if let mdInfo = keyInfo(key: mdKey), mdInfo.size == 1 {
            try writeRaw(key: mdKey, bytes: [0])
            anySucceeded = true
        }

        if let fsInfo = keyInfo(key: "FS! "), fsInfo.size == 2 {
            let currentMask: UInt16
            if let fsVal = try? readRaw(key: "FS! "), let num = decodeNumeric(val: fsVal) {
                currentMask = UInt16(num)
            } else {
                currentMask = 0
            }
            let newMask = currentMask & ~UInt16(1 << fanIndex)
            let maskBytes: [UInt8] = [UInt8((newMask >> 8) & 0xFF), UInt8(newMask & 0xFF)]
            try writeRaw(key: "FS! ", bytes: maskBytes)
            anySucceeded = true
        }

        if !anySucceeded {
            throw SMCError.writeFailed(mdKey, -1)
        }
    }

    public func setAllFansAutomatic() throws {
        lock.lock()
        defer { lock.unlock() }

        let countVal = try readRaw(key: "FNum")
        let fanCount = Int(decodeNumeric(val: countVal) ?? 0)

        for i in 0..<fanCount {
            let mdKey = "F\(i)Md"
            if let mdInfo = keyInfo(key: mdKey), mdInfo.size == 1 {
                _ = try? writeRaw(key: mdKey, bytes: [0])
            }
        }

        if let fsInfo = keyInfo(key: "FS! "), fsInfo.size == 2 {
            try writeRaw(key: "FS! ", bytes: [0, 0])
        }

        if let ftstInfo = keyInfo(key: "Ftst"), ftstInfo.size == 1 {
            _ = try? writeRaw(key: "Ftst", bytes: [0])
        }
    }
}
