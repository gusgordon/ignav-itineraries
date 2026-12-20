# ``IgnavItineraries``

Decode flight search results and display the price, local date and connections for each trip.

## Overview

Use your backend to run a [flight search](https://ignav.com/docs/search) for the traveler. Keep the [API key](https://ignav.com/docs/authentication) there. After checking the HTTP status, pass the response body into a standard JSON decoder.

```swift
import Foundation
import IgnavItineraries

func trips(from data: Data) throws -> [Itinerary] {
    try JSONDecoder().decode(FareSearch.self, from: data).itineraries
}
```

The result uses the same ``Itinerary/legs`` property for a dedicated one-way search, a round trip and a flexible search. Each leg can include a sequence of flights. An empty list of trips means there is no matching itinerary. Handle [API errors](https://ignav.com/docs/errors) separately.

## Topics

### Showing travel times

- <doc:TravelTime>
- <doc:LocalDates>
- <doc:ConnectionRow>
- ``FlightLeg``
- ``FlightSegment``
- ``Connection``

### Reading a quote

- ``FareSearch``
- ``Itinerary``
- ``Fare``
