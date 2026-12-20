# Sort a trip by total travel time

Compare choices that cover the same journeys, including transfers within each leg and excluding the days between them.

## Overview

An [open-jaw search](https://ignav.com/docs/search) might pair a flight to Paris with a return from Tokyo. Subtracting the first departure from the final arrival would charge every hour of the holiday to the flight. Adding up flight segments would miss connections. Use the elapsed minutes for each requested leg.

For example, the [sample itinerary](https://github.com/gusgordon/ignav-itineraries/blob/main/Tests/IgnavItinerariesTests/Fixtures/multi-city.json) has a 560-minute flight to London, a 285-minute transfer and a 70-minute flight to Paris. That adds up to a 915-minute first leg. The later Tokyo–Honolulu leg takes 440 minutes. ``Itinerary/travelMinutes`` gives 1,355 minutes, or 22 hours and 35 minutes.

## Keep unknown totals visible

Sort once in the view model after a successful response. When a leg has a missing or unusable duration the total is unknown. Keep those options at the end. For ties, preserve the original order.

```swift
import IgnavItineraries

func fastestFirst(_ options: [Itinerary]) -> [Itinerary] {
    options.map { (trip: $0, time: $0.travelMinutes) }
        .sorted { left, right in
            switch (left.time, right.time) {
            case let (a?, b?): a < b
            case (_?, nil): true
            case (nil, _): false
            }
        }
        .map(\.trip)
}
```

A dedicated [round trip](https://ignav.com/docs/round-trip) also has two legs. An outbound of 305 minutes and return of 370 minutes total 675 minutes, regardless of the return date.

## Let the traveler inspect the transfer

Two options with the same total can have very different connections. Use <doc:ConnectionRow> for each gap and show airport changes. Keep the quote and selected ID on the same option when rearranging rows. To get current [booking links](https://ignav.com/docs/booking-links), send the selected ID to the server when the traveler chooses the trip.
