// The interactive examples of the Movement Model page: one step, location quality and known answer.
// R/41_model_page.R makes the data file website/map/model.json.
{
  const byId = (id) => document.getElementById(id);
  const circle = (x, y, r, style) => `<circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="${r}" ${style}/>`;
  const polyline = (points, style) => `<polyline points="${points.map((p) => p.map((v) => v.toFixed(1)).join(",")).join(" ")}" fill="none" ${style}/>`;
  const label = (x, y, text, anchor = "middle") => `<text x="${x}" y="${y}" text-anchor="${anchor}">${text}</text>`;

  // ---- One step ----

  {
    const box = byId("step-tool"), control = byId("step-persistence"), plot = box.querySelector("svg"), text = box.querySelector(".tool-text");
    const normal = () => Math.sqrt(-2 * Math.log(1 - Math.random())) * Math.cos(2 * Math.PI * Math.random());
    const cloud = Array.from({ length: 200 }, () => [6 * normal(), 6 * normal()]);   // random movement in km
    const scale = 11, before = [140, 190], now = [before[0] + 20 * scale, 190];
    const show = () => {
      const g = Number(control.value), expected = now[0] + g * 20 * scale;
      plot.innerHTML = cloud.map(([x, y]) => circle(expected + x * scale, now[1] + y * scale, 3.5, 'fill="#fdf6b2" opacity="0.6"')).join("")
        + polyline([before, now], 'stroke="#8fb0ca" stroke-width="4"') + circle(...before, 7, 'fill="#8fb0ca"') + circle(...now, 9, 'fill="#8fb0ca" stroke="#113c65" stroke-width="2"')
        + (g > 0 ? polyline([now, [expected, now[1]]], 'stroke="#ffffff" stroke-width="3" stroke-dasharray="7 6"') : "")
        + circle(expected, now[1], 8, 'fill="#ffffff" stroke="#113c65" stroke-width="2"')
        + label(before[0], 225, "12 hours ago") + label(now[0], 225, "Now")
        + polyline([[40, 350], [40 + 10 * scale, 350]], 'stroke="#eef5fa" stroke-width="2"') + label(40 + 5 * scale, 340, "10 km");
      byId("step-value").textContent = g.toFixed(2);
      text.textContent = `The expected next step is ${g.toFixed(2)} × 20 km = ${(g * 20).toFixed(0)} km to the east. `
        + (g === 0 ? "The next step has no connection with the step before, so each direction is equally possible." : g < 0.4 ? "Many directions are possible, so the whale often turns." : g < 0.75 ? "The whale probably continues to the east, but turns are possible." : "The whale very probably continues to the east.");
    };
    control.addEventListener("input", show);
    show();
  }

  // ---- The data file loads when the reader comes near the examples ----

  const load = async () => {
    const answer = await fetch("website/map/model.json");
    if (!answer.ok) throw new Error("model " + answer.status);
    const data = await answer.json();
    startQuality(data);
    startAnswer(data);
  };
  const watch = new IntersectionObserver((seen) => {
    if (!seen.some((s) => s.isIntersecting)) return;
    watch.disconnect();
    load().catch((e) => {
      console.error(e);
      for (const id of ["quality-tool", "answer-tool"]) byId(id).querySelector(".tool-text").textContent = "This part could not load. Load the page again to try once more.";
    });
  }, { rootMargin: "800px" });
  watch.observe(byId("quality-tool"));
  watch.observe(byId("answer-tool"));

  // ---- Location quality ----

  function startQuality({ classes }) {
    const box = byId("quality-tool"), list = byId("quality-class"), plot = box.querySelector("svg"), text = box.querySelector(".tool-text");
    list.append(...classes.map((c) => new Option("Class " + c.class, c.class)));
    list.value = "1";
    const first = classes.find((c) => c.class === "2"), a = [250, 190], b = [550, 190], scale = 4;
    const show = () => {
      const second = classes.find((c) => c.class === list.value);
      // Each location gets a weight of 1 divided by the square of its error
      const share = second.factor ** -2 / (second.factor ** -2 + first.factor ** -2);
      const x = a[0] + share * (b[0] - a[0]);
      plot.innerHTML = circle(...b, second.factor * scale, 'fill="#ff86cf" fill-opacity="0.15" stroke="#ff86cf"') + circle(...a, first.factor * scale, 'fill="#8fb0ca" fill-opacity="0.25" stroke="#8fb0ca"')
        + polyline([a, b], 'stroke="#5d7f9f" stroke-width="1.5"') + circle(...a, 6, 'fill="#8fb0ca"') + circle(...b, 6, 'fill="#ff86cf"')
        + circle(x, a[1], 10, 'fill="#fdf6b2" stroke="#113c65" stroke-width="2"')
        + label(a[0], 235, "Location 1, class 2") + label(b[0], 235, "Location 2, class " + second.class) + label(x, 162, "Estimate");
      const percent = 100 * share;
      text.textContent = (second.factor === 1 ? "Class 3 has the smallest error. " : `The expected error of class ${second.class} is about ${second.factor} times the error of class 3. `)
        + `Location 2 gets ${percent < 1 ? "less than 1" : percent.toFixed(0)}% of the weight, and location 1 gets ${percent < 1 ? "more than 99" : (100 - Number(percent.toFixed(0)))}%.`;
    };
    list.addEventListener("change", show);
    show();
  }

  // ---- Known answer ----

  function startAnswer({ path, cases, whales }) {
    const box = byId("answer-tool"), days = byId("answer-days"), quality = byId("answer-quality"), text = box.querySelector(".tool-text");
    const [map, chart] = box.querySelectorAll("svg");
    const size = 400, edge = 24, mid = (v) => (Math.min(...v) + Math.max(...v)) / 2, range = (v) => Math.max(...v) - Math.min(...v);
    const scale = (size - 2 * edge) / Math.max(range(path.x), range(path.y)), cx = mid(path.x), cy = mid(path.y);
    const at = (p) => p.x.map((x, i) => [size / 2 + (x - cx) * scale, size / 2 - (p.y[i] - cy) * scale]);
    const left = 44, right = 390, top = 14, bottom = 360;
    const dayAt = (d) => left + (d / 45) * (right - left), valueAt = (v) => bottom - v * (bottom - top);
    const bar = [20, 50, 100, 200].filter((km) => km * scale < 130).pop();
    const show = () => {
      const c = cases.find((k) => k.each_day === Number(days.value) && k.quality === quality.value), w = c.whales;
      map.innerHTML = polyline(at(path), 'stroke="#ff9a5c" stroke-width="3.5"')
        + at(c.seen).map((p) => circle(...p, 2.6, 'fill="#8fb0ca" opacity="0.8"')).join("")
        + (c.usable ? polyline(at(c.model), 'stroke="#fdf6b2" stroke-width="1.8"') : "")
        + polyline([[16, 385], [16 + bar * scale, 385]], 'stroke="#eef5fa" stroke-width="2"') + label(16, 376, bar + " km", "start");
      const grid = [0, 0.25, 0.5, 0.75, 1].map((v) => `<line x1="${left}" x2="${right}" y1="${valueAt(v)}" y2="${valueAt(v)}" stroke="#35597d"/>` + label(left - 6, valueAt(v) + 5, v.toFixed(2), "end")).join("")
        + [0, 15, 30, 45].map((d) => label(dayAt(d), 380, d === 0 ? "Day 0" : d, d === 45 ? "end" : "middle")).join("");
      const truth = [[0, 0.9], [15, 0.9], [15, 0.3], [30, 0.3], [30, 0.9], [45, 0.9]].map(([d, v]) => [dayAt(d), valueAt(v)]);
      let model = "";
      if (c.usable) {
        const m = c.model, points = (v) => m.day.map((d, i) => [dayAt(Math.min(45, d)), valueAt(v[i])]);
        model = `<polygon points="${[...points(m.low), ...points(m.high).reverse()].map((p) => p.map((n) => n.toFixed(1)).join(",")).join(" ")}" fill="#fdf6b2" opacity="0.18"/>` + polyline(points(m.g), 'stroke="#fdf6b2" stroke-width="2.5"');
      }
      chart.innerHTML = grid + model + polyline(truth, 'stroke="#ff9a5c" stroke-width="3"');
      text.textContent = (c.usable ? "The light area is the 95% confidence interval of the model. " : "The model gave no usable result for this whale with these settings. ")
        + `The same test was done with ${whales} simulated whales. The result was usable for ${w.usable === whales ? "all" : w.usable} of them. ${w.correct === w.usable ? "In all of these" : `In ${w.correct} of these ${w.usable}`}, the value was higher on the travel days than on the days with many turns. `
        + `The mean values were ${w.travel.toFixed(2)} for travel (correct: 0.90) and ${w.turn.toFixed(2)} for turns (correct: 0.30).`;
    };
    days.addEventListener("change", show);
    quality.addEventListener("change", show);
    show();
  }
}
