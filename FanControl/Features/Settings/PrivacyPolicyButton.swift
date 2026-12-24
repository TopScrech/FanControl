import ScrechKit

struct PrivacyPolicyButton: View {
    @Environment(\.openURL) private var openURL
    
    private let url = URL(string: "https://fancontrol.dev/privacy.pdf")!
    
    var body: some View {
        Button("Privacy Policy", systemImage: "doc.text") {
            openURL(url)
        }
    }
}
