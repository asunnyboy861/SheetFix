import SwiftUI

struct CleaningView: View {
    @Bindable var viewModel: MainViewModel
    @State private var showProPaywall = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                cleaningOptionsCard
                proFeaturesCard
                cleanButton
            }
            .padding()
        }
        .navigationTitle("Clean Data")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Back") {
                    viewModel.currentStep = .qualityReport
                }
            }
        }
        .sheet(isPresented: $showProPaywall) {
            ProPaywallView()
        }
        .overlay {
            if viewModel.isCleaning {
                ProgressOverlay(message: "Cleaning data...")
            }
        }
    }

    private var cleaningOptionsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Cleaning Options")
                .font(.headline)

            CleaningToggleRow(
                title: "Trim Extra Spaces",
                subtitle: "Remove leading, trailing, and multiple spaces",
                isOn: $viewModel.cleaningOptions.trimSpaces,
                isProOnly: false
            )

            CleaningToggleRow(
                title: "Remove Non-Printable Chars",
                subtitle: "Clean hidden characters and control codes",
                isOn: $viewModel.cleaningOptions.removeNonPrintable,
                isProOnly: false
            )

            Divider()

            CleaningToggleRow(
                title: "Remove Duplicates",
                subtitle: "Detect and remove duplicate rows",
                isOn: $viewModel.cleaningOptions.removeDuplicates,
                isProOnly: true,
                isProUser: viewModel.isProUser,
                onLockedTap: { showProPaywall = true }
            )

            CleaningToggleRow(
                title: "Standardize Dates",
                subtitle: "Convert all dates to yyyy-MM-dd format",
                isOn: $viewModel.cleaningOptions.standardizeDates,
                isProOnly: true,
                isProUser: viewModel.isProUser,
                onLockedTap: { showProPaywall = true }
            )

            CleaningToggleRow(
                title: "Normalize Column Names",
                subtitle: "Standardize column headers to Title Case",
                isOn: $viewModel.cleaningOptions.normalizeColumnNames,
                isProOnly: true,
                isProUser: viewModel.isProUser,
                onLockedTap: { showProPaywall = true }
            )

            CleaningToggleRow(
                title: "Standardize Currency",
                subtitle: "Normalize currency values to decimal format",
                isOn: $viewModel.cleaningOptions.standardizeCurrency,
                isProOnly: true,
                isProUser: viewModel.isProUser,
                onLockedTap: { showProPaywall = true }
            )
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var proFeaturesCard: some View {
        Group {
            if !viewModel.isProUser {
                VStack(spacing: 12) {
                    HStack {
                        Image(systemName: "crown.fill")
                            .foregroundStyle(.yellow)
                        Text("Upgrade to Pro")
                            .font(.headline)
                        Spacer()
                    }

                    Text("Unlock all cleaning features, unlimited cleanings, and export to all formats.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Button {
                        showProPaywall = true
                    } label: {
                        Text("Get SheetFix Pro - $9.99")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(.yellow, in: RoundedRectangle(cornerRadius: 10))
                            .foregroundStyle(.black)
                    }
                }
                .padding()
                .background(.yellow.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))
            }
        }
    }

    private var cleanButton: some View {
        Button {
            Task { await viewModel.cleanData() }
        } label: {
            Label("Clean My Data", systemImage: "wand.and.stars.inverse")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(viewModel.canClean ? Color.blue : Color.gray, in: RoundedRectangle(cornerRadius: 12))
                .foregroundStyle(.white)
        }
        .disabled(!viewModel.canClean)
    }
}

private struct CleaningToggleRow: View {
    let title: String
    let subtitle: String
    @Binding var isOn: Bool
    var isProOnly: Bool = false
    var isProUser: Bool = false
    var onLockedTap: (() -> Void)? = nil

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.medium)
                    if isProOnly && !isProUser {
                        Image(systemName: "crown.fill")
                            .font(.caption2)
                            .foregroundStyle(.yellow)
                    }
                }
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if isProOnly && !isProUser {
                Button {
                    onLockedTap?()
                } label: {
                    Image(systemName: "lock.fill")
                        .foregroundStyle(.gray)
                }
            } else {
                Toggle("", isOn: $isOn)
                    .labelsHidden()
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    NavigationStack {
        CleaningView(viewModel: MainViewModel())
    }
}
