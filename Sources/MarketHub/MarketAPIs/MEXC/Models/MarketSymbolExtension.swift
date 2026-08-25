extension MarketSymbol {
    var mexcSymbol: String {
        switch self {
        case .btcUSDC:
            return "BTC_USDC"
        case .ethUSDC:
            return "ETH_USDC"
        case .solUSDC:
            return "SOL_USDC"
        case .bnbUSDC:
            return "BNB_USDC"
        case .xrpUSDC:
            return "XRP_USDC"
        case .adaUSDC:
            return "ADA_USDC"
        }
    }
}
