import ScrechKit

struct SettingsDebugSection: View {
    @Bindable var model: FanVM
    
    var body: some View {
        Section("Debug") {
            LabeledContent {
                HStack {
                    Text(model.deviceName)
                    
                    SFButton("document.on.document") {
                        Pasteboard.copy(model.deviceName)
                    }
                }
            } label: {
                Text("Device")
            }
            
            LabeledContent(String("Helper status"), value: model.helperConnectionStatusText)

            Button(String("Reinstall helper"), systemImage: "wrench.and.screwdriver") {
                Task {
                    await model.reinstallHelper()
                }
            }

            Button(action: model.presentFakeUpdatePrompt) {
                LabeledContent {
                    Image(systemName: "arrow.trianglehead.clockwise")
                } label: {
                    Text(String("Show fake update alert"))
                }
            }
            
            Button(String("Check for updates in 2 seconds"), systemImage: "clock.badge.exclamationmark") {
                model.scheduleDebugUpdateCheck()
            }
            
            Button(action: copyDebugText) {
                LabeledContent {
                    Image(systemName: "document.on.document")
                } label: {
                    Text("Copy all sensor data")
                }
            }
        }
    }
    
    private func copyDebugText() {
        let sensorLines = model.temperatureSensors.map {
            "\($0.key): \($0.celsius.formatted(.number.precision(.fractionLength(1))))"
        }
        
        let text = ([model.deviceName, ""] + sensorLines).joined(separator: "\n")
        Pasteboard.copy(text)
    }
}
