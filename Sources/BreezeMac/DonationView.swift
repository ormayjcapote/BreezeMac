import SwiftUI
import AppKit

enum DonationConfig {
    static let paypalEmail = "ormayjcapote@gmail.com"
    static let paypalDonateURLString = "https://www.paypal.com/donate/?business=ormayjcapote%40gmail.com&no_recurring=0&item_name=BreezeMac+-+Control+gratuito+de+ventiladores+para+Mac&currency_code=USD"

    static var paypalURL: URL? {
        URL(string: paypalDonateURLString)
    }

    static func openPayPal() {
        guard let url = paypalURL else { return }
        NSWorkspace.shared.open(url)
    }

    static func copyEmailToClipboard() {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(paypalEmail, forType: .string)
    }
}

struct DonationSheetView: View {
    @ObservedObject var manager: FanManager
    @Environment(\.dismiss) private var dismiss
    @State private var copied = false

    private var t: L10n { manager.l10n }

    var body: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(LinearGradient(
                        colors: [Color.pink, Color.orange],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .frame(width: 56, height: 56)
                Image(systemName: "heart.fill")
                    .font(.title)
                    .foregroundColor(.white)
            }

            VStack(spacing: 6) {
                Text(t.donateSheetTitle)
                    .font(.title3.weight(.bold))
                Text(t.donateSheetBody)
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 10) {
                Image(systemName: "envelope.fill")
                    .foregroundColor(.accentColor)
                Text(DonationConfig.paypalEmail)
                    .font(.system(.callout, design: .monospaced).weight(.semibold))
                    .textSelection(.enabled)
                Spacer()
                Button(copied ? t.copied : t.copy) {
                    DonationConfig.copyEmailToClipboard()
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                        copied = false
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            .padding(12)
            .background(Color.secondary.opacity(0.09))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
            )
            .cornerRadius(10)

            HStack(spacing: 12) {
                Button(t.close) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button {
                    DonationConfig.openPayPal()
                } label: {
                    Label(t.donateButton, systemImage: "heart.circle.fill")
                }
                .buttonStyle(.borderedProminent)
                .tint(.blue)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 430)
        .preferredColorScheme(manager.settings.theme.colorScheme)
    }
}
