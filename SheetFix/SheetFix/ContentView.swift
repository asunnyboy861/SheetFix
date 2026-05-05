import SwiftUI

struct ContentView: View {
    @State private var viewModel = MainViewModel()

    var body: some View {
        NavigationStack {
            Group {
                switch viewModel.currentStep {
                case .home:
                    HomeView(viewModel: viewModel)
                case .qualityReport:
                    QualityReportView(viewModel: viewModel)
                case .cleaning:
                    CleaningView(viewModel: viewModel)
                case .export:
                    ExportView(viewModel: viewModel)
                }
            }
            .animation(.easeInOut(duration: 0.3), value: viewModel.currentStep)
        }
        .alert("Error", isPresented: $viewModel.showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "An unknown error occurred.")
        }
    }
}

#Preview {
    ContentView()
}
