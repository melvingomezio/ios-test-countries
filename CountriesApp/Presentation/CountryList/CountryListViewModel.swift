import Foundation
import Observation

@MainActor
@Observable
final class CountryListViewModel {
    enum ViewState: Equatable {
        case loading
        case loaded([Country])
        case empty(query: String)
        case error(String)
    }

    private(set) var state: ViewState = .loading
    private(set) var isSearching: Bool = false
    private(set) var dataSourceOrigin: DataSourceOrigin?
    var searchText: String = ""

    private let fetchCountriesUseCase: FetchCountriesUseCaseProtocol
    private let searchCountriesUseCase: SearchCountriesUseCaseProtocol
    private let debounceDuration: Duration

    private var hasLoadedInitially = false
    private var searchTask: Task<Void, Never>?

    init(
        fetchCountriesUseCase: FetchCountriesUseCaseProtocol,
        searchCountriesUseCase: SearchCountriesUseCaseProtocol,
        debounceDuration: Duration = .milliseconds(350)
    ) {
        self.fetchCountriesUseCase = fetchCountriesUseCase
        self.searchCountriesUseCase = searchCountriesUseCase
        self.debounceDuration = debounceDuration
    }

    func loadInitialCountries() async {
        guard !hasLoadedInitially else { return }
        hasLoadedInitially = true
        await fetchAll(forceRefresh: false, showFullScreenLoading: true)
    }

    func retry() async {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            await fetchAll(forceRefresh: true, showFullScreenLoading: true)
        } else {
            await performSearch(query: trimmed)
        }
    }

    func refresh() async {
        searchTask?.cancel()
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            await fetchAll(forceRefresh: true, showFullScreenLoading: false)
        } else {
            await performSearch(query: trimmed)
        }
    }

    func onSearchTextChanged(_ newValue: String) {
        searchTask?.cancel()

        let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            searchTask = Task { [weak self] in
                guard let self else { return }
                await self.fetchAll(forceRefresh: false, showFullScreenLoading: false)
            }
            return
        }

        searchTask = Task { [weak self] in
            guard let self else { return }
            do {
                try await Task.sleep(for: self.debounceDuration)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            await self.performSearch(query: trimmed)
        }
    }

    func submitSearch() {
        searchTask?.cancel()
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        searchTask = Task { [weak self] in
            guard let self else { return }
            if trimmed.isEmpty {
                await self.fetchAll(forceRefresh: false, showFullScreenLoading: false)
            } else {
                await self.performSearch(query: trimmed)
            }
        }
    }

    func clearSearch() {
        searchText = ""
        onSearchTextChanged("")
    }

    private func fetchAll(forceRefresh: Bool, showFullScreenLoading: Bool) async {
        if showFullScreenLoading {
            state = .loading
        } else {
            isSearching = true
        }
        defer { isSearching = false }

        do {
            let result = try await fetchCountriesUseCase.execute(forceRefresh: forceRefresh)
            guard !Task.isCancelled else { return }
            dataSourceOrigin = result.origin
            state = result.countries.isEmpty ? .empty(query: "") : .loaded(result.countries)
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled else { return }
            state = .error(error.localizedDescription)
        }
    }

    private func performSearch(query: String) async {
        isSearching = true
        defer { isSearching = false }

        do {
            let result = try await searchCountriesUseCase.execute(query: query)
            guard !Task.isCancelled else { return }
            dataSourceOrigin = result.origin
            state = result.countries.isEmpty ? .empty(query: query) : .loaded(result.countries)
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled else { return }
            state = .error(error.localizedDescription)
        }
    }
}
