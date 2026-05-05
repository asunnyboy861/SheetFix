import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var purchaseManager = PurchaseManager.shared
    @State private var showProPaywall = false

    var body: some View {
        NavigationStack {
            List {
                proSection
                aboutSection
                supportSection
                legalSection
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showProPaywall) {
                ProPaywallView()
            }
        }
    }

    private var proSection: some View {
        Section {
            if purchaseManager.isProUnlocked {
                HStack {
                    Image(systemName: "crown.fill")
                        .foregroundStyle(.yellow)
                    Text("SheetFix Pro")
                        .fontWeight(.semibold)
                    Spacer()
                    Text("Active")
                        .foregroundStyle(.green)
                }
            } else {
                Button {
                    showProPaywall = true
                } label: {
                    HStack {
                        Image(systemName: "crown")
                            .foregroundStyle(.yellow)
                        Text("Upgrade to Pro")
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        } header: {
            Text("Subscription")
        }
    }

    private var aboutSection: some View {
        Section {
            LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
            LabeledContent("Build", value: Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1")
        } header: {
            Text("About")
        }
    }

    private var supportSection: some View {
        Section {
            Link(destination: URL(string: "https://zzoutuo.com/sheetfix/support")!) {
                HStack {
                    Label("Contact Support", systemImage: "envelope")
                    Spacer()
                    Image(systemName: "arrow.up.right.square")
                        .foregroundStyle(.secondary)
                }
            }

            Link(destination: URL(string: "https://zzoutuo.com/sheetfix/feedback")!) {
                HStack {
                    Label("Send Feedback", systemImage: "text.bubble")
                    Spacer()
                    Image(systemName: "arrow.up.right.square")
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("Support")
        }
    }

    private var legalSection: some View {
        Section {
            Link(destination: URL(string: "https://zzoutuo.com/sheetfix/privacy")!) {
                HStack {
                    Text("Privacy Policy")
                    Spacer()
                    Image(systemName: "arrow.up.right.square")
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("Legal")
        }
    }
}

#Preview {
    SettingsView()
}
