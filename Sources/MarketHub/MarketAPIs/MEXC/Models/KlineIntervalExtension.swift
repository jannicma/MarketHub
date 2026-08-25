extension KlineInterval {
    var mexcInterval: String {
       switch self {
       case .min1:
           return "Min1"
       case .min5:
           return "Min5"
       case .min15:
           return "Min15"
       case .min30:
           return "Min30"
       case .min60:
           return "Min60"
       case .hour4:
           return "Hour4"
       case .hour8:
           return "Hour8"
       case .day1:
           return "Day1"
       case .week1:
           return "Week1"
       }
    }
}
