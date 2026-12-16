import SwiftUI

public struct SteadyMenu<Trace: View>: View {
    @Binding private var enabled: Bool
    @Binding private var launchAtLogin: Bool
    private let text: MenuText
    private let busy: Bool
    private let onQuit: () -> Void
    private let trace: Trace
    @State private var hoveringQuit = false

    public init(enabled: Binding<Bool>, launchAtLogin: Binding<Bool>,
                text: MenuText = .resolve(), busy: Bool = false, onQuit: @escaping () -> Void,
                @ViewBuilder trace: () -> Trace) {
        _enabled = enabled
        _launchAtLogin = launchAtLogin
        self.text = text
        self.busy = busy
        self.onQuit = onQuit
        self.trace = trace()
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 7) {
                Image(systemName: "waveform.path.ecg").accessibilityHidden(true)
                Text(verbatim: "Steady").font(.system(size: 14, weight: .semibold))
                Spacer()
                Button(action: onQuit) {
                    Image(systemName: "power")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(hoveringQuit ? Color.red : Color.primary)
                        .frame(width: 25, height: 25)
                        .background(.primary.opacity(0.09), in: Circle())
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .onHover { hoveringQuit = $0 }
                .help(Text(verbatim: text.quit))
                .accessibilityLabel(Text(verbatim: text.quit))
            }
            .frame(height: 34)
            Divider().padding(.vertical, 3)
            toggleRow(text.mode, isOn: $enabled, hint: text.warningIfNeeded(enabled: enabled))
                .disabled(busy)
            toggleRow(text.login, isOn: $launchAtLogin)
            trace.frame(height: 26).accessibilityLabel(Text(verbatim: text.history))
        }
        .padding(.horizontal, 15).padding(.top, 7).padding(.bottom, 12)
        .frame(width: 236)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func toggleRow(_ title: String, isOn: Binding<Bool>, hint: String? = nil) -> some View {
        HStack(spacing: 1) {
            Text(verbatim: title).lineLimit(1).accessibilityHidden(true)
            if let hint {
                Image(systemName: "exclamationmark.circle")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
                    .help(Text(verbatim: hint))
                    .accessibilityHidden(true)
            }
            Spacer(minLength: 3)
            Toggle(isOn: isOn) { Text(verbatim: title) }
                .labelsHidden().toggleStyle(.switch).controlSize(.small)
                .accessibilityHint(Text(verbatim: hint ?? ""))
        }
        .frame(height: 32)
    }
}
