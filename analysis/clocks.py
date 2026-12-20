"""Build the route explorer and CSV from the October 2026 BTS reporting carrier file."""

import csv
import hashlib
import io
import json
import sys
import zipfile
from collections import Counter, defaultdict
from pathlib import Path

SHA256 = "7f876bd9087b402e9cb16cc9d91cca9a87f5b9f521ca60631512342e043b8b7a"
OUTPUT = Path(__file__).resolve().parents[1] / "docs"


def clock(hhmm):
    hour, minute = divmod(int(hhmm), 100)
    assert 0 <= hour < 24 and 0 <= minute < 60
    return 60 * hour + minute


def label(minutes):
    hour, minute = divmod(minutes, 60)
    return f"{hour:02}:{minute:02}"


def collect(archive):
    assert hashlib.sha256(archive.read_bytes()).hexdigest() == SHA256
    cities, examples = {}, {}
    counts = defaultdict(Counter)
    with zipfile.ZipFile(archive) as source:
        (name,) = [name for name in source.namelist() if name.endswith(".csv")]
        with source.open(name) as data:
            for row in csv.DictReader(io.TextIOWrapper(data, "utf-8-sig", newline="")):
                date = row["FlightDate"]
                assert date.startswith("2026-10-") and float(row["Flights"]) == 1
                for side in ("Origin", "Dest"):
                    city = row[f"{side}CityName"]
                    assert cities.setdefault(row[side], city) == city
                dep, arr = clock(row["CRSDepTime"]), clock(row["CRSArrTime"])
                minutes = float(row["CRSElapsedTime"])
                assert minutes.is_integer() and 0 < minutes < 1440
                duration = int(minutes)
                gap = (arr - dep) % 1440 - duration
                key = row["Origin"], row["Dest"], gap
                group = counts[key]
                group["scheduled"] += 1
                group["completed"] += not (
                    float(row["Cancelled"]) or float(row["Diverted"])
                )
                group["earlier"] += arr < dep
                group["equal"] += arr == dep
                sample = date, dep, arr, duration
                examples[key] = min(sample, examples.get(key, sample))
    return cities, counts, examples


def publish(cities, counts, examples):
    assert sum(g["scheduled"] for g in counts.values()) == 623037
    assert sum(g["completed"] for g in counts.values()) == 618874
    routes = defaultdict(dict)
    with (OUTPUT / "clock-differences.csv").open(
        "w", newline="", encoding="utf-8"
    ) as f:
        writer = csv.writer(f, lineterminator="\n")
        writer.writerow(
            [
                "origin",
                "destination",
                "difference_minutes",
                "scheduled",
                "completed",
                "earlier_clock",
                "equal_clock",
                "example_flight_date",
                "example_departure_local",
                "example_arrival_local",
                "example_duration_minutes",
            ]
        )
        for (origin, dest, gap), group in sorted(counts.items()):
            date, dep, arr, duration = examples[origin, dest, gap]
            writer.writerow(
                [
                    origin,
                    dest,
                    gap,
                    group["scheduled"],
                    group["completed"],
                    group["earlier"],
                    group["equal"],
                    date,
                    label(dep),
                    label(arr),
                    duration,
                ]
            )
            # Keep the explorer usable from a local copy without a server.
            routes[origin].setdefault(dest, []).append(
                [gap, group["scheduled"], date[-2:], label(dep), label(arr), duration]
            )
    payload = json.dumps(
        {"cities": cities, "routes": routes}, sort_keys=True, separators=(",", ":")
    )
    (OUTPUT / "routes.js").write_text(
        f"const schedules = {payload};\n", encoding="utf-8"
    )
    print(len(cities), "airports,", sum(map(len, routes.values())), "directions")
    for field in ("scheduled", "completed"):
        n = sum(group[field] for (*_, gap), group in counts.items() if gap)
        print(f"{n:,} {field} flights with a difference")


if __name__ == "__main__":
    publish(*collect(Path(sys.argv[1])))
