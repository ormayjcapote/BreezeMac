import Foundation
import BreezeCore

func printUsage() {
    let usage = """
    breezemac-helper 1.0.0 — Utilidad SMC para BreezeMac

    Uso:
      breezemac-helper status
      breezemac-helper set <fanIndex> <rpm>
      breezemac-helper set-batch <index:rpm> [<index:rpm> ...]
      breezemac-helper auto <fanIndex>
      breezemac-helper auto-all
      breezemac-helper version
    """
    fputs(usage + "\n", stderr)
}

func run() -> Int32 {
    let args = Array(CommandLine.arguments.dropFirst())
    guard let command = args.first else {
        printUsage()
        return 1
    }

    if command == "version" || command == "--version" {
        print("1.0.0")
        return 0
    }

    // If invoked via setuid-root installation, align real UID with effective UID
    // for AppleSMC write operations (status stays read-only).
    if command != "status" && geteuid() == 0 && getuid() != 0 {
        _ = setuid(0)
    }

    let smc = SMCController()

    if command == "status" {
        let snapshot = smc.readSnapshot()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(snapshot), let json = String(data: data, encoding: .utf8) {
            print(json)
            return snapshot.smcAvailable ? 0 : 2
        }
        fputs("Error al codificar JSON.\n", stderr)
        return 1
    }

    do {
        try smc.open()
        defer { smc.close() }

        switch command {
        case "set":
            guard args.count == 3,
                  let fanIndex = Int(args[1]),
                  let rpm = Double(args[2]),
                  rpm.isFinite, rpm >= 0 else {
                fputs("Argumentos inválidos. Uso: breezemac-helper set <fanIndex> <rpm>\n", stderr)
                return 1
            }
            try smc.setFanManualRPM(fanIndex: fanIndex, requestedRPM: rpm)
            print("OK set fan \(fanIndex) -> \(Int(rpm.rounded())) RPM")
            return 0

        case "set-batch":
            guard args.count >= 2 else {
                fputs("Argumentos inválidos. Uso: breezemac-helper set-batch <index:rpm> [...]\n", stderr)
                return 1
            }
            for pair in args.dropFirst() {
                let parts = pair.split(separator: ":")
                guard parts.count == 2,
                      let fanIndex = Int(parts[0]),
                      let rpm = Double(parts[1]),
                      rpm.isFinite, rpm >= 0 else {
                    fputs("Par inválido: \(pair). Esperado <index:rpm>\n", stderr)
                    return 1
                }
                try smc.setFanManualRPM(fanIndex: fanIndex, requestedRPM: rpm)
            }
            print("OK set-batch applied")
            return 0

        case "auto":
            guard args.count == 2, let fanIndex = Int(args[1]) else {
                fputs("Argumentos inválidos. Uso: breezemac-helper auto <fanIndex>\n", stderr)
                return 1
            }
            try smc.setFanAutomatic(fanIndex: fanIndex)
            print("OK auto fan \(fanIndex)")
            return 0

        case "auto-all":
            try smc.setAllFansAutomatic()
            print("OK auto-all")
            return 0

        default:
            printUsage()
            return 1
        }
    } catch {
        fputs("Error: \(error.localizedDescription)\n", stderr)
        return 1
    }
}

exit(run())
