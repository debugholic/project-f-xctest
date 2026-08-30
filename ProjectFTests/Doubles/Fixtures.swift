import Foundation
@testable import ProjectF

enum Fixtures {

  static func airport(
    city: String? = "Seoul",
    code: String? = "ICN",
    country: String? = "South Korea"
  ) -> Airport {
    Airport(city: city, code: code, country: country)
  }

  static func movement(
    airport: Airport = Fixtures.airport(),
    date: Date = Fixtures.date,
    time: String? = "09:00"
  ) -> Movement {
    Movement(
      airport: airport,
      scheduledTime: ScheduledTime(date: date, time: time)
    )
  }

  static let date = Date(timeIntervalSince1970: 1_700_000_000)

  static func flightLeg(
    airline: String? = "Korean Air",
    arrival: Movement = Fixtures.movement(
      airport: Fixtures.airport(city: "Tokyo", code: "NRT", country: "Japan"),
      time: "11:30"
    ),
    departure: Movement = Fixtures.movement(),
    flightNumber: String = "KE705"
  ) -> FlightLeg {
    FlightLeg(
      airline: airline,
      arrival: arrival,
      departure: departure,
      flightNumber: flightNumber
    )
  }
}
