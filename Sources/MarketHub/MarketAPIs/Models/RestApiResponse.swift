public struct RestApiResponse<Payload: Decodable>: Decodable {
    public let success: Bool
    public let code: Int?
    public let message: String?
    public let data: Payload?
}
