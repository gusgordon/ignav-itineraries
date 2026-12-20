import Foundation
import IgnavItineraries
import Testing

private func load(_ file: String) throws -> String {
  let url = try #require(
    Bundle.module.url(forResource: file, withExtension: "json", subdirectory: "Fixtures"))
  return try String(contentsOf: url, encoding: .utf8)
}

private func decode(_ json: String) throws -> FareSearch {
  try JSONDecoder().decode(FareSearch.self, from: Data(json.utf8))
}

@Test func handlesTransfersButSkipsStaysBetweenLegs() throws {
  let result = try decode(load("multi-city"))
  let trip = try #require(result.itineraries.first)
  #expect(trip.ignavID == "sample-offer")
  #expect(trip.travelMinutes == 560 + 285 + 70 + 440)
  #expect(trip.price.displayAmount == Decimal(string: "1258.95"))
  #expect(trip.legs.map(\.connections.count) == [1, 0])
  let connection = try #require(trip.legs.first?.connections.first)
  #expect(connection.arriving.flightNumber == "007")
  #expect(connection.arriving.arrivalAirport == "LHR")
  #expect(connection.departing.departureAirport == "LGW")
  #expect(connection.changesAirport)
  #expect(connection.elapsedMinutes == 285)
  #expect(trip.legs.flatMap(\.segments).map(\.arrivalDayOffset) == [1, 0, -1])
}

@Test func dedicatedSearchesKeepLegOrderAndPriceStatus() throws {
  let json = try load("round-trip")
  let trip = try #require(decode(json).itineraries.first)
  #expect(trip.legs.compactMap { $0.segments.first?.departureAirport } == ["SFO", "JFK"])
  #expect(trip.legs.allSatisfy { $0.connections.isEmpty })
  #expect(trip.travelMinutes == 305 + 370)
  #expect(trip.price.status == "unverified")
  #expect(trip.price.displayAmount == Decimal(string: "419.60"))
  let oneWay =
    #"{"itineraries":[{"outbound":{"segments":[]},"price":{"amount":0,"currency":"USD","status":"unverified"},"ignav_id":""}],"observed_at":null}"#
  let option = try #require(decode(oneWay).itineraries.first)
  #expect(option.legs.count == 1)
  #expect(option.ignavID == nil)
  #expect(option.travelMinutes == nil)
  #expect(option.price.displayAmount == nil)
}

@Test(arguments: ["null", "0", "-1", String(Int.max)])
func skipsTotalsWithAnInvalidOrMissingDuration(_ duration: String) throws {
  let json = try load("multi-city").replacingOccurrences(
    of: #""duration_minutes": 915"#, with: "\"duration_minutes\": \(duration)")
  let trip = try #require(decode(json).itineraries.first)
  #expect(trip.travelMinutes == nil)
}

@Test func emptyAndMalformedSearchesAreDifferent() throws {
  let empty = try decode(#"{"itineraries":[],"observed_at":null}"#)
  #expect(empty.itineraries.isEmpty)
  #expect(throws: DecodingError.self) { try decode(#"{"message":"no response"}"#) }
}

@Test func repeatedHourUsesAbsoluteInstants() throws {
  // At the end of daylight saving time, 01:20 can be later than 01:50.
  let leg = """
    {"segments":[
      {"departure_airport":"BOS","arrival_airport":"ORD","duration_minutes":170,
       "departure_time_local":"2027-11-07T00:00:00","arrival_time_local":"2027-11-07T01:50:00",
       "arrival_time_utc":"2027-11-07T06:50:00.000Z"},
      {"departure_airport":"ORD","arrival_airport":"SFO","duration_minutes":280,
       "departure_time_local":"2027-11-07T01:20:00","arrival_time_local":"2027-11-07T04:00:00",
       "departure_time_utc":"2027-11-07T07:20:00+00:00"}
    ]}
    """
  let decoded = try JSONDecoder().decode(FlightLeg.self, from: Data(leg.utf8))
  let gap = try #require(decoded.connections.first)
  #expect(!gap.changesAirport)
  #expect(gap.elapsedMinutes == 30)
}

@Test(arguments: ["null", #""2027-11-07T09:00:00Z""#, #""unknown""#])
func doesNotGuessAnElapsedTime(with timestamp: String) throws {
  let json = try load("multi-city").replacingOccurrences(
    of: #""2027-11-07T14:05:00Z""#, with: timestamp)
  let response = try decode(json)
  let gap = try #require(response.itineraries.first?.legs.first?.connections.first)
  #expect(gap.elapsedMinutes == nil)
  #expect(gap.changesAirport)
}
