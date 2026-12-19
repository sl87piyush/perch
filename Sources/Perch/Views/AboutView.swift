import SwiftUI

struct AboutView: View {
    private static let repository = URL(string: "https://github.com/sl87piyush/perch")!
    private static let website = URL(string: "https://sl87piyush.github.io/perch/")!

    private var version: String? {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 9) {
                    PerchMark(size: 86)
                    Text("Perch")
                        .font(.system(size: 32, weight: .semibold))
                        .accessibilityAddTraits(.isHeader)
                    if let version {
                        Text("Version \(version)")
                            .foregroundStyle(.secondary)
                    }
                    Text("A free and open-source radial launcher for macOS.")
                        .multilineTextAlignment(.center)
                    ShareLink(item: Self.website, subject: Text("Perch for Mac")) {
                        Label("Share Perch", systemImage: "square.and.arrow.up")
                    }
                    .padding(.top, 4)
                }
                .frame(maxWidth: .infinity)
                .padding(22)
                .background(PerchDesign.surface, in: RoundedRectangle(cornerRadius: 16))

                VStack(spacing: 0) {
                    row("Report a bug or suggest a feature", icon: "ladybug",
                        url: Self.repository.appendingPathComponent("issues"))
                    Divider().padding(.horizontal, 15)
                    row("Source code and MIT license", icon: "chevron.left.forwardslash.chevron.right",
                        url: Self.repository)
                    Divider().padding(.horizontal, 15)
                    row("Privacy policy", icon: "hand.raised",
                        url: Self.website.appendingPathComponent("privacy.html"))
                }
                .background(PerchDesign.surface, in: RoundedRectangle(cornerRadius: 12))
            }
            .frame(maxWidth: 510)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
    }

    private func row(_ title: String, icon: String, url: URL) -> some View {
        Link(destination: url) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .frame(width: 20)
                    .foregroundStyle(PerchDesign.accent)
                Text(title)
                    .foregroundStyle(.primary)
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}
