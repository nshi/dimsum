import SwiftUI

struct PopoverView: View {
    @ObservedObject var preferences: PreferencesManager

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Dimsum")
                    .font(.headline)
                Spacer()
                Text(appVersion)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Divider()

            Toggle(isOn: $preferences.isDimmingEnabled) {
                Text("Enable Dimming")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(.switch)
            .accessibilityIdentifier("enableDimming")
            .accessibilityLabel("Enable Dimming")

            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Dimming Intensity")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    HStack {
                        Image(systemName: "sun.max")
                            .foregroundColor(.secondary)
                            .font(.caption)
                        Slider(value: $preferences.dimmingIntensity, in: 0.1...0.8)
                        Image(systemName: "moon.fill")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                }

                Toggle(isOn: $preferences.pauseOnFloatingWindows) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Pause on Floating Windows")
                        Text("Always-on-top & PiP windows")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .toggleStyle(.switch)
                .accessibilityIdentifier("pauseOnFloatingWindows")
                .accessibilityLabel("Pause on Floating Windows")
            }
            .opacity(preferences.isDimmingEnabled ? 1.0 : 0.5)
            .disabled(!preferences.isDimmingEnabled)

            Divider()

            Toggle(isOn: $preferences.launchAtLogin) {
                Text("Start on Login")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(.switch)

            Divider()

            QuitButton()
        }
        .padding(16)
        .frame(width: 280)
    }

    private var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        return "v\(version)"
    }
}
