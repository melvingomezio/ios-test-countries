import SwiftUI

@main
struct CountriesApp: App {
    private let viewModel: CountryListViewModel

    init() {
        let configuration = AppConfiguration.load()
        let httpClient = URLSessionHTTPClient()
        let localDataSource = BundleLocalCountryDataSource()
        let repository = CountryRepository(
            httpClient: httpClient,
            localDataSource: localDataSource,
            baseURL: configuration.baseURL,
            apiKey: configuration.apiKey
        )
        let fetchUseCase = FetchCountriesUseCase(repository: repository)
        let searchUseCase = SearchCountriesUseCase(repository: repository)

        self.viewModel = CountryListViewModel(
            fetchCountriesUseCase: fetchUseCase,
            searchCountriesUseCase: searchUseCase
        )
    }

    var body: some Scene {
        WindowGroup {
            CountryListView(viewModel: viewModel)
        }
    }
}
