import SwiftUI

struct CountryListView: View {
    @Bindable var viewModel: CountryListViewModel

    var body: some View {
        NavigationStack {
            Group {
                if case .loading = viewModel.state {
                    initialLoadingView
                } else {
                    mainContentView
                }
            }
            .navigationTitle("Países")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Country.self) { country in
                CountryDetailView(country: country)
            }
        }
        .task {
            await viewModel.loadInitialCountries()
        }
    }

    private var initialLoadingView: some View {
        VStack(spacing: 12) {
            ProgressView()
                .controlSize(.large)
            Text("Loading")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Cargando lista de países")
    }

    private var mainContentView: some View {
        VStack(spacing: 0) {
            searchHeader
            Divider()
            contentBody
        }
    }

    private var searchHeader: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)

                    TextField("Buscar país por nombre", text: $viewModel.searchText)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.search)
                        .onSubmit {
                            viewModel.submitSearch()
                        }
                        .onChange(of: viewModel.searchText) { _, newValue in
                            viewModel.onSearchTextChanged(newValue)
                        }
                        .accessibilityIdentifier("countrySearchTextField")

                    if !viewModel.searchText.isEmpty {
                        Button {
                            viewModel.clearSearch()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Limpiar búsqueda")
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                Button("BUSCAR") {
                    viewModel.submitSearch()
                }
                .font(.subheadline.weight(.semibold))
                .buttonStyle(.borderedProminent)
                .controlSize(.regular)
                .accessibilityIdentifier("searchSubmitButton")
            }

            if viewModel.isSearching {
                ProgressView()
                    .progressViewStyle(.linear)
                    .transition(.opacity)
            }

            if viewModel.dataSourceOrigin == .localFallback {
                HStack(spacing: 6) {
                    Image(systemName: "info.circle")
                    Text("Modo catálogo local (configura tu API key v5 en Secrets.xcconfig para datos en vivo)")
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
    }

    @ViewBuilder
    private var contentBody: some View {
        switch viewModel.state {
        case .loading:
            initialLoadingView

        case .loaded(let countries):
            List(countries) { country in
                NavigationLink(value: country) {
                    CountryRowView(country: country)
                }
            }
            .listStyle(.plain)
            .scrollDismissesKeyboard(.interactively)
            .refreshable {
                await viewModel.refresh()
            }

        case .empty(let query):
            ContentUnavailableView {
                Label("Sin resultados", systemImage: "globe.americas")
            } description: {
                if query.isEmpty {
                    Text("No se encontraron países disponibles.")
                } else {
                    Text("No encontramos países que coincidan con \"\(query)\".")
                }
            } actions: {
                if !query.isEmpty {
                    Button("Ver todos los países") {
                        viewModel.clearSearch()
                    }
                    .buttonStyle(.bordered)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .error(let message):
            ContentUnavailableView {
                Label("No se pudo cargar", systemImage: "exclamationmark.triangle")
            } description: {
                Text(message)
            } actions: {
                Button("Reintentar") {
                    Task {
                        await viewModel.retry()
                    }
                }
                .buttonStyle(.borderedProminent)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
