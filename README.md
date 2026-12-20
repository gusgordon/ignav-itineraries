# Ignav Itineraries for Swift

Show flight times, airport changes and trip prices in a [flight search app](https://ignav.com/docs/solutions/flight-search-apps). This Swift package decodes the [Ignav response format](https://ignav.com/docs/response-format) on the device. It has no dependencies and makes no network requests.

A flight leaving Tokyo at 00:15 on November 15 can land in Honolulu at 12:35 on **November 14**. That is a 440-minute flight with an arrival date badge of −1. The package keeps those two facts separate.

How often would local clock subtraction get it wrong? [Try a route](https://gusgordon.github.io/ignav-itineraries/) in the study of 623,037 U.S. flight schedules or [reproduce the counts](analysis/).

## Add the package

In Xcode, choose **File → Add Package Dependencies** and paste `https://github.com/gusgordon/ignav-itineraries.git`. Select the **IgnavItineraries** library. For a Swift 6 package manifest, add `.package(url: "https://github.com/gusgordon/ignav-itineraries.git", from: "0.2.0")` and the target dependency `.product(name: "IgnavItineraries", package: "ignav-itineraries")`.

## Try a connection offline

Download [multi-city.json](Tests/IgnavItinerariesTests/Fixtures/multi-city.json) and supply its contents as `Data`. This synthetic example includes a London transfer and a later flight across the date line. No key is needed.

```swift
import Foundation
import IgnavItineraries

func airportChanges(in data: Data) throws -> [String] {
    let search = try JSONDecoder().decode(FareSearch.self, from: data)
    guard let trip = search.itineraries.first else { return [] }
    return trip.legs.flatMap(\.connections).filter(\.changesAirport).map { stop in
        let window = stop.elapsedMinutes.map { "\($0) min" } ?? "time unknown"
        return "\(stop.arriving.arrivalAirport) → \(stop.departing.departureAirport) · \(window)"
    }
}
```

The result is `["LHR → LGW · 285 min"]`. The window includes the ground transfer. Travelers must check how long it takes to change airports. The days between Paris and Tokyo are a stay between legs, so the code reports only one connection.

| On the screen | Swift value | Display rule |
| --- | --- | --- |
| Flight time | `segment.departureTimeLocal` | Preserve the time at the airport even if the phone is in another zone. |
| Arrival date badge | `segment.arrivalDayOffset` | Show nonzero signed days. Keep the full local dates available. |
| Total travel time | `trip.travelMinutes` | Includes transfers within a leg and excludes stays. Keep unknown totals out of the fastest-trip label. |
| Layover | `leg.connections` | An unknown UTC timestamp means an unknown interval. |
| Price | `trip.price.displayAmount` | Show the currency and status. A positive unverified amount is an estimate for the entire party. |
| Select | `trip.ignavID` | Skip ID-based booking lookup if the ID is missing. |

The first leg takes 915 minutes including the transfer. The last takes 440. The trip total is 1,355 minutes (22 h 35 min). See how to [sort the results](Sources/IgnavItineraries/IgnavItineraries.docc/TravelTime.md), [show airport changes](Sources/IgnavItineraries/IgnavItineraries.docc/ConnectionRow.md) and [label a previous-day arrival](Sources/IgnavItineraries/IgnavItineraries.docc/LocalDates.md).

## Connect your backend

1. Run the [server quickstart](https://ignav.com/docs/quickstart). Keep your API key on the server. Trigger a search when a user submits the form.
2. Return the successful response body from a [flexible search](https://ignav.com/docs/search), one-way search or round trip. Handle non-success HTTP responses before decoding. An empty list is a successful search with no matching results.
3. Send the selected ID to your server for [booking links](https://ignav.com/docs/booking-links) under the same account. Compare the returned itinerary again before showing purchase options. Prices can change. The traveler pays on the seller’s site.

## Run the tests

Run `swift test` with Swift 6 and Swift Testing. The fixtures use invented flights and fares. Tests cover airport changes, a repeated hour during a daylight saving transition, missing UTC times, arrival dates across the date line, dedicated round trips, empty searches and placeholder prices.

[MIT license](LICENSE)
