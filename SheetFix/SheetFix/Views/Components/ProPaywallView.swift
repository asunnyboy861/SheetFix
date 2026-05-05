import SwiftUI
import StoreKit

struct ProPaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var purchaseManager = PurchaseManager.shared
    @State private var isPurchasing = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    headerSection
                    featuresList
                    purchaseButton
                    restoreButton
                    termsText
                }
                .padding()
            }
            .navigationTitle("SheetFix Pro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
            .overlay {
                if isPurchasing {
                    ProgressOverlay(message: "Processing purchase...")
                }
            }
        }
    }

    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "crown.fill")
                .font(.system(size: 56))
                .foregroundStyle(.yellow)

            Text("Unlock SheetFix Pro")
                .font(.title2)
                .fontWeight(.bold)

            Text("One-time purchase. Yours forever.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 20)
    }

    private var featuresList: some View {
        VStack(spacing: 12) {
            ProFeatureRow(icon: "infinity", title: "Unlimited Cleanings", description: "No monthly limits")
            ProFeatureRow(icon: "calendar.badge.clock", title: "Date Standardization", description: "All dates → yyyy-MM-dd")
            ProFeatureRow(icon: "textformat", title: "Column Normalization", description: "Smart header renaming")
            ProFeatureRow(icon: "dollarsign.circle", title: "Currency Formatting", description: "Consistent decimal format")
            ProFeatureRow(icon: "doc.on.doc", title: "Duplicate Removal", description: "Auto-detect & remove dupes")
            ProFeatureRow(icon: "square.and.arrow.up", title: "All Export Formats", description: "CSV, TSV, and XLSX")
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var purchaseButton: some View {
        Button {
            Task {
                isPurchasing = true
                let success = await purchaseManager.purchase()
                isPurchasing = false
                if success {
                    dismiss()
                }
            }
        } label: {
            Text("Buy SheetFix Pro — $9.99")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(.yellow, in: RoundedRectangle(cornerRadius: 12))
                .foregroundStyle(.black)
        }
    }

    private var restoreButton: some View {
        Button {
            Task {
                await purchaseManager.restorePurchases()
            }
        } label: {
            Text("Restore Purchases")
                .font(.subheadline)
                .foregroundStyle(.blue)
        }
    }

    private var termsText: some View {
        Text("One-time purchase. No subscription. All future basic feature updates included.")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
    }
}

private struct ProFeatureRow: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.yellow)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Image(systemName: "checkmark")
                .foregroundStyle(.green)
        }
    }
}

#Preview {
    ProPaywallView()
}
