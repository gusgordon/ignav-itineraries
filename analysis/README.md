# Calculating flight duration from two local clocks

[Explore 5,840 airport pairs](https://gusgordon.github.io/ignav-itineraries/) · [Download the grouped CSV](https://gusgordon.github.io/ignav-itineraries/clock-differences.csv)

An October 1 schedule from Atlanta to Huntsville shows 08:05 to 08:01. Count forward on the clock and you get 23 h 56 min. The airline scheduled 56 minutes. Both airports were on the same calendar day, one hour apart.

We tested a common shortcut for displaying a flight using the departure and arrival times alone. Convert each local time to minutes after midnight, subtract departure from arrival, then add 1,440 only if the result is negative. Compare this estimate with the scheduled elapsed minutes. This ignores offsets **and** calendar dates.

## Verify the counts

Run this at the repository root with Python 3.11 or later. The only input is the published [CSV](../docs/clock-differences.csv).

```python
import csv
from collections import Counter

with open("docs/clock-differences.csv", newline="", encoding="utf-8") as f:
    rows = list(csv.DictReader(f))

for field in ("scheduled", "completed"):
    counts = Counter()
    for r in rows:
        counts[int(r["difference_minutes"])] += int(r[field])
    print(field, counts.total() - counts[0], "of", counts.total())

routes = Counter((r["origin"], r["destination"]) for r in rows)
assert len(routes) == 5840
assert sum(n > 1 for n in routes.values()) == 136
assert sum(int(r["equal_clock"]) for r in rows) == 145
assert sum(int(r["scheduled"]) for r in rows if int(r["difference_minutes"]) == 1380) == 484
```

| Population | Different | Total | Share |
| --- | ---: | ---: | ---: |
| All scheduled flights | 311,699 | 623,037 | 50.03% |
| Excluding cancellations and diversions | 309,763 | 618,874 | 50.05% |

We count each reported flight once. Busy routes contribute more observations. Both rows compare planned times. When calculating a percentage for an airport or route, divide the sum of differing flights by the sum of all flights in the same subset.

Each CSV row groups a direction and a signed difference in minutes, calculated as the estimate minus `CRSElapsedTime`. A negative value means an underestimate. `earlier_clock` and `equal_clock` are counts within `scheduled`. The four `example_` fields describe the first schedule in the group ordered by flight date, local departure time, local arrival time and elapsed minutes. Only the departure date is given. The example may have been canceled or diverted.

Six differences were uneven numbers of minutes (−27, +10, +19, +70, +116, +131). We kept all six. This test measures agreement with the reporting file. It cannot establish why a particular record differs. It also cannot measure airborne time, actual gate times or delays.

## Rebuild from source

Download the [U.S. Bureau of Transportation Statistics reporting carrier ZIP](https://www.transtats.bts.gov/PREZIP/On_Time_Reporting_Carrier_On_Time_Performance_1987_present_2026_10.zip). Pass the path to the original ZIP to the script.

```sh
uv run --no-project python analysis/clocks.py On_Time_Reporting_Carrier_On_Time_Performance_1987_present_2026_10.zip
```

The script checks the file's SHA-256 and recreates `docs/clock-differences.csv` and `docs/routes.js` using only the standard library. Open `docs/index.html` in a browser to run the explorer locally. The [field definitions](https://www.transtats.bts.gov/Fields.asp?gnoyr_VQ=FGJ) describe `CRSDepTime` and `CRSArrTime` as airport-local times. The [monthly totals](https://www.transtats.bts.gov/HomeDrillChart_Month.asp?URL_SelectYear=2026&URL_SelectMonth=10&URL_Time=1) include 2,985 cancellations and 1,178 diversions.

## Apply this in a flight app

Keep full local dates for display. For a single flight in [Ignav's response format](https://ignav.com/docs/response-format), read `duration_minutes` on the segment. For a connected journey, read it on the leg to include the transfer once. When comparing an [open-jaw search](https://ignav.com/docs/search), sum the requested legs and exclude the stay between them. See the [Swift implementation](../Sources/IgnavItineraries/FareSearch.swift) and [tests](../Tests/IgnavItinerariesTests/ItineraryTests.swift).

The U.S. government file is the sole source for this study. No Ignav API access is required to reproduce it.
