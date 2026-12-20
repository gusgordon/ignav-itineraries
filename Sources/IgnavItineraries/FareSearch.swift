import Foundation

/// A successful search from a server that uses Ignav.
public struct FareSearch: Decodable, Sendable {
  /// The complete trips offered for the search, possibly empty.
  public let itineraries: [Itinerary]
  /// When the service retrieved the results, if known. This is independent of ticket availability.
  public let observedAt: String?

  private enum CodingKeys: String, CodingKey {
    case itineraries
    case observedAt = "observed_at"
  }
}

/// One option for the entire party, with a consistent leg order across search endpoints.
public struct Itinerary: Decodable, Sendable {
  /// Opaque handoff value. Send it back to the same backend only when the traveler selects this trip.
  public let ignavID: String?
  /// The quote for the complete trip, in the selected market.
  public let price: Fare
  /// The requested journeys in travel order. A stay between legs is not a connection.
  public let legs: [FlightLeg]
  /// The cabin requested by the search, when supplied.
  public let cabinClass: String?

  /// Scheduled minutes across all legs, including connections and excluding stays.
  ///
  /// Returns nil for an empty trip or if any leg lacks a usable duration.
  public var travelMinutes: Int? {
    guard !legs.isEmpty else { return nil }
    var total = 0
    for leg in legs {
      guard let minutes = leg.durationMinutes, minutes > 0,
        minutes <= Int.max - total
      else { return nil }
      total += minutes
    }
    return total
  }

  private enum CodingKeys: String, CodingKey {
    case price, legs, outbound, inbound
    case ignavID = "ignav_id"
    case cabinClass = "cabin_class"
  }

  /// Reads either an ordered leg array or the dedicated outbound and inbound fields.
  public init(from decoder: Decoder) throws {
    let data = try decoder.container(keyedBy: CodingKeys.self)
    let id = try data.decodeIfPresent(String.self, forKey: .ignavID)
    ignavID = id?.isEmpty == true ? nil : id
    price = try data.decode(Fare.self, forKey: .price)
    cabinClass = try data.decodeIfPresent(String.self, forKey: .cabinClass)
    if data.contains(.legs) {
      legs = try data.decode([FlightLeg].self, forKey: .legs)
    } else {
      let outbound = try data.decode(FlightLeg.self, forKey: .outbound)
      let inbound = try data.decodeIfPresent(FlightLeg.self, forKey: .inbound)
      legs = [outbound, inbound].compactMap { $0 }
    }
  }
}

/// A party total and the evidence available for it.
public struct Fare: Decodable, Sendable {
  /// The decimal amount returned by the service.
  public let amount: Decimal
  /// Three-letter currency code.
  public let currency: String
  /// Either a verified quote or an unverified estimate.
  public let status: String

  /// Suppresses placeholder zeroes and negative values. Show the status alongside each positive fare.
  public var displayAmount: Decimal? { amount > 0 ? amount : nil }
}

/// One direction of travel, which can have multiple flights.
public struct FlightLeg: Decodable, Sendable {
  /// Localized airline name, when available.
  public let carrier: String?
  /// Elapsed minutes for the leg, including connections, when supplied.
  public let durationMinutes: Int?
  /// Flights in travel order.
  public let segments: [FlightSegment]

  /// Every transfer between adjacent flights within this leg.
  public var connections: [Connection] {
    zip(segments, segments.dropFirst()).map { Connection(arriving: $0, departing: $1) }
  }

  private enum CodingKeys: String, CodingKey {
    case carrier, segments
    case durationMinutes = "duration_minutes"
  }
}
