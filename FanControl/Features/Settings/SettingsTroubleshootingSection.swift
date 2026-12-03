import SwiftUI
import ServiceManagement

struct SettingsTroubleshootingSection: View {
    var body: some View {
        Section("Troubleshooting") {
            TroubleshootingStepView(number: 1, text: "Restart the app")
            
            TroubleshootingStepView(number: 2, text: "If the app is not updating, [download](https://fancontrol.dev) and install the latest version manually")
            
            TroubleshootingStepView(number: 3, text: "Restart your Mac")
            
            TroubleshootingStepView(number: 4, text: "Go to System Settings > General > Login Items > Allow in Background, find FanControl, and re-enable the toggle")
            
            HStack {
                TroubleshootingStepView(number: 5, text: "Open Login Items")
                
                Spacer()
                
                Button("Open", action: SMAppService.openSystemSettingsLoginItems)
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Open Login Items")
            }
        }
    }
}

#Preview {
    Form {
        SettingsTroubleshootingSection()
    }
    .formStyle(.grouped)
    .buttonStyle(.plain)
    .frame(width: 500)
}
