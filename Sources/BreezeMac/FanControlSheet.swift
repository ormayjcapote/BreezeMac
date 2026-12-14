import SwiftUI
import BreezeCore

struct FanControlSheet: View {
    @ObservedObject var manager: FanManager
    let fan: FanInfo
    @Environment(\.dismiss) private var dismiss

    enum ModeTab: Int, CaseIterable, Identifiable {
        case automatic = 0
        case constant = 1
        case sensor = 2
        var id: Int { rawValue }
    }

    @State private var selectedTab: ModeTab = .automatic
    @State private var constantRPM: Double = 2500
    @State private var selectedSensorKey: String = "TC0P"
    @State private var minTemp: Double = 55
    @State private var maxTemp: Double = 85

    private var t: L10n { manager.l10n }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Header
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.accentColor.opacity(0.15))
                        .frame(width: 40, height: 40)
                    Image(systemName: "fanblades.fill")
                        .font(.title3)
                        .foregroundColor(.accentColor)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(t.fanName(fan))
                        .font(.headline)
                    Text(t.fanCurrentRange(
                        current: Int(fan.currentRPM.rounded()),
                        min: Int(fan.minRPM),
                        max: Int(fan.maxRPM)
                    ))
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
                Spacer()
            }

            Picker("", selection: $selectedTab) {
                Text(t.modeTabAuto).tag(ModeTab.automatic)
                Text(t.modeTabConstant).tag(ModeTab.constant)
                Text(t.modeTabSensor).tag(ModeTab.sensor)
            }
            .labelsHidden()
            .pickerStyle(.segmented)

            Group {
                switch selectedTab {
                case .automatic:
                    automaticSection
                case .constant:
                    constantSection
                case .sensor:
                    sensorSection
                }
            }
            .frame(maxWidth: .infinity, minHeight: 220, alignment: .topLeading)

            Divider()

            HStack {
                Button(t.cancel) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button(t.apply) {
                    applyChanges()
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(width: 470)
        .preferredColorScheme(manager.settings.theme.colorScheme)
        .onAppear {
            loadInitialState()
        }
    }

    private var automaticSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(t.nativeControlTitle, systemImage: "applelogo")
                .font(.subheadline.weight(.semibold))
            Text(t.nativeControlDesc)
                .font(.callout)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(10)
    }

    private var constantSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(t.targetSpeed)
                    .font(.subheadline.weight(.medium))
                Spacer()
                Text("\(Int(constantRPM.rounded())) RPM")
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundColor(.accentColor)
                    .monospacedDigit()
            }

            Slider(value: $constantRPM, in: fan.minRPM...fan.maxRPM, step: 50)

            HStack {
                Text("\(Int(fan.minRPM)) RPM")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Text("\(Int(((constantRPM - fan.minRPM) / max(fan.maxRPM - fan.minRPM, 1)) * 100))%")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.secondary)
                Spacer()
                Text("\(Int(fan.maxRPM)) RPM")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack(spacing: 8) {
                quickPercentButton(t.minShort, pct: 0.0)
                quickPercentButton("35%", pct: 0.35)
                quickPercentButton("65%", pct: 0.65)
                quickPercentButton(t.maxShort, pct: 1.0)
            }
            .padding(.top, 4)

            Text(t.safeRangeHint)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(14)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(10)
    }

    private func quickPercentButton(_ title: String, pct: Double) -> some View {
        Button(title) {
            constantRPM = (fan.minRPM + (fan.maxRPM - fan.minRPM) * pct).rounded()
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
    }

    private var sensorSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !manager.sensors.isEmpty {
                HStack {
                    Text(t.referenceSensor)
                        .font(.subheadline.weight(.medium))
                    Spacer()
                    Picker("", selection: $selectedSensorKey) {
                        ForEach(manager.sensors) { sensor in
                            Text("\(t.sensorName(sensor)) (\(sensor.formatted(fahrenheit: manager.settings.useFahrenheit)))")
                                .tag(sensor.key)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 245)
                }
            }

            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(t.startTemp(Int(minTemp)))
                        .font(.caption.weight(.medium))
                    Slider(value: $minTemp, in: 30...80, step: 1)
                        .onChange(of: minTemp) { val in
                            if maxTemp < val + 8 {
                                maxTemp = min(100, val + 8)
                            }
                        }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(t.maxCurveTemp(Int(maxTemp)))
                        .font(.caption.weight(.medium))
                    Slider(value: $maxTemp, in: 50...100, step: 1)
                        .onChange(of: maxTemp) { val in
                            if minTemp > val - 8 {
                                minTemp = max(30, val - 8)
                            }
                        }
                }
            }

            CurvePreviewCanvas(
                minTemp: minTemp,
                maxTemp: maxTemp,
                currentTemp: manager.sensors.first(where: { $0.key == selectedSensorKey })?.celsius ?? 50
            )
            .frame(height: 84)
            .background(Color.secondary.opacity(0.08))
            .cornerRadius(8)

            if !manager.isPrivilegedHelperInstalled && !manager.isSimulationMode {
                HStack(spacing: 6) {
                    Image(systemName: "info.circle.fill")
                        .foregroundColor(.orange)
                    Text(t.curveHelperNotice)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(14)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(10)
    }

    private func loadInitialState() {
        selectedSensorKey = manager.primarySensor?.key ?? "TC0P"
        constantRPM = max(fan.minRPM, min(fan.maxRPM, fan.currentRPM))

        switch manager.mode(for: fan.index) {
        case .automatic:
            selectedTab = .automatic
        case .constant(let rpm):
            selectedTab = .constant
            constantRPM = max(fan.minRPM, min(fan.maxRPM, rpm))
        case .sensorBased(let key, let minT, let maxT):
            selectedTab = .sensor
            if manager.sensors.contains(where: { $0.key == key }) {
                selectedSensorKey = key
            }
            minTemp = minT
            maxTemp = maxT
        }
    }

    private func applyChanges() {
        switch selectedTab {
        case .automatic:
            manager.setMode(.automatic, for: fan.index)
        case .constant:
            manager.setMode(.constant(rpm: constantRPM), for: fan.index)
        case .sensor:
            manager.setMode(.sensorBased(sensorKey: selectedSensorKey, minTemp: minTemp, maxTemp: maxTemp), for: fan.index)
        }
    }
}

struct CurvePreviewCanvas: View {
    let minTemp: Double
    let maxTemp: Double
    let currentTemp: Double

    var body: some View {
        Canvas { context, size in
            let padX: CGFloat = 14
            let padY: CGFloat = 12
            let w = size.width - padX * 2
            let h = size.height - padY * 2

            let tempMinAxis = 25.0
            let tempMaxAxis = 105.0

            func xFor(_ t: Double) -> CGFloat {
                let ratio = min(max((t - tempMinAxis) / (tempMaxAxis - tempMinAxis), 0), 1)
                return padX + CGFloat(ratio) * w
            }

            func yFor(_ pct: Double) -> CGFloat {
                padY + h - CGFloat(min(max(pct, 0), 1)) * h
            }

            for pct in [0.0, 0.5, 1.0] {
                var grid = Path()
                grid.move(to: CGPoint(x: padX, y: yFor(pct)))
                grid.addLine(to: CGPoint(x: padX + w, y: yFor(pct)))
                context.stroke(grid, with: .color(.secondary.opacity(0.22)), lineWidth: 1)
            }

            var curve = Path()
            let steps = 40
            for i in 0...steps {
                let t = tempMinAxis + (tempMaxAxis - tempMinAxis) * Double(i) / Double(steps)
                let span = max(maxTemp - minTemp, 1)
                let ratio = min(max((t - minTemp) / span, 0), 1)
                let curved = pow(ratio, 1.15)
                let pt = CGPoint(x: xFor(t), y: yFor(curved))
                if i == 0 { curve.move(to: pt) } else { curve.addLine(to: pt) }
            }
            context.stroke(curve, with: .color(.accentColor), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))

            let curSpan = max(maxTemp - minTemp, 1)
            let curRatio = min(max((currentTemp - minTemp) / curSpan, 0), 1)
            let curPt = CGPoint(x: xFor(currentTemp), y: yFor(pow(curRatio, 1.15)))
            let dotRect = CGRect(x: curPt.x - 4.5, y: curPt.y - 4.5, width: 9, height: 9)
            context.fill(Path(ellipseIn: dotRect), with: .color(.orange))
        }
    }
}
