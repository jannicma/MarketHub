public enum MarketSymbol: String, CaseIterable, Codable, Sendable, CustomStringConvertible {
    case btcUSDC = "BTCUSDC"
    case ethUSDC = "ETHUSDC"
    case solUSDC = "SOLUSDC"
    case bnbUSDC = "BNBUSDC"
    case xrpUSDC = "XRPUSDC"
    case adaUSDC = "ADAUSDC"

    public var description: String { rawValue }
}
