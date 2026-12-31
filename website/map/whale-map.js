// The interactive map of the website. Each page has one element: <div class="whale-map" data-tracks="humpback" ...>
// data-tracks: name of the data file in website/map/ (script R/30_map_data.R makes the files)
// data-whales: the words for the list, for example "50 humpback whales"
// data-view:   south, west, north and east limit of the first view. Longitudes go from 0 to 360.
{
  const box = document.querySelector(".whale-map");
  const { tracks, whales: allWhales, view } = box.dataset;
  box.innerHTML = `
    <div class="map-controls"></div>
    <div id="map" role="region"></div>
    <p id="whale-facts" aria-live="polite">The map loads when it is on the screen.</p>
    <ul class="map-key" aria-label="Colors of the map"></ul>`;
  const controls = box.querySelector(".map-controls"), mapBox = box.querySelector("#map");
  const facts = box.querySelector("#whale-facts"), key = box.querySelector(".map-key");
  mapBox.setAttribute("aria-label", "Interactive map of the paths of " + allWhales);

  const addList = (id, label, first) => {
    const name = Object.assign(document.createElement("label"), { htmlFor: id, textContent: label });
    const list = Object.assign(document.createElement("select"), { id });
    list.append(new Option(first, ""));
    const pair = document.createElement("div");
    pair.append(name, list);
    controls.append(pair);
    return list;
  };
  const speciesList = tracks === "species" ? addList("species-list", "Select a species", "All species") : null;
  const list = addList("whale-list", "Select a whale", "All " + allWhales);
  const button = Object.assign(document.createElement("button"), { type: "button", id: "show-all", textContent: "Show all whales" });
  controls.append(button);

  const cdn = "https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/";
  const addFile = (tag, values) => new Promise((done, fail) => {
    document.head.append(Object.assign(document.createElement(tag), values, { crossOrigin: "anonymous", onload: done, onerror: fail }));
  });
  const readJson = async (name) => {
    const answer = await fetch("website/map/" + name + ".json");
    if (!answer.ok) throw new Error(name + " " + answer.status);
    return answer.json();
  };
  const dateText = (s, parts) => {
    const [y, m, d] = s.split("-").map(Number);
    return new Date(y, m - 1, d).toLocaleDateString("en-US", { year: "numeric", month: "long", ...parts });
  };
  const count = (n, word) => n.toLocaleString("en-US") + " " + word + (n === 1 ? "" : "s");

  async function start() {
    const began = performance.now();
    facts.textContent = "The map is loading.";
    const [, , data, land] = await Promise.all([
      addFile("link", { rel: "stylesheet", href: cdn + "leaflet.min.css", integrity: "sha512-h9FcoyWjHcOcmEVkxOfTLnmZFWIH0iZhZT1H2TbOq55xssQGEJHEaIm+PgoUaZbRvQTNTluNOEfb1ZRy6D3BOw==" }),
      addFile("script", { src: cdn + "leaflet.min.js", integrity: "sha512-puJW3E/qXDqYp9IfhAI54BJEaWIfloJ7JWs7OeD5i6ruC9JZL1gERT1wjtwXFlh7CjE7ZJ+/vcRZRkIYIb6p4g==" }),
      readJson(tracks), readJson("land_" + tracks)]);
    const whales = data.whales;
    const hasAreas = whales[0].area !== undefined;
    const feeding = "#5cb0ff", migration = "#ff9a5c", light = "#dce8f1", sea = "#113c65";
    const colorOf = (w) => (data.colors ? data.colors[w.group] : data.color);
    const areaColors = [light, feeding, migration];

    // On a touch screen, one finger moves the page and two fingers move the map
    const touch = matchMedia("(pointer: coarse)").matches;
    const [south, west, north, east] = view.split(",").map(Number);
    const home = [[south, west], [north, east]];
    const map = L.map(mapBox, { preferCanvas: true, dragging: !touch, scrollWheelZoom: false, minZoom: 1, maxZoom: 10, zoomSnap: 0.25, zoomDelta: 1 });
    map.setMaxBounds(L.latLngBounds(home).pad(0.6));
    map.attributionControl.setPrefix(false).addAttribution('<a href="https://leafletjs.com">Leaflet</a> | Land: Natural Earth');
    map.createPane("land").style.zIndex = 200;
    L.polygon(land, { pane: "land", renderer: L.canvas({ pane: "land", padding: 0.5 }), interactive: false, color: "#8ba0ae", weight: 1, fillColor: "#c5d3dc", fillOpacity: 1 }).addTo(map);
    const paint = L.canvas({ padding: 0.5, tolerance: touch ? 12 : 5 });
    // The mouse wheel moves the page until the reader selects the map
    map.on("click", () => { if (!touch) map.scrollWheelZoom.enable(); });
    map.on("mouseout", () => map.scrollWheelZoom.disable());

    const all = L.featureGroup().addTo(map), one = L.layerGroup().addTo(map);
    const groups = new Map();
    // A map with few whales has thicker lines
    const calm = (w) => {
      const few = whales.length < 60 || speciesList?.value;
      return { color: colorOf(w), weight: few ? 1.8 : 1.2, opacity: few ? 0.85 : 0.6 };
    };
    const picking = () => list.value !== "";
    whales.forEach((w, i) => {
      let x = 0, y = 0;
      w.points = w.lon.map((step, k) => [(y += w.lat[k]) / 100, (x += step) / 100]);
      // A long gap has no line
      const from = [0, ...w.cuts], to = [...w.cuts, w.points.length];
      w.parts = from.map((a, k) => w.points.slice(a, to[k]));
      w.short = (data.colors ? w.group + " whale " : "Whale ") + w.number;
      w.name = w.short + ", tracked from " + dateText(w.start, { day: "numeric" });
      w.line = L.polyline(w.parts, { renderer: paint, ...calm(w) }).addTo(all)
        .bindTooltip(w.name, { sticky: true })
        .on("mouseover", () => { if (!picking()) w.line.setStyle({ weight: 3, opacity: 1 }); })
        .on("mouseout", () => { if (!picking()) w.line.setStyle(calm(w)); })
        .on("click", (e) => { L.DomEvent.stopPropagation(e); show(i); });
      if (!groups.has(w.group)) groups.set(w.group, []);
      groups.get(w.group).push(i);
    });
    const names = [...groups.keys()].sort((a, b) => /^Other whales/.test(a) - /^Other whales/.test(b));
    const fillList = () => {
      const chosen = speciesList?.value;
      list.replaceChildren(new Option(chosen ? "All " + groups.get(chosen).length + " whales" : "All " + allWhales, ""));
      for (const name of names) {
        if (chosen && name !== chosen) continue;
        const group = Object.assign(document.createElement("optgroup"), { label: data.colors ? name + " whales" : name });
        group.append(...groups.get(name).map((i) => new Option(whales[i].short + ", " + dateText(whales[i].start), i)));
        list.append(group);
      }
    };
    fillList();
    if (speciesList) speciesList.append(...names.map((n) => new Option(n + " whales (" + groups.get(n).length + ")", n)));

    const addKey = (color, text, kind) => {
      const mark = document.createElement("span");
      if (kind) mark.className = kind; else mark.style.background = color;
      const item = document.createElement("li");
      item.append(mark, text);
      key.append(item);
    };
    if (data.colors) names.filter((n) => n !== "Other blue").forEach((n) => addKey(data.colors[n], n));
    else if (hasAreas) [["In the feeding area", feeding], ["In the migration area", migration], ["Other locations", light]].forEach(([t, c]) => addKey(c, t));
    else addKey(data.color, "Locations");
    addKey(null, "First location", "first");

    function show(i, move = true) {
      one.clearLayers();
      list.value = i === "" ? "" : String(i);
      const picked = i === "" ? null : whales[i], chosen = speciesList?.value;
      whales.forEach((w) => {
        const visible = !chosen || w.group === chosen;
        if (visible !== all.hasLayer(w.line)) visible ? all.addLayer(w.line) : all.removeLayer(w.line);
        w.line.setStyle(picked ? { color: "#a9c4d9", weight: 1, opacity: 0.22 } : calm(w));
      });
      if (!picked) {
        facts.textContent = "The lines are approximate paths. Select a line or use the list to see one whale.";
        if (move) chosen ? map.fitBounds(all.getBounds().pad(0.1), { maxZoom: 7 }) : map.fitBounds(home);
        return;
      }
      L.polyline(picked.parts, { renderer: paint, color: hasAreas ? light : colorOf(picked), weight: 2, opacity: 0.9, interactive: false }).addTo(one);
      picked.points.forEach((p, k) => L.circleMarker(p, { renderer: paint, radius: 4.5, color: "#0a2540", weight: 1,
        fillColor: hasAreas ? areaColors[picked.area[k]] : colorOf(picked), fillOpacity: 0.95, interactive: false }).addTo(one));
      L.circleMarker(picked.points[0], { renderer: paint, radius: 7, color: "#ffffff", weight: 3, fillColor: sea, fillOpacity: 1, interactive: false }).addTo(one);
      facts.textContent = picked.locations === 1
        ? picked.name + ". Only one location is available."
        : `${picked.name}. The track has ${count(picked.locations, "location")} in ${count(picked.days, "day")}. The farthest location is ${picked.km.toLocaleString("en-US")} km from the first location.`
          + (data.daily ? " The dots show one location for each day." : "");
      if (move) map.fitBounds(L.latLngBounds(picked.points).pad(0.15), { maxZoom: 8 });
    }
    list.addEventListener("change", () => show(list.value === "" ? "" : Number(list.value)));
    speciesList?.addEventListener("change", () => { fillList(); show(""); });
    button.addEventListener("click", () => { if (speciesList) { speciesList.value = ""; fillList(); } show(""); });
    show("");
    window.whaleMap = { map, whales, show, milliseconds: Math.round(performance.now() - began) };
  }
  // The files of the map load only when the reader comes near the map
  const watch = new IntersectionObserver((seen) => {
    if (!seen.some((s) => s.isIntersecting)) return;
    watch.disconnect();
    start().catch((e) => { console.error(e); facts.textContent = "The map could not load. Load the page again to try once more."; });
  }, { rootMargin: "600px" });
  watch.observe(mapBox);
}
