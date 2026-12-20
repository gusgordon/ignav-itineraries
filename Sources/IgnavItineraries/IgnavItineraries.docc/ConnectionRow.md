# Show an airport change in SwiftUI

Help a traveler distinguish an ordinary layover from a change of airports.

## Overview

Inspect each leg separately. Adjacent segments inside a leg form a connection. A gap between the last flight of one leg and the first flight of the next could be an entire holiday.

```swift
import SwiftUI
import IgnavItineraries

struct ConnectionRow: View {
    let stop: Connection

    var body: some View {
        VStack(alignment: .leading) {
            if stop.changesAirport {
                Label("Change airports", systemImage: "arrow.left.arrow.right")
                    .font(.headline)
                Text("\(stop.arriving.arrivalAirport) → \(stop.departing.departureAirport)")
            } else {
                Text("Layover at \(stop.arriving.arrivalAirport)")
            }
            if let minutes = stop.elapsedMinutes {
                Text("\(minutes / 60) h \(minutes % 60) min between flights")
            } else {
                Text("Transfer time unavailable")
            }
        }
        .accessibilityElement(children: .combine)
    }
}
```

With an arrival at London Heathrow at 09:20 UTC and a departure from Gatwick at 14:05 UTC the row shows **Change airports**, **LHR → LGW** and **4 h 45 min between flights**. That interval includes the time needed to leave one airport and reach the other. It gives no assurance about baggage transfer or a protected connection.

## When the clock changes

In Chicago on November 7, 2027, the clock repeats the 1 a.m. hour. A flight arriving at 01:50 before the change and a flight departing at 01:20 after it are 30 minutes apart. The corresponding UTC times are 06:50 and 07:20. If either UTC value is missing, keep the unknown state visible. The [segment time fields](https://ignav.com/docs/response-format) explain when this happens.

## When a traveler selects the trip

At selection time, send the opaque ID back to your backend. Review the latest itinerary and prices, especially if the booking lookup returned several purchases. Follow the [production checklist](https://ignav.com/docs/production-checklist) to keep view refreshes from repeating a paid search.
