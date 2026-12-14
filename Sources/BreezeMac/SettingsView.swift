import SwiftUI
import BreezeCore

struct SettingsView: View {
    @ObservedObject var manager: FanManager
    @State private var copiedPayPal = false

    private var t: L10n { manager.l10n }

    var body: some View {
        Form {
            Section(t.appearanceAndLangSection) {
                Picker(t.themeLabel, selection: $manager.settings.theme) {
                    ForEach(AppTheme.allCases) { theme in
                        Label(t.themeOption(theme), systemImage: theme.iconName)
                            .tag(theme)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: manager.settings.theme) { _ in
                    manager.saveSettings()
                }

                Picker(t.languageLabel, selection: $manager.settings.language) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(t.languageOption(lang)).tag(lang)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: manager.settings.language) { _ in
                    manager.saveSettings()
                }
            }

            Section(t.smcPermissionsSection) {
                HStack(alignment: .center, spacing: 12) {
                    Image(systemName: manager.isPrivilegedHelperInstalled ? "checkmark.shield.fill" : "lock.shield")
                        .font(.title2)
                        .foregroundColor(manager.isPrivilegedHelperInstalled ? .green : .orange)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(manager.isPrivilegedHelperInstalled ? t.helperInstalledTitle : t.helperNotInstalledTitle)
                            .font(.headline)
                        Text(manager.isPrivilegedHelperInstalled ? t.helperInstalledDesc : t.helperNotInstalledDesc)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    if manager.isPrivilegedHelperInstalled {
                        Button(t.uninstall, role: .destructive) {
                            manager.uninstallPrivilegedHelper()
                        }
                        .disabled(manager.isApplyingCommand)
                    } else {
                        Button(t.install) {
                            manager.installPrivilegedHelper()
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(manager.isApplyingCommand)
                    }
                }
                .padding(.vertical, 4)
            }

            Section(t.generalSection) {
                Picker(t.pollingInterval, selection: $manager.settings.pollingInterval) {
                    Text(t.poll1s).tag(1.0)
                    Text(t.poll2s).tag(2.0)
                    Text(t.poll5s).tag(5.0)
                }
                .onChange(of: manager.settings.pollingInterval) { _ in
                    manager.saveSettings()
                }

                Toggle(t.useFahrenheit, isOn: $manager.settings.useFahrenheit)
                    .onChange(of: manager.settings.useFahrenheit) { _ in
                        manager.saveSettings()
                    }

                Toggle(t.showRPMMenuBar, isOn: $manager.settings.showRPMInMenuBar)
                    .onChange(of: manager.settings.showRPMInMenuBar) { _ in
                        manager.saveSettings()
                    }

                Toggle(t.showTempMenuBar, isOn: $manager.settings.showTempInMenuBar)
                    .onChange(of: manager.settings.showTempInMenuBar) { _ in
                        manager.saveSettings()
                    }
            }

            Section(t.safetySection) {
                Toggle(t.emergencyToggle, isOn: $manager.settings.emergencyOverrideEnabled)
                    .onChange(of: manager.settings.emergencyOverrideEnabled) { _ in
                        manager.saveSettings()
                    }

                HStack {
                    Text(t.criticalTemp(Int(manager.settings.emergencyTempCelsius)))
                    Spacer()
                    Slider(value: $manager.settings.emergencyTempCelsius, in: 85...102, step: 1)
                        .frame(width: 180)
                        .onChange(of: manager.settings.emergencyTempCelsius) { _ in
                            manager.saveSettings()
                        }
                }
                .disabled(!manager.settings.emergencyOverrideEnabled)
            }

            Section(t.diagnosticsSection) {
                Toggle(t.simToggle, isOn: $manager.isSimulationMode)
                    .onChange(of: manager.isSimulationMode) { _ in
                        manager.history.removeAll()
                        manager.pollHardware()
                    }
            }

            Section(t.supportSection) {
                HStack(alignment: .center, spacing: 12) {
                    Image(systemName: "heart.circle.fill")
                        .font(.title2)
                        .foregroundColor(.pink)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(t.donatePayPal)
                            .font(.headline)
                        Text(t.accountLabel(DonationConfig.paypalEmail))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    Button(copiedPayPal ? t.copied : t.copy) {
                        DonationConfig.copyEmailToClipboard()
                        copiedPayPal = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                            copiedPayPal = false
                        }
                    }
                    .controlSize(.small)

                    Button(t.openPayPal) {
                        DonationConfig.openPayPal()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.blue)
                    .controlSize(.small)
                }
                .padding(.vertical, 4)
            }
        }
        .formStyle(.grouped)
        .frame(width: 560, height: 560)
        .preferredColorScheme(manager.settings.theme.colorScheme)
    }
}
