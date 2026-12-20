# Label a flight that arrives the previous day

Give travelers the local date they need at each airport and a separate elapsed time.

## Overview

A sample flight from Tokyo to Honolulu leaves on November 15 at 00:15 in Tokyo. It lands at 12:35 on November 14 in Honolulu. Both events fall on November 14 in UTC, at 15:15 and 22:35. The flight takes 440 minutes. A calendar date can go backward while the trip moves forward.

Read the [airport-local strings](https://ignav.com/docs/response-format) as displayed at the two airports. Converting both instants to the phone's time zone would change at least one date for this example. The following compact English-language row keeps the full local dates and adds an explicit label when they differ.

```swift
import SwiftUI
import IgnavItineraries

struct FlightTimeRow: View {
    let flight: FlightSegment

    var body: some View {
        let start = flight.departureTimeLocal.replacingOccurrences(of: "T", with: " ")
        let end = flight.arrivalTimeLocal.replacingOccurrences(of: "T", with: " ")
        let minutes = flight.durationMinutes
        VStack(alignment: .leading) {
            Text("Depart \(flight.departureAirport) · \(start)")
            Text("Arrive \(flight.arrivalAirport) · \(end)")
            if let days = flight.arrivalDayOffset, days != 0 {
                let direction = days < 0 ? "earlier" : "later"
                let unit = abs(days) == 1 ? "day" : "days"
                Text("Local date is \(abs(days)) \(unit) \(direction)")
                    .font(.headline)
            }
            Text("\(minutes / 60) h \(minutes % 60) min")
        }
        .accessibilityElement(children: .combine)
    }
}
```

## Check the meanings separately

- ``FlightSegment/arrivalDayOffset`` compares the two local calendar dates. A one-day increase can mean a short hop across midnight.
- ``FlightSegment/durationMinutes`` gives the length of this flight. For a connected itinerary, see <doc:TravelTime>.
- To [export an event](https://ignav.com/docs/solutions/flight-search-apps#calendar-export), use both UTC timestamps. If either is unavailable, leave that event out and tell the traveler.

Even without crossing the international date line, a local arrival clock can read earlier. [Explore an Atlanta–Huntsville example](https://gusgordon.github.io/ignav-itineraries/) in the U.S. schedule study.
