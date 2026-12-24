import ScrechKit
import SafariCover

struct PrivacyPolicyButton: View {
    @State private var safariCover = false
    
    var body: some View {
        Button("Privacy Policy", systemImage: "doc.text") {
            safariCover = true
        }
        .tint(.primary)
        .safariCover($safariCover, url: "https://fancontrol.dev/privacy.pdf")
    }
}
