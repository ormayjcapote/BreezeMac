import SwiftUI
import BreezeCore

struct SettingsView: View {
    @ObservedObject var manager: FanManager
    @State private var copiedPayPal = false

    var body: some View {
        Form {
            Section("Permisos de control SMC") {
                HStack(alignment: .center, spacing: 12) {
                    Image(systemName: manager.isPrivilegedHelperInstalled ? "checkmark.shield.fill" : "lock.shield")
                        .font(.title2)
                        .foregroundColor(manager.isPrivilegedHelperInstalled ? .green : .orange)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(manager.isPrivilegedHelperInstalled ? "Ayudante SMC instalado (sin contraseña)" : "Ayudante SMC no instalado")
                            .font(.headline)
                        Text(manager.isPrivilegedHelperInstalled
                             ? "BreezeMac puede ajustar curvas térmicas en segundo plano sin pedir contraseña."
                             : "Instala el binario seguro en /usr/local/libexec/breezemac-helper para permitir ajustes automáticos sin contraseña.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    if manager.isPrivilegedHelperInstalled {
                        Button("Desinstalar", role: .destructive) {
                            manager.uninstallPrivilegedHelper()
                        }
                        .disabled(manager.isApplyingCommand)
                    } else {
                        Button("Instalar") {
                            manager.installPrivilegedHelper()
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(manager.isApplyingCommand)
                    }
                }
                .padding(.vertical, 4)
            }

            Section("General y Barra de Menú") {
                Picker("Intervalo de actualización", selection: $manager.settings.pollingInterval) {
                    Text("1 segundo (Rápido)").tag(1.0)
                    Text("2 segundos (Recomendado)").tag(2.0)
                    Text("5 segundos (Ahorro)").tag(5.0)
                }
                .onChange(of: manager.settings.pollingInterval) { _ in
                    manager.saveSettings()
                }

                Toggle("Usar grados Fahrenheit (°F)", isOn: $manager.settings.useFahrenheit)
                    .onChange(of: manager.settings.useFahrenheit) { _ in
                        manager.saveSettings()
                    }

                Toggle("Mostrar RPM en la barra de menú", isOn: $manager.settings.showRPMInMenuBar)
                    .onChange(of: manager.settings.showRPMInMenuBar) { _ in
                        manager.saveSettings()
                    }

                Toggle("Mostrar temperatura en la barra de menú", isOn: $manager.settings.showTempInMenuBar)
                    .onChange(of: manager.settings.showTempInMenuBar) { _ in
                        manager.saveSettings()
                    }
            }

            Section("Seguridad Térmica") {
                Toggle("Protección automática ante sobrecalentamiento", isOn: $manager.settings.emergencyOverrideEnabled)
                    .onChange(of: manager.settings.emergencyOverrideEnabled) { _ in
                        manager.saveSettings()
                    }

                HStack {
                    Text("Temperatura crítica: \(Int(manager.settings.emergencyTempCelsius)) °C")
                    Spacer()
                    Slider(value: $manager.settings.emergencyTempCelsius, in: 85...102, step: 1)
                        .frame(width: 180)
                        .onChange(of: manager.settings.emergencyTempCelsius) { _ in
                            manager.saveSettings()
                        }
                }
                .disabled(!manager.settings.emergencyOverrideEnabled)
            }

            Section("Pruebas / Diagnóstico") {
                Toggle("Modo Simulación (sin modificar hardware real)", isOn: $manager.isSimulationMode)
                    .onChange(of: manager.isSimulationMode) { _ in
                        manager.history.removeAll()
                        manager.pollHardware()
                    }
            }

            Section("Apoyar BreezeMac (Donación)") {
                HStack(alignment: .center, spacing: 12) {
                    Image(systemName: "heart.circle.fill")
                        .font(.title2)
                        .foregroundColor(.pink)

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Donar por PayPal")
                            .font(.headline)
                        Text("Cuenta: \(DonationConfig.paypalEmail)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    Button(copiedPayPal ? "Copiado" : "Copiar") {
                        DonationConfig.copyEmailToClipboard()
                        copiedPayPal = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                            copiedPayPal = false
                        }
                    }
                    .controlSize(.small)

                    Button("Abrir PayPal") {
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
        .frame(width: 540, height: 500)
    }
}
