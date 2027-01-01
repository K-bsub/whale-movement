// The interactive parts of the Methods page: speed limit, move persistence, area rule and sensitivity check.
// R/40_methods_page.R makes the data file website/map/methods.json. The land comes from land_blue.json.
{
  const byId = (id) => document.getElementById(id);
  const readJson = async (name) => {
    const answer = await fetch("website/map/" + name + ".json");
    if (!answer.ok) throw new Error(name + " " + answer.status);
    return answer.json();
  };
  const number = (n) => n.toLocaleString("en-US");

  // The files load only once, when the reader comes near the first part that needs them
  const cdn = "https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/";
  const addFile = (tag, values) => new Promise((done, fail) => {
    document.head.append(Object.assign(document.createElement(tag), values, { crossOrigin: "anonymous", onload: done, onerror: fail }));
  });
  const once = (load) => { let result; return () => (result ??= load()); };
  const getData = once(() => readJson("methods"));
  const getMap = once(() => Promise.all([
    readJson("land_blue"),
    addFile("link", { rel: "stylesheet", href: cdn + "leaflet.min.css", integrity: "sha512-h9FcoyWjHcOcmEVkxOfTLnmZFWIH0iZhZT1H2TbOq55xssQGEJHEaIm+PgoUaZbRvQTNTluNOEfb1ZRy6D3BOw==" }),
    addFile("script", { src: cdn + "leaflet.min.js", integrity: "sha512-puJW3E/qXDqYp9IfhAI54BJEaWIfloJ7JWs7OeD5i6ruC9JZL1gERT1wjtwXFlh7CjE7ZJ+/vcRZRkIYIb6p4g==" }),
  ]));
  const whenNear = (box, start) => {
    const watch = new IntersectionObserver((seen) => {
      if (!seen.some((s) => s.isIntersecting)) return;
      watch.disconnect();
      start(box).catch((e) => {
        console.error(e);
        box.querySelector(".tool-text").textContent = "This part could not load. Load the page again to try once more.";
      });
    }, { rootMargin: "600px" });
    watch.observe(box);
  };

  // A map with land. Longitudes go from 0 to 360.
  function makeMap(box, land, view) {
    // On a touch screen, one finger moves the page and two fingers move the map
    const touch = matchMedia("(pointer: coarse)").matches;
    const map = L.map(box, { preferCanvas: true, dragging: !touch, scrollWheelZoom: false, minZoom: 2, maxZoom: 9, zoomSnap: 0.25, zoomDelta: 1 });
    map.fitBounds(view);
    map.setMaxBounds(L.latLngBounds(view).pad(0.8));
    map.attributionControl.setPrefix(false).addAttribution('<a href="https://leafletjs.com">Leaflet</a> | Land: Natural Earth');
    map.createPane("land").style.zIndex = 200;
    L.polygon(land, { pane: "land", renderer: L.canvas({ pane: "land", padding: 0.5 }), interactive: false, color: "#8ba0ae", weight: 1, fillColor: "#c5d3dc", fillOpacity: 1 }).addTo(map);
    // The mouse wheel moves the page until the reader selects the map
    map.on("click", () => { if (!touch) map.scrollWheelZoom.enable(); });
    map.on("mouseout", () => map.scrollWheelZoom.disable());
    return map;
  }
  const east = (lon) => (lon < 0 ? lon + 360 : lon);

  // ---- Speed limit ----

  whenNear(byId("speed-tool"), async (box) => {
    const [data, [land]] = await Promise.all([getData(), getMap()]);
    const control = byId("speed"), text = box.querySelector(".tool-text");
    const points = data.whale.lon.map((lon, i) => [data.whale.lat[i], east(lon)]);
    const map = makeMap(box.querySelector(".method-map"), land, L.latLngBounds(points).pad(0.06));
    const paint = L.canvas({ padding: 0.5 });
    const line = L.polyline([], { renderer: paint, color: "#8fb0ca", weight: 1.2, interactive: false }).addTo(map);
    const dots = points.map((p) => L.circleMarker(p, { renderer: paint, color: "#113c65", weight: 1, fillOpacity: 1, interactive: false }).addTo(map));
    const show = () => {
      const s = data.speed[control.value], removed = new Set(s.removed);
      byId("speed-value").textContent = s.limit + " km/h";
      control.setAttribute("aria-valuetext", s.limit + " km/h");
      line.setLatLngs(points.filter((_, i) => !removed.has(i)));
      dots.forEach((dot, i) => {
        dot.setStyle({ fillColor: removed.has(i) ? "#ff86cf" : "#eef5fa" }).setRadius(removed.has(i) ? 5 : 4);
        if (removed.has(i)) dot.bringToFront();
      });
      text.textContent = `With a limit of ${s.limit} km/h, ${removed.size} of ${points.length} locations of this whale are removed. `
        + `For all 143 blue whales, ${number(s.all)} of ${number(data.checked)} locations are removed (${s.percent}%).`
        + (s.limit === 15 ? " This is the limit of the project." : "");
    };
    control.addEventListener("input", show);
    show();
  });

  // ---- Move persistence ----

  {
    const control = byId("persistence"), plot = byId("persistence-plot"), text = byId("persistence-tool").querySelector(".tool-text");
    const steps = 60, width = 800, height = 420;
    let noise;
    // Random numbers with a normal distribution
    const normal = () => Math.sqrt(-2 * Math.log(1 - Math.random())) * Math.cos(2 * Math.PI * Math.random());
    const simulate = (g) => {
      let move = noise[0], x = 0, y = 0;
      const moves = [move];
      for (let i = 1; i < steps; i++) moves.push(move = [g * move[0] + noise[i][0], g * move[1] + noise[i][1]]);
      const length = moves.reduce((sum, m) => sum + Math.hypot(...m), 0);
      return { points: [[0, 0], ...moves.map((m) => [(x += m[0] / length), (y += m[1] / length)])], direct: Math.hypot(x, y) };
    };
    const show = () => {
      const g = Number(control.value), { points, direct } = simulate(g);
      const xs = points.map((p) => p[0]), ys = points.map((p) => p[1]);
      const mid = (v) => (Math.min(...v) + Math.max(...v)) / 2, range = (v) => Math.max(...v) - Math.min(...v);
      // The scale is the same for most tracks. A very long track becomes smaller so that it fits.
      const scale = Math.min(1000, (width - 60) / range(xs), (height - 60) / range(ys));
      const at = points.map((p) => [width / 2 + (p[0] - mid(xs)) * scale, height / 2 + (p[1] - mid(ys)) * scale].map((v) => v.toFixed(1)));
      const end = at[steps];
      plot.innerHTML = `<polyline points="${at.map((p) => p.join(",")).join(" ")}" fill="none" stroke="#8fb0ca" stroke-width="2"/>`
        + at.slice(1).map((p) => `<circle cx="${p[0]}" cy="${p[1]}" r="5" fill="#fdf6b2" stroke="#113c65"/>`).join("")
        + `<circle cx="${at[0][0]}" cy="${at[0][1]}" r="8" fill="#113c65" stroke="#ffffff" stroke-width="3"/>`
        + `<circle cx="${end[0]}" cy="${end[1]}" r="8" fill="#ffffff"/>`;
      byId("persistence-value").textContent = g.toFixed(2);
      text.textContent = `The direct distance from the start (ring) to the end (white dot) is ${Math.round(100 * direct)}% of the length of the track. `
        + (g < 0.35 ? "The simulated whale turns often and stays in a small area." : g < 0.7 ? "The simulated whale turns, but it also continues for some steps." : "The simulated whale keeps its direction for many steps.");
    };
    const renew = () => { noise = Array.from({ length: steps }, () => [normal(), normal()]); show(); };
    control.addEventListener("input", show);
    byId("new-track").addEventListener("click", renew);
    renew();
  }

  // ---- Area rule ----

  const ruleNames = {
    "Main result": ["Rule of the project", 32, "July to October", "October to December"],
    "Limits 5 degrees north": ["Limit 5 degrees north", 37, "July to October", "October to December"],
    "Limits 5 degrees south": ["Limit 5 degrees south", 27, "July to October", "October to December"],
    "Months 1 month earlier": ["Months 1 month earlier", 32, "June to September", "September to November"],
    "Months 1 month later": ["Months 1 month later", 32, "August to November", "November to January"],
  };
  const interval = (t, digits, unit = "") => `${t.change.toFixed(digits)}${unit} (${t.from.toFixed(digits)} to ${t.to.toFixed(digits)})`;

  whenNear(byId("area-tool"), async (box) => {
    const [data, [land]] = await Promise.all([getData(), getMap()]);
    const list = byId("area-test"), text = box.querySelector(".tool-text");
    list.append(...Object.keys(ruleNames).map((key) => new Option(ruleNames[key][0], key)));
    const map = makeMap(box.querySelector(".method-map"), land, [[12, 225], [50, 256]]);
    const paint = L.canvas({ padding: 0.5 }), colors = ["#8fb0ca", "#5cb0ff", "#ff9a5c"];
    const dots = data.days.lon.map((lon, i) => L.circleMarker([data.days.lat[i], east(lon)], { renderer: paint, radius: 2.6, stroke: false, interactive: false }).addTo(map));
    const limits = L.layerGroup().addTo(map);
    const show = () => {
      const [, north, feedMonths, moveMonths] = ruleNames[list.value];
      const codes = data.areas[list.value], result = data.tests.blue.find((t) => t.test === list.value && t.measure === "move persistence");
      dots.forEach((dot, i) => {
        const code = Number(codes[i]);
        dot.setStyle({ fillColor: colors[code], fillOpacity: code ? 0.85 : 0.45 });
        if (code) dot.bringToFront();
      });
      limits.clearLayers();
      for (const lat of [23, north]) {
        L.polyline([[lat, 205], [lat, lat === 23 ? 249.5 : 244.5]], { color: "#eef5fa", weight: 1.5, dashArray: "6 6", interactive: false }).addTo(limits);
        L.marker([lat, 228], { opacity: 0, interactive: false, keyboard: false }).bindTooltip(lat + "°N", { permanent: true, direction: "center", offset: [0, 0] }).addTo(limits);
      }
      text.textContent = `Feeding area: north of ${north}°N, ${feedMonths}. Migration area: 23 to ${north}°N, ${moveMonths}. `
        + `${result.whales} whales have at least 5 days in both areas. Their mean change in move persistence is ${interval(result, 2)}. The numbers in brackets are the 95% confidence interval.`;
    };
    list.addEventListener("change", show);
    show();
  });

  // ---- Sensitivity check ----

  const testNames = { "Check: migration from 45°S": "Migration area from 45°S", "Main result": "Main result" };
  whenNear(byId("check-tool"), async (box) => {
    const data = await getData();
    const species = byId("check-species"), measure = byId("check-measure"), rows = box.querySelector(".check-rows"), text = box.querySelector(".tool-text");
    const show = () => {
      const tests = data.tests[species.value].filter((t) => t.measure === measure.value);
      const isKm = measure.value === "distance", digits = isKm ? 0 : 2;
      const step = isKm ? 25 : 0.1;
      const low = Math.floor(Math.min(0, ...tests.map((t) => t.from)) / step) * step, high = Math.ceil(Math.max(...tests.map((t) => t.to)) / step) * step;
      const at = (v) => (100 * (v - low)) / (high - low) + "%";
      rows.style.setProperty("--species", species.value === "blue" ? "#5cb0ff" : "#ff9a5c");
      rows.replaceChildren(...tests.map((t) => {
        const row = document.createElement("div");
        row.className = "check-row" + (t.test === "Main result" ? " main" : "");
        row.innerHTML = `<div><strong></strong><small></small></div><div class="check-line" aria-hidden="true"><i></i><b></b><u></u></div>`;
        row.querySelector("strong").textContent = testNames[t.test] ?? t.test;
        row.querySelector("small").textContent = `${interval(t, digits, isKm ? " km" : "")}, ${t.whales} whales`;
        row.querySelector("i").style.left = at(0);
        Object.assign(row.querySelector("b").style, { left: at(t.from), width: (100 * (t.to - t.from)) / (high - low) + "%" });
        row.querySelector("u").style.left = at(t.change);
        return row;
      }));
      const scale = document.createElement("div");
      scale.className = "check-row check-scale";
      scale.innerHTML = `<div>Change, feeding area to migration area</div><div class="check-line" aria-hidden="true"></div>`;
      const ticks = Math.round((high - low) / step), every = Math.ceil(ticks / 4);
      for (let k = 0; k <= ticks; k++) {
        const v = low + k * step;
        if (Math.round(v / step) % every) continue;
        const mark = Object.assign(document.createElement("span"), { textContent: isKm ? Math.round(v) : Number(v.toFixed(1)) });
        mark.style.left = at(v);
        scale.lastChild.append(mark);
      }
      rows.append(scale);
      const other = tests.filter((t) => t.test !== "Main result"), unsure = tests.filter((t) => t.from < 0);
      const same = other.filter((t) => t.change > 0).length;
      text.textContent = `The mean increased in ${same === other.length ? "all " + other.length : same + " of the " + other.length} repeated analyses. `
        + (unsure.length === 0 ? "All values in the 95% confidence intervals are increases."
          : `In ${unsure.length} of them, the 95% confidence interval shows that a decrease is also possible. ${unsure.length === 1 ? "This test has" : "These tests have"} only ${[...new Set(unsure.map((t) => t.whales))].sort((a, b) => a - b).join(", ").replace(/, ([^,]*)$/, " or $1")} whales.`);
    };
    species.addEventListener("change", show);
    measure.addEventListener("change", show);
    show();
  });
}
