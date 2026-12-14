import SwiftUI
import BreezeCore

struct DashboardView: View {
    @ObservedObject var manager: FanManager
    @State private var selectedFanForSheet: FanInfo? = nil
    @State private var showSettingsSheet: Bool = false
    @State private var showDonationSheet: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    bannersSection
                    presetsSection
                    fansSection
                    thermalSection
                }
                .padding(20)
            }

            Divider()
            footerBar
        }
        .frame(minWidth: 740, minHeight: 560)
        .sheet(item: $selectedFanForSheet) { fan in
            FanControlSheet(manager: manager, fan: fan)
        }
        .sheet(isPresented: $showDonationSheet) {
            DonationSheetView()
        }
        .sheet(isPresented: $showSettingsSheet) {
            VStack(spacing: 0) {
                HStack {
                    Text("Ajustes de BreezeMac")
                        .font(.headline)
                    Spacer()
                    Button("Listo") {
                        showSettingsSheet = false
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                Divider()
                SettingsView(manager: manager)
            }
        }
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(LinearGradient(
                        colors: [Color.blue, Color.cyan],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .frame(width: 38, height: 38)
                Image(systemName: "fanblades.fill")
                    .font(.title3)
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text("BreezeMac")
                        .font(.title3.weight(.bold))
                    Text("GRATUITO · OPEN SOURCE")
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.accentColor.opacity(0.14))
                        .foregroundColor(.accentColor)
                        .cornerRadius(4)
                    if manager.isSimulationMode {
                        Text("MODO SIMULACIÓN")
                            .font(.system(size: 10, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.purple.opacity(0.18))
                            .foregroundColor(.purple)
                            .cornerRadius(4)
                    }
                }
                Text("Control térmico y de ventiladores SMC para macOS")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            if manager.isApplyingCommand {
                ProgressView()
                    .scaleEffect(0.7)
                    .padding(.trailing, 4)
            }

            Button {
                showDonationSheet = true
            } label: {
                Label("Donar", systemImage: "heart.fill")
            }
            .buttonStyle(.bordered)
            .tint(.pink)
            .help("Apoyar BreezeMac con una donación por PayPal")

            Button {
                manager.applyPreset(.automatic)
            } label: {
                Label("Automático", systemImage: "arrow.counterclockwise")
            }
            .buttonStyle(.bordered)
            .help("Devolver todos los ventiladores al control automático de macOS")

            Button {
                showSettingsSheet = true
            } label: {
                Image(systemName: "gearshape.fill")
            }
            .buttonStyle(.bordered)
            .help("Ajustes y permisos SMC")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(.regularMaterial)
    }

    // MARK: - Banners

    @ViewBuilder
    private var bannersSection: some View {
        if manager.emergencyActive {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.white)
                Text("Protección térmica activa: temperatura alta detectada. Ventiladores al máximo.")
                    .font(.callout.weight(.semibold))
                    .foregroundColor(.white)
                Spacer()
            }
            .padding(12)
            .background(Color.red.opacity(0.9))
            .cornerRadius(10)
        }

        if let err = manager.errorMessage {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundColor(.orange)
                Text(err)
                    .font(.callout)
                Spacer()
                Button("Cerrar") {
                    manager.errorMessage = nil
                }
                .buttonStyle(.borderless)
                .font(.caption)
            }
            .padding(12)
            .background(Color.orange.opacity(0.12))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.orange.opacity(0.35), lineWidth: 1))
            .cornerRadius(10)
        }

        if !manager.isPrivilegedHelperInstalled && !manager.isSimulationMode && !manager.fans.isEmpty {
            HStack(spacing: 12) {
                Image(systemName: "lock.shield")
                    .font(.title3)
                    .foregroundColor(.accentColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Activa el control fluido sin pedir contraseña")
                        .font(.subheadline.weight(.semibold))
                    Text("macOS exige permisos de administrador para escribir al SMC. Instala el ayudante una sola vez para usar curvas térmicas automáticas.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Button("Instalar ayudante") {
                    manager.installPrivilegedHelper()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .disabled(manager.isApplyingCommand)
            }
            .padding(12)
            .background(Color.accentColor.opacity(0.08))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.accentColor.opacity(0.25), lineWidth: 1))
            .cornerRadius(10)
        }
    }

    // MARK: - Presets

    private var presetsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Perfiles rápidos")
                .font(.headline)

            HStack(spacing: 10) {
                ForEach([FanPreset.automatic, .silent, .balanced, .performance, .fullBlast], id: \.self) { preset in
                    PresetCard(
                        preset: preset,
                        isSelected: manager.settings.activePreset == preset
                    ) {
                        manager.applyPreset(preset)
                    }
                }
            }
        }
    }

    // MARK: - Fans

    private var fansSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Ventiladores (\(manager.fans.count))")
                    .font(.headline)
                Spacer()
                if !manager.fans.isEmpty {
                    Text("Promedio: \(manager.averageRPM) RPM")
                        .font(.caption.weight(.medium))
                        .foregroundColor(.secondary)
                        .monospacedDigit()
                }
            }

            if manager.fans.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "fanblades.slash")
                        .font(.system(size: 36))
                        .foregroundColor(.secondary)
                    Text("No se detectaron ventiladores físicos")
                        .font(.headline)
                    Text("Algunos Mac (como MacBook Air con Apple Silicon) no tienen ventilador, o el entorno actual bloquea el acceso a AppleSMC.")
                        .font(.callout)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 440)
                    Button("Activar Modo Simulación para probar la interfaz") {
                        manager.isSimulationMode = true
                        manager.errorMessage = nil
                        manager.pollHardware()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity)
                .padding(28)
                .background(Color.secondary.opacity(0.07))
                .cornerRadius(12)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 320), spacing: 14)], spacing: 14) {
                    ForEach(manager.fans) { fan in
                        FanCardView(
                            fan: fan,
                            mode: manager.mode(for: fan.index),
                            onConfigure: {
                                selectedFanForSheet = fan
                            },
                            onAuto: {
                                manager.setMode(.automatic, for: fan.index)
                            }
                        )
                    }
                }
            }
        }
    }

    // MARK: - Thermal Sensors & Live Chart

    private var thermalSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Sensores de Temperatura (\(manager.sensors.count))")
                    .font(.headline)
                Spacer()
                if let hot = manager.hottestSensor {
                    Text("Máxima: \(hot.name) · \(hot.formatted(fahrenheit: manager.settings.useFahrenheit))")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(tempColor(hot.celsius))
                }
            }

            // Live sparkline card
            if manager.history.count >= 2 {
                LiveHistoryChart(
                    points: manager.history,
                    useFahrenheit: manager.settings.useFahrenheit
                )
                .frame(height: 110)
                .padding(12)
                .background(Color.secondary.opacity(0.07))
                .cornerRadius(12)
            }

            if manager.sensors.isEmpty {
                Text("No se detectaron sensores térmicos SMC.")
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.secondary.opacity(0.07))
                    .cornerRadius(10)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 205), spacing: 10)], spacing: 10) {
                    ForEach(manager.sensors) { sensor in
                        SensorTileView(
                            sensor: sensor,
                            useFahrenheit: manager.settings.useFahrenheit
                        )
                    }
                }
            }
        }
    }

    // MARK: - Footer

    private var footerBar: some View {
        HStack {
            Circle()
                .fill(manager.smcAvailable ? Color.green : Color.orange)
                .frame(width: 8, height: 8)
            Text(manager.isSimulationMode
                 ? "Simulación activa"
                 : (manager.smcAvailable ? "Conectado a AppleSMC" : "Sin conexión a AppleSMC"))
                .font(.caption)
                .foregroundColor(.secondary)

            if let msg = manager.statusMessage {
                Text("•  \(msg)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Button {
                showDonationSheet = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "heart.fill")
                        .foregroundColor(.pink)
                    Text("Donar por PayPal")
                }
                .font(.caption2.weight(.medium))
            }
            .buttonStyle(.plain)
            .padding(.trailing, 8)

            Text("BreezeMac v1.0 · MIT")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
        .background(.regularMaterial)
    }

    private func tempColor(_ celsius: Double) -> Color {
        switch celsius {
        case ..<55: return .green
        case 55..<72: return .yellow
        case 72..<85: return .orange
        default: return .red
        }
    }
}

// MARK: - Subcomponents

struct PresetCard: View {
    let preset: FanPreset
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: preset.iconName)
                        .font(.subheadline)
                        .foregroundColor(isSelected ? .white : .accentColor)
                    Spacer()
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.9))
                    }
                }
                Text(preset.rawValue)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(isSelected ? .white : .primary)
                    .lineLimit(1)
                Text(preset.subtitle)
                    .font(.caption2)
                    .foregroundColor(isSelected ? .white.opacity(0.85) : .secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(11)
            .frame(maxWidth: .infinity, minHeight: 82, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(isSelected ? Color.accentColor : Color.secondary.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(isSelected ? Color.accentColor : Color.secondary.opacity(0.18), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct FanCardView: View {
    let fan: FanInfo
    let mode: FanControlMode
    let onConfigure: () -> Void
    let onAuto: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                SpinningFanIcon(rpm: fan.currentRPM, maxRPM: fan.maxRPM)
                    .frame(width: 44, height: 44)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(fan.name)
                            .font(.headline)
                        Text(mode.shortBadge)
                            .font(.system(size: 10, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(badgeColor.opacity(0.18))
                            .foregroundColor(badgeColor)
                            .cornerRadius(4)
                    }
                    Text(mode.displayName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(Int(fan.currentRPM.rounded()))")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text("RPM")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(.secondary)
                }
            }

            // Progress bar
            VStack(spacing: 5) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.secondary.opacity(0.16))
                            .frame(height: 8)
                        Capsule()
                            .fill(LinearGradient(
                                colors: [.cyan, .blue, .orange],
                                startPoint: .leading,
                                endPoint: .trailing
                            ))
                            .frame(width: max(8, geo.size.width * CGFloat(fan.speedPercentage / 100.0)), height: 8)
                            .animation(.easeInOut(duration: 0.35), value: fan.speedPercentage)
                    }
                }
                .frame(height: 8)

                HStack {
                    Text("Mín: \(Int(fan.minRPM))")
                    Spacer()
                    Text("Objetivo: \(Int(fan.targetRPM.rounded()))")
                    Spacer()
                    Text("Máx: \(Int(fan.maxRPM))")
                }
                .font(.caption2)
                .foregroundColor(.secondary)
                .monospacedDigit()
            }

            HStack(spacing: 8) {
                Button("Personalizar...") {
                    onConfigure()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                if mode != .automatic || fan.isManualHardwareMode {
                    Button("Automático") {
                        onAuto()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                Spacer()

                Text("\(Int(fan.speedPercentage.rounded()))%")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.secondary)
                    .monospacedDigit()
            }
        }
        .padding(16)
        .background(Color.secondary.opacity(0.07))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.secondary.opacity(0.16), lineWidth: 1)
        )
        .cornerRadius(14)
    }

    private var badgeColor: Color {
        switch mode {
        case .automatic: return .green
        case .constant: return .blue
        case .sensorBased: return .orange
        }
    }
}

struct SpinningFanIcon: View {
    let rpm: Double
    let maxRPM: Double

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let revsPerSec = max(0.3, min(rpm / 1200.0, 5.0))
            let angle = Angle.degrees((t * revsPerSec * 360.0).truncatingRemainder(dividingBy: 360.0))

            ZStack {
                Circle()
                    .fill(Color.accentColor.opacity(0.12))
                Image(systemName: "fanblades.fill")
                    .font(.title2)
                    .foregroundColor(.accentColor)
                    .rotationEffect(rpm > 50 ? angle : .zero)
            }
        }
    }
}

struct SensorTileView: View {
    let sensor: TempSensor
    let useFahrenheit: Bool

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(colorForTemp(sensor.celsius))
                .frame(width: 9, height: 9)

            VStack(alignment: .leading, spacing: 1) {
                Text(sensor.name)
                    .font(.caption.weight(.medium))
                    .lineLimit(1)
                Text("\(sensor.category.rawValue) · \(sensor.key)")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }

            Spacer()

            Text(sensor.formatted(fahrenheit: useFahrenheit))
                .font(.system(.callout, design: .rounded).weight(.bold))
                .foregroundColor(colorForTemp(sensor.celsius))
                .monospacedDigit()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Color.secondary.opacity(0.07))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.secondary.opacity(0.14), lineWidth: 1)
        )
        .cornerRadius(10)
    }

    private func colorForTemp(_ celsius: Double) -> Color {
        switch celsius {
        case ..<52: return .teal
        case 52..<68: return .green
        case 68..<82: return .orange
        default: return .red
        }
    }
}

struct LiveHistoryChart: View {
    let points: [HistoryPoint]
    let useFahrenheit: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("Historial en tiempo real", systemImage: "waveform.path.ecg")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.secondary)
                Spacer()
                HStack(spacing: 12) {
                    HStack(spacing: 4) {
                        Circle().fill(Color.orange).frame(width: 7, height: 7)
                        Text("Temp. Máx")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    HStack(spacing: 4) {
                        Circle().fill(Color.cyan).frame(width: 7, height: 7)
                        Text("RPM Media")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }

            Canvas { context, size in
                guard points.count >= 2 else { return }

                let w = size.width
                let h = size.height
                let count = points.count

                // Temperature path (25°C .. 105°C)
                var tempPath = Path()
                for (idx, pt) in points.enumerated() {
                    let x = w * CGFloat(idx) / CGFloat(count - 1)
                    let norm = min(max((pt.maxTemp - 25.0) / 80.0, 0), 1)
                    let y = h - CGFloat(norm) * (h - 8) - 4
                    if idx == 0 { tempPath.move(to: CGPoint(x: x, y: y)) }
                    else { tempPath.addLine(to: CGPoint(x: x, y: y)) }
                }

                // RPM path (0 .. 6500 RPM)
                var rpmPath = Path()
                for (idx, pt) in points.enumerated() {
                    let x = w * CGFloat(idx) / CGFloat(count - 1)
                    let norm = min(max(pt.avgRPM / 6500.0, 0), 1)
                    let y = h - CGFloat(norm) * (h - 8) - 4
                    if idx == 0 { rpmPath.move(to: CGPoint(x: x, y: y)) }
                    else { rpmPath.addLine(to: CGPoint(x: x, y: y)) }
                }

                // Soft grid
                for frac in [0.25, 0.5, 0.75] {
                    var g = Path()
                    g.move(to: CGPoint(x: 0, y: h * frac))
                    g.addLine(to: CGPoint(x: w, y: h * frac))
                    context.stroke(g, with: .color(.secondary.opacity(0.15)), lineWidth: 1)
                }

                context.stroke(rpmPath, with: .color(.cyan.opacity(0.85)), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                context.stroke(tempPath, with: .color(.orange), style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
            }
        }
    }
}
