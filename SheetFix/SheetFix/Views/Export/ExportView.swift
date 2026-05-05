import SwiftUI

struct ExportView: View {
    @Bindable var viewModel: MainViewModel
    @State private var showShareSheet = false
    @State private var exportedFileURL: URL?
    @State private var selectedFormat: ExportService.ExportFormat = .csv

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                resultSummaryCard
                formatSelectionCard
                exportButtons
                startOverButton
            }
            .padding()
        }
        .navigationTitle("Export")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showShareSheet) {
            if let url = exportedFileURL {
                ShareSheet(activityItems: [url])
            }
        }
    }

    private var resultSummaryCard: some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 48))
                .foregroundStyle(.green)

            Text("Cleaning Complete!")
                .font(.title2)
                .fontWeight(.bold)

            if let result = viewModel.cleaningResult {
                VStack(spacing: 8) {
                    ResultRow(label: "Original Rows", value: "\(result.originalRows)")
                    ResultRow(label: "Cleaned Rows", value: "\(result.cleanedRows)")
                    ResultRow(label: "Duplicates Removed", value: "\(result.removedDuplicates)")
                    ResultRow(label: "Columns Normalized", value: "\(result.normalizedColumns)")

                    if !result.issuesFixed.isEmpty {
                        Divider()
                        ForEach(Array(result.issuesFixed.sorted(by: { $0.key < $1.key })), id: \.key) { key, value in
                            ResultRow(label: formatIssueKey(key), value: "\(value) fixed")
                        }
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var formatSelectionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Export Format")
                .font(.headline)

            HStack(spacing: 12) {
                FormatButton(format: .csv, label: "CSV", icon: "doc.text", selected: selectedFormat == .csv) {
                    selectedFormat = .csv
                }

                FormatButton(format: .tsv, label: "TSV", icon: "doc.text", selected: selectedFormat == .tsv) {
                    selectedFormat = .tsv
                }

                FormatButton(format: .xlsx, label: "XLSX", icon: "doc.richtext", selected: selectedFormat == .xlsx, isPro: !viewModel.isProUser) {
                    if viewModel.isProUser {
                        selectedFormat = .xlsx
                    }
                }
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var exportButtons: some View {
        VStack(spacing: 12) {
            Button {
                Task {
                    if let url = await viewModel.exportData(format: selectedFormat) {
                        exportedFileURL = url
                        showShareSheet = true
                    }
                }
            } label: {
                Label("Share Exported File", systemImage: "square.and.arrow.up")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.blue, in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(.white)
            }
        }
    }

    private var startOverButton: some View {
        Button {
            viewModel.reset()
        } label: {
            Text("Clean Another File")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private func formatIssueKey(_ key: String) -> String {
        switch key {
        case "trimSpaces": return "Spaces Trimmed"
        case "nonPrintable": return "Non-Printable Removed"
        case "columnNames": return "Column Names"
        case "dates": return "Dates Standardized"
        case "currency": return "Currency Standardized"
        case "duplicates": return "Duplicates"
        case "missingValues": return "Missing Values"
        default: return key
        }
    }
}

private struct ResultRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline)
                .fontWeight(.semibold)
        }
    }
}

private struct FormatButton: View {
    let format: ExportService.ExportFormat
    let label: String
    let icon: String
    let selected: Bool
    var isPro: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack {
                    Image(systemName: icon)
                        .font(.title2)
                    if isPro {
                        Image(systemName: "lock.fill")
                            .font(.caption2)
                            .foregroundStyle(.yellow)
                            .offset(x: 12, y: -8)
                    }
                }
                Text(label)
                    .font(.caption)
                    .fontWeight(selected ? .bold : .regular)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(selected ? Color.blue.opacity(0.2) : Color.clear, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(selected ? Color.blue : Color.gray.opacity(0.3), lineWidth: selected ? 2 : 1))
        }
        .foregroundStyle(selected ? .blue : .primary)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    NavigationStack {
        ExportView(viewModel: MainViewModel())
    }
}
