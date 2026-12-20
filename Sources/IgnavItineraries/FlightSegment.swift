import Foundation

/// A single flight with airport-local display times and optional UTC instants.
public struct FlightSegment: Decodable, Sendable {
  /// Airline code on the ticket.
  public let marketingCarrierCode: String?
  /// Flight number, preserving any leading zeroes.
  public let flightNumber: String?
  /// Operating carrier name for a codeshare, when available.
  public let operatingCarrierName: String?
  /// IATA code for the actual departure airport.
  public let departureAirport: String
  /// Wall time at departure, independent of the device's time zone.
  public let departureTimeLocal: String
  /// IANA zone name of the departure airport, if known.
  public let departureTimezone: String?
  /// UTC departure timestamp, if known.
  public let departureTimeUTC: String?
  /// IATA code for the actual arrival airport.
  public let arrivalAirport: String
  /// Wall time at arrival, independent of the device's time zone.
  public let arrivalTimeLocal: String
  /// IANA zone name of the arrival airport, if known.
  public let arrivalTimezone: String?
  /// UTC arrival timestamp, if known.
  public let arrivalTimeUTC: String?
  /// Flight duration reported in minutes.
  public let durationMinutes: Int

  /// Signed difference in the two local calendar dates, suitable for a +1 or −1 badge.
  ///
  /// This answers which date appears on the arrival board. Use ``durationMinutes``
  /// for the actual flight length.
  public var arrivalDayOffset: Int? {
    let date = Date.ISO8601FormatStyle().year().month().day()
    guard let start = try? date.parse(String(departureTimeLocal.prefix(10))),
      let end = try? date.parse(String(arrivalTimeLocal.prefix(10)))
    else { return nil }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    return calendar.dateComponents([.day], from: start, to: end).day
  }

  private enum CodingKeys: String, CodingKey {
    case marketingCarrierCode = "marketing_carrier_code"
    case flightNumber = "flight_number"
    case operatingCarrierName = "operating_carrier_name"
    case departureAirport = "departure_airport"
    case departureTimeLocal = "departure_time_local"
    case departureTimezone = "departure_timezone"
    case departureTimeUTC = "departure_time_utc"
    case arrivalAirport = "arrival_airport"
    case arrivalTimeLocal = "arrival_time_local"
    case arrivalTimezone = "arrival_timezone"
    case arrivalTimeUTC = "arrival_time_utc"
    case durationMinutes = "duration_minutes"
  }
}

/// A scheduled gap inside a leg. Neither protection nor transfer feasibility can be inferred from the gap.
public struct Connection: Sendable {
  /// The flight into the transfer point.
  public let arriving: FlightSegment
  /// The next flight in the same leg.
  public let departing: FlightSegment

  /// Whether the passenger must change airports between these flights.
  public var changesAirport: Bool {
    arriving.arrivalAirport != departing.departureAirport
  }

  /// Whole minutes between the two UTC instants, including any ground transfer.
  ///
  /// Returns nil if an instant is missing, unreadable or out of order.
  public var elapsedMinutes: Int? {
    guard let start = instant(arriving.arrivalTimeUTC),
      let end = instant(departing.departureTimeUTC), end >= start
    else { return nil }
    return Int(end.timeIntervalSince(start) / 60)
  }

  private func instant(_ value: String?) -> Date? {
    guard let value else { return nil }
    let style = Date.ISO8601FormatStyle(includingFractionalSeconds: value.contains("."))
    return try? style.parse(value)
  }
}
