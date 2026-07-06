import SwiftUI

struct CarListView: View {
    @State private var cars: [CarSummary] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var searchText = ""
    @State private var loadingMessage: String?

    private let api = APIClient()

    private var filteredCars: [CarSummary] {
        guard !searchText.isEmpty else { return cars }
        let query = searchText.lowercased()
        return cars.filter {
            $0.displayTitle.lowercased().contains(query) || $0.brand.lowercased().contains(query)
        }
    }

    var body: some View {
        ZStack {
            Group {
                if let errorMessage, cars.isEmpty && !isLoading {
                    ErrorStateView(message: errorMessage) {
                        Task { await load() }
                    }
                } else {
                    ScrollView {
                        LazyVStack(spacing: 14) {
                            ForEach(filteredCars) { car in
                                NavigationLink(value: car) {
                                    CarCatalogCardView(car: car, layout: .list)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppTheme.pageBackground)
            .searchable(text: $searchText, prompt: "Marka veya model ara")
            .task { await load() }
            .refreshable { await load() }

            if let loadingMessage {
                PageLoadingOverlay(message: loadingMessage)
            }
        }
    }

    @MainActor
    private func load() async {
        isLoading = cars.isEmpty
        errorMessage = nil
        if isLoading { loadingMessage = "Araçlar yükleniyor…" }
        defer {
            loadingMessage = nil
            isLoading = false
        }

        do {
            cars = try await api.fetchCars()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
