const { cities, routes } = schedules;
const origin = document.getElementById("origin");
const dest = document.getElementById("destination");
const swap = document.getElementById("swap");
const groups = document.getElementById("groups");
const format = new Intl.NumberFormat("en-US");

function airports(select, airports, preferred) {
  select.replaceChildren();
  for (const code of Object.keys(airports)) {
    select.add(new Option(`${code} · ${cities[code]}`, code));
  }
  if (Object.hasOwn(airports, preferred)) select.value = preferred;
}

function duration(minutes) {
  const hours = Math.floor(minutes / 60);
  const rest = minutes % 60;
  if (!hours) return `${rest} min`;
  return rest ? `${hours} h ${rest} min` : `${hours} h`;
}

function cell(item, title, value) {
  const field = document.createElement("p");
  const label = document.createElement("small");
  label.textContent = title;
  field.append(label, value);
  item.append(field);
}

function display(share = true) {
  const from = origin.value;
  const to = dest.value;
  const rows = routes[from][to];
  const total = rows.reduce((s, row) => s + row[1], 0);
  const matches = rows.find(row => row[0] === 0)?.[1] ?? 0;
  document.getElementById("summary").textContent =
    `${from} → ${to} · ${format.format(total - matches)} of ${format.format(total)} ${total === 1 ? "schedule" : "schedules"} differed`;
  swap.disabled = !Object.hasOwn(routes[to], from);
  swap.title = swap.disabled ? "No return flight in the file" : "Reverse route";
  groups.replaceChildren();
  for (const [gap, n, day, start, end, minutes] of [...rows].sort((a,b) => b[1] - a[1])) {
    const item = document.createElement("li");
    const error = duration(Math.abs(gap));
    const diff = gap === 0 ? "Match" : error + (gap > 0 ? " too long" : " too short");
    cell(item, "Difference", diff);
    cell(item, "Flights", format.format(n));
    cell(item, `Oct ${Number(day)} · local`, `${start} → ${end}`);
    cell(item, "Clock estimate", duration(minutes + gap));
    cell(item, "Scheduled", duration(minutes));
    groups.append(item);
  }
  const hash = `#routes/${from}-${to}`;
  document.getElementById("permalink").hash = hash;
  if (share && location.hash !== hash) history.replaceState(null, "", hash);
}

function selectRoute(from, to, share = true) {
  origin.value = from;
  airports(dest, routes[from], to);
  display(share);
}

function readLink() {
  const pair = /^#routes\/([A-Z]{3})-([A-Z]{3})$/.exec(location.hash);
  if (!pair || !routes[pair[1]]?.[pair[2]]) return;
  selectRoute(pair[1], pair[2]);
  document.getElementById("routes").scrollIntoView();
}

airports(origin, routes, "ATL");
selectRoute("ATL", "HSV", false);
origin.onchange = () => selectRoute(origin.value, dest.value);
dest.onchange = () => display();
swap.onclick = () => selectRoute(dest.value, origin.value);
for (const button of document.querySelectorAll("[data-pair]")) {
  button.onclick = () => selectRoute(...button.dataset.pair.split("-"));
}
document.getElementById("tool").hidden = false;
document.getElementById("no-js").hidden = true;
window.addEventListener("hashchange", readLink);
readLink();
