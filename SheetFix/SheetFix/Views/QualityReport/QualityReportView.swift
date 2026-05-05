import SwiftUI

struct QualityReportView: View {
    @Bindable var viewModel: MainViewModel
    @State private var selectedIssueType: DataIssue.IssueType?

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                scoreCard
                fileSummaryCard
                issuesSummaryCard
                issuesList
                actionButtons
            }
            .padding()
        }
        .navigationTitle("Quality Report")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Home") {
                    viewModel.reset()
                }
            }
        }
    }

    private var scoreCard: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.2), lineWidth: 8)
                    .frame(width: 120, height: 120)

                Circle()
                    .trim(from: 0, to: CGFloat(viewModel.qualityReport?.score ?? 0) / 100.0)
                    .stroke(scoreColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .frame(width: 120, height: 120)
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 4) {
                    Text("\(viewModel.qualityReport?.score ?? 0)")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(scoreColor)
                    Text("/ 100")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Text(scoreLabel)
                .font(.headline)
                .foregroundStyle(scoreColor)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var fileSummaryCard: some View {
        HStack(spacing: 0) {
            SummaryItem(title: "Rows", value: "\(viewModel.qualityReport?.totalRows ?? 0)")
            Divider().frame(height: 40)
            SummaryItem(title: "Columns", value: "\(viewModel.qualityReport?.totalColumns ?? 0)")
            Divider().frame(height: 40)
            SummaryItem(title: "Issues", value: "\(viewModel.qualityReport?.issues.count ?? 0)")
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var issuesSummaryCard: some View {
        HStack(spacing: 16) {
            IssueBadge(count: viewModel.qualityReport?.criticalCount ?? 0, label: "Critical", color: .red)
            IssueBadge(count: viewModel.qualityReport?.warningCount ?? 0, label: "Warning", color: .orange)
            IssueBadge(count: viewModel.qualityReport?.infoCount ?? 0, label: "Info", color: .blue)
            Spacer()
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var issuesList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Issues Found")
                .font(.headline)
                .padding(.bottom, 4)

            let filteredIssues = selectedIssueType == nil
                ? viewModel.dataIssues
                : viewModel.dataIssues.filter { $0.issueType == selectedIssueType }

            if filteredIssues.isEmpty {
                Text("No issues found!")
                    .foregroundStyle(.green)
                    .padding()
            } else {
                ForEach(filteredIssues.prefix(20)) { issue in
                    IssueRow(issue: issue)
                }

                if filteredIssues.count > 20 {
                    Text("... and \(filteredIssues.count - 20) more issues")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                viewModel.currentStep = .cleaning
            } label: {
                Label("Start Cleaning", systemImage: "wand.and.stars")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.blue, in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(.white)
            }

            Button {
                viewModel.reset()
            } label: {
                Text("Import Another File")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var scoreColor: Color {
        guard let score = viewModel.qualityReport?.score else { return .gray }
        if score >= 80 { return .green }
        if score >= 50 { return .orange }
        return .red
    }

    private var scoreLabel: String {
        guard let score = viewModel.qualityReport?.score else { return "Unknown" }
        if score >= 80 { return "Good Quality" }
        if score >= 50 { return "Needs Cleaning" }
        return "Poor Quality"
    }
}

private struct SummaryItem: View {
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct IssueBadge: View {
    let count: Int
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text("\(count)")
                .font(.title3)
                .fontWeight(.bold)
                .foregroundStyle(count > 0 ? color : .secondary)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

private struct IssueRow: View {
    let issue: DataIssue

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: issue.severity == .critical ? "exclamationmark.triangle.fill" : issue.severity == .warning ? "exclamationmark.circle.fill" : "info.circle.fill")
                .foregroundStyle(issue.severity == .critical ? .red : issue.severity == .warning ? .orange : .blue)
                .font(.caption)

            VStack(alignment: .leading, spacing: 2) {
                Text(issue.description)
                    .font(.caption)
                    .lineLimit(2)
                if !issue.suggestedFix.isEmpty {
                    Text("Fix: \(issue.suggestedFix)")
                        .font(.caption2)
                        .foregroundStyle(.green)
                }
            }

            Spacer()
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    NavigationStack {
        QualityReportView(viewModel: MainViewModel())
    }
}
