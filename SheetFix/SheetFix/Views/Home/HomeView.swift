import SwiftUI
import UniformTypeIdentifiers

struct HomeView: View {
    @Bindable var viewModel: MainViewModel
    @State private var showFileImporter = false
    @State private var showSettings = false

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                heroSection
                featuresSection
                importSection
            }
            .padding()
        }
        .navigationTitle("SheetFix")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
            }
        }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [
                UTType(filenameExtension: "xlsx")!,
                UTType(filenameExtension: "csv")!,
                UTType(filenameExtension: "tsv")!
            ],
            allowsMultipleSelection: false
        ) { result in
            handleFileImport(result)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .overlay {
            if viewModel.isImporting || viewModel.isAnalyzing {
                ProgressOverlay(message: viewModel.isImporting ? "Importing file..." : "Analyzing data...")
            }
        }
    }

    private var heroSection: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 64))
                .foregroundStyle(.blue)

            Text("Clean Your Messy Spreadsheets")
                .font(.title)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)

            Text("Import XLSX, CSV, or TSV files and instantly detect and fix data quality issues.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 20)
    }

    private var featuresSection: some View {
        VStack(spacing: 12) {
            FeatureRow(icon: "sparkle.magnifyingglass", title: "Quality Report", description: "Instant data health check")
            FeatureRow(icon: "wand.and.stars", title: "Auto Clean", description: "Fix spaces, dates, duplicates & more")
            FeatureRow(icon: "square.and.arrow.up", title: "Export Clean", description: "Save as CSV, TSV, or XLSX")
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var importSection: some View {
        VStack(spacing: 16) {
            Button {
                showFileImporter = true
            } label: {
                Label("Import Spreadsheet", systemImage: "plus.circle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.blue, in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(.white)
            }

            Text("Supports .xlsx, .csv, .tsv")
                .font(.caption)
                .foregroundStyle(.secondary)

            if !viewModel.isProUser {
                Text("\(viewModel.freeCleaningsRemaining) free cleanings remaining this month")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
    }

    private func handleFileImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            if let url = urls.first {
                Task { await viewModel.importFile(url: url) }
            }
        case .failure(let error):
            viewModel.errorMessage = error.localizedDescription
            viewModel.showError = true
        }
    }
}

private struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.blue)
                .frame(width: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
    }
}

#Preview {
    NavigationStack {
        HomeView(viewModel: MainViewModel())
    }
}
