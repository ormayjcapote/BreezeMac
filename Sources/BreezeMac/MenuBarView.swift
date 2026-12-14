import SwiftUI
import AppKit
import BreezeCore

struct MenuBarView: View {
    @ObservedObject var manager: FanManager
    let openMainWindow: () -> Void

    private var t: L10n { manager.l10n }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Top bar
            HStack(spacing: 8) {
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

                // Quick theme & language pills in Menu Bar
                Button {
                    manager.cycleTheme()
                } label: {
                    Image(systemName: manager.settings.theme.iconName)
                        .font(.caption)
                }
                .buttonStyle(.borderless)
                .help(t.themeHelp)

                Button {
                    manager.toggleLanguage()
                } label: {
                    Text(t.en ? "EN" : "ES")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Color.secondary.opacity(0.16))
                        .cornerRadius(4)
                }
                .buttonStyle(.plain)
                .help(t.langHelp)
            }

            Divider()

            // Fans summary
            if manager.fans.isEmpty {
                Text(t.noFansMenuBar)
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                VStack(spacing: 8) {
                    ForEach(manager.fans) { fan in
                        HStack {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(t.fanName(fan))
                                    .font(.subheadline.weight(.medium))
                                Text(t.modeDisplayName(manager.mode(for: fan.index)))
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
                            Text(t.sensorName(sensor))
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
            HStack {
                Text(t.quickProfile)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.secondary)
                Spacer()
                Text(t.presetTitle(manager.settings.activePreset))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                ForEach([FanPreset.automatic, .silent, .balanced, .performance, .fullBlast], id: \.self) { preset in
                    Button {
                        manager.applyPreset(preset)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: preset.iconName)
                                .font(.caption)
                            Text(t.presetTitle(preset))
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
                Button(t.mainPanel) {
                    openMainWindow()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Button {
                    DonationConfig.openPayPal()
                } label: {
                    Label(t.donate, systemImage: "heart.fill")
                }
                .buttonStyle(.bordered)
                .tint(.pink)
                .controlSize(.small)
                .help("\(t.donatePayPal) (\(DonationConfig.paypalEmail))")

                Spacer()

                Button(t.quit) {
                    manager.restoreAutoOnQuitIfPossible()
                    NSApplication.shared.terminate(nil)
                }
                .controlSize(.small)
            }
        }
        .padding(14)
        .frame(width: 300)
        .preferredColorScheme(manager.settings.theme.colorScheme)
    }

    private func tempColor(_ celsius: Double) -> Color {
        switch celsius {
        case ..<55: return .green
        case 55..<72: return .orange
        case 72..<85: return Color(red: 0.95, green: 0.45, blue: 0.1)
        default: return .red
        }
    }
}
