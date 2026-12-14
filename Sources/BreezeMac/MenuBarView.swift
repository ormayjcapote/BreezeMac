import SwiftUI
import AppKit
import BreezeCore

struct MenuBarView: View {
    @ObservedObject var manager: FanManager
    let openMainWindow: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Top bar
            HStack {
                Image(systemName: "fanblades.fill")
                    .foregroundColor(.accentColor)
                Text("BreezeMac")
                    .font(.headline)
                Spacer()
                if manager.isSimulationMode {
                    Text("SIM")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.purple.opacity(0.2))
                        .foregroundColor(.purple)
                        .cornerRadius(4)
                }
                Text(manager.settings.activePreset.rawValue)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Divider()

            // Fans summary
            if manager.fans.isEmpty {
                Text("Sin ventiladores detectados")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                VStack(spacing: 8) {
                    ForEach(manager.fans) { fan in
                        HStack {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(fan.name)
                                    .font(.subheadline.weight(.medium))
                                Text(manager.mode(for: fan.index).displayName)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Text("\(Int(fan.currentRPM.rounded())) RPM")
                                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                                .monospacedDigit()
                        }
                    }
                }
            }

            // Key temps
            if !manager.sensors.isEmpty {
                Divider()
                VStack(spacing: 5) {
                    ForEach(manager.sensors.prefix(4)) { sensor in
                        HStack {
                            Text(sensor.name)
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text(sensor.formatted(fahrenheit: manager.settings.useFahrenheit))
                                .font(.caption.weight(.semibold))
                                .foregroundColor(tempColor(sensor.celsius))
                                .monospacedDigit()
                        }
                    }
                }
            }

            Divider()

            // Quick presets
            Text("Perfil rápido")
                .font(.caption.weight(.semibold))
                .foregroundColor(.secondary)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                ForEach([FanPreset.automatic, .silent, .balanced, .performance, .fullBlast], id: \.self) { preset in
                    Button {
                        manager.applyPreset(preset)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: preset.iconName)
                                .font(.caption)
                            Text(preset.rawValue)
                                .font(.caption)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                    }
                    .buttonStyle(.bordered)
                    .tint(manager.settings.activePreset == preset ? .accentColor : .secondary)
                }
            }

            Divider()

            HStack(spacing: 8) {
                Button("Panel Principal") {
                    openMainWindow()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Button {
                    DonationConfig.openPayPal()
                } label: {
                    Label("Donar", systemImage: "heart.fill")
                }
                .buttonStyle(.bordered)
                .tint(.pink)
                .controlSize(.small)
                .help("Donar por PayPal a \(DonationConfig.paypalEmail)")

                Spacer()

                Button("Salir") {
                    manager.restoreAutoOnQuitIfPossible()
                    NSApplication.shared.terminate(nil)
                }
                .controlSize(.small)
            }
        }
        .padding(14)
        .frame(width: 290)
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
