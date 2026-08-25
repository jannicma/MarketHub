enum RestApiError: Error {
    case invalidURL
    case invalidResponse
    case httpStatus(Int)
    case api(code: Int?, message: String?)
    case missingData
}
