// The interactive map of the stops on the More Results page.
// R/42_results_page.R makes the data file website/map/stops.json. The land comes from land_blue.json, land_humpback.json and land_pygmy.json.
{
  const box = document.getElementById("stops-tool"), mapBox = box.querySelector(".method-map");
  const speciesList = document.getElementById("stop-species"), stopList = document.getElementById("stop-list");
  const text = box.querySelector(".tool-text"), key = box.querySelector(".stop-key");

  const cdn = "https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/";
  const addFile = (tag, values) => new Promise((done, fail) => {
    document.head.append(Object.assign(document.createElement(tag), values, { crossOrigin: "anonymous", onload: done, onerror: fail }));
  });
  const readJson = async (name) => {
    const answer = await fetch("website/map/" + name + ".json");
    if (!answer.ok) throw new Error(name + " " + answer.status);
    return answer.json();
  };
  const dateText = (s) => {
    const [y, m, d] = s.split("-").map(Number);
    return new Date(y, m - 1, d).toLocaleDateString("en-US", { year: "numeric", month: "long", day: "numeric" });
  };
  // The area of a circle shows the length of the stop
  const radius = (days) => 4 * Math.sqrt(days);

  async function start() {
    text.textContent = "The map is loading.";
    const [data] = await Promise.all([
      readJson("stops"),
      addFile("link", { rel: "stylesheet", href: cdn + "leaflet.min.css", integrity: "sha512-h9FcoyWjHcOcmEVkxOfTLnmZFWIH0iZhZT1H2TbOq55xssQGEJHEaIm+PgoUaZbRvQTNTluNOEfb1ZRy6D3BOw==" }),
      addFile("script", { src: cdn + "leaflet.min.js", integrity: "sha512-puJW3E/qXDqYp9IfhAI54BJEaWIfloJ7JWs7OeD5i6ruC9JZL1gERT1wjtwXFlh7CjE7ZJ+/vcRZRkIYIb6p4g==" })]);
    const lands = new Map();
    const getLand = (name) => {
      if (!lands.has(name)) lands.set(name, readJson("land_" + name));
      return lands.get(name);
    };
    // On a touch screen, one finger moves the page and two fingers move the map
    const touch = matchMedia("(pointer: coarse)").matches;
    const map = L.map(mapBox, { preferCanvas: true, dragging: !touch, scrollWheelZoom: false, minZoom: 2, maxZoom: 9, zoomSnap: 0.25, zoomDelta: 1 });
    map.attributionControl.setPrefix(false).addAttribution('<a href="https://leafletjs.com">Leaflet</a> | Land: Natural Earth');
    map.createPane("land").style.zIndex = 200;
    const landPaint = L.canvas({ pane: "land", padding: 0.5 }), paint = L.canvas({ padding: 0.5, tolerance: touch ? 8 : 2 });
    // The mouse wheel moves the page until the reader selects the map
    map.on("click", () => { if (!touch) map.scrollWheelZoom.enable(); });
    map.on("mouseout", () => map.scrollWheelZoom.disable());

    const landLayer = L.layerGroup().addTo(map), circles = L.featureGroup().addTo(map);
    let species, marks = [];
    const calm = () => ({ color: "#0a2540", weight: 1, fillColor: species.color, fillOpacity: 0.65 });
    speciesList.append(...data.map((s, i) => new Option(s.name + " whales", i)));

    function select(i) {
      stopList.value = i === "" ? "" : String(i);
      marks.forEach((m) => m.setStyle(calm()));
      if (i === "") {
        text.textContent = `The map shows ${species.stops.length} stops of ${new Set(species.stops.map((s) => s.whale)).size} ${species.name.toLowerCase()} whales.`;
        return;
      }
      const s = species.stops[i];
      marks[i].setStyle({ color: "#ffffff", weight: 3, fillOpacity: 0.95 }).bringToFront();
      // The smaller circles stay in front, so that each one can be selected
      marks.slice(i + 1).forEach((m) => m.bringToFront());
      text.textContent = `${species.name} whale ${s.whale} stayed near this place for ${s.days} days, from ${dateText(s.start)} to ${dateText(s.end)}.`;
    }

    async function showSpecies(i) {
      const next = data[i], land = await getLand(next.land);
      if (speciesList.value !== String(i)) return;
      species = next;
      landLayer.clearLayers();
      circles.clearLayers();
      L.polygon(land, { pane: "land", renderer: landPaint, interactive: false, color: "#8ba0ae", weight: 1, fillColor: "#c5d3dc", fillOpacity: 1 }).addTo(landLayer);
      // The longest stops come first, so the small circles are in front of the large circles
      marks = species.stops.map((s, k) => L.circleMarker([s.lat, s.lon], { renderer: paint, radius: radius(s.days), ...calm() })
        .bindTooltip(`${s.days} days`, { sticky: true })
        .on("click", (e) => { L.DomEvent.stopPropagation(e); select(k); })
        .addTo(circles));
      const view = L.latLngBounds(species.stops.map((s) => [s.lat, s.lon])).pad(0.15);
      map.setMaxBounds(null);
      map.fitBounds(view);
      map.setMaxBounds(view.pad(1));
      stopList.replaceChildren(new Option("All stops", ""), ...species.stops.map((s, k) => new Option(`${s.days} days, whale ${s.whale}, ${dateText(s.start)}`, k)));
      key.replaceChildren(...[3, 7, 14, 25].map((days) => {
        const mark = document.createElement("span"), item = document.createElement("li");
        mark.style.cssText = `width:${2 * radius(days)}px;height:${2 * radius(days)}px;background:${species.color}`;
        item.append(mark, days + " days");
        return item;
      }));
      select("");
    }
    const fail = (e) => { console.error(e); text.textContent = "The map could not load. Load the page again to try once more."; };
    speciesList.addEventListener("change", () => showSpecies(Number(speciesList.value)).catch(fail));
    stopList.addEventListener("change", () => select(stopList.value === "" ? "" : Number(stopList.value)));
    await showSpecies(0);
    window.stopMap = { map, data, marks: () => marks };
  }
  // The files of the map load only when the reader comes near the map
  const watch = new IntersectionObserver((seen) => {
    if (!seen.some((s) => s.isIntersecting)) return;
    watch.disconnect();
    start().catch((e) => { console.error(e); text.textContent = "The map could not load. Load the page again to try once more."; });
  }, { rootMargin: "600px" });
  watch.observe(mapBox);
}
