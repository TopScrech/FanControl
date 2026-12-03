import SwiftUI

struct TroubleshootingStepView: View {
    let number: Int
    let text: LocalizedStringKey
    
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(number, format: .number)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            
            Text(text)
        }
        .accessibilityElement(children: .combine)
    }
}
