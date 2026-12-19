import { useState } from "react";
import { ArrowBendUpLeft, ArrowLeft, CaretDown, MapPin, PencilSimpleLine, Trash } from "@phosphor-icons/react";
import { routes } from "../content/routes.js";
import { Playback } from "./JourneySection.jsx";

const storageKey = "roam.web.stops.v1";
const limit = 40;
const inside = ([x, y]) => Number.isFinite(x) && Number.isFinite(y) &&
  x >= 0 && x <= 700 && y >= 0 && y <= 560;

function restoredStops() {
  try {
    const saved = JSON.parse(localStorage.getItem(storageKey));
    if (Array.isArray(saved) && saved.length <= limit &&
        saved.every(p => Array.isArray(p) && p.length === 2 && inside(p))) return saved;
  } catch { /* Storage may be disabled. Editing still works in memory. */ }
  return [];
}

function makeRoute(points) {
  const length = points.reduce((sum, [x, y], i) => i === 0 ? 0 :
    sum + Math.hypot(x - points[i - 1][0], y - points[i - 1][1]), 0);
  const distance = Number((length / 150).toFixed(1));
  return {
    start: points[0], end: points.length > 1 && points.at(-1), stops: points.slice(1, -1),
    distance, duration: Math.max(4, distance * 5),
    path: length > 0 ? "M" + points.join("L") : "",
  };
}

export function WebApp() {
  const [points, setPoints] = useState(restoredStops);
  const [choice, setChoice] = useState("custom");
  const [saved, setSaved] = useState(true);
  const [cursor, setCursor] = useState(null);
  const drawing = choice === "custom";
  const route = drawing ? makeRoute(points) : routes[Number(choice)];
  const full = points.length === limit;
  const hint = full ? "Route full. Undo a stop to add another." : points.length > 1 ?
    "Tap to add a stop or press play." : points.length ? "Tap a destination to finish the route." : "Tap the map to set your starting point.";
  const standalone = navigator.standalone || matchMedia("(display-mode: standalone)").matches;

  function change(next) {
    setPoints(next);
    try {
      if (next.length) localStorage.setItem(storageKey, JSON.stringify(next));
      else localStorage.removeItem(storageKey);
      setSaved(true);
    } catch { setSaved(false); }
  }
  function add(point) {
    if (full || !inside(point)) return;
    const last = points.at(-1);
    if (last && Math.hypot(last[0] - point[0], last[1] - point[1]) < 12) return;
    change([...points, point]);
  }
  function mark(event) {
    const canvas = event.currentTarget;
    const transform = canvas.getScreenCTM();
    if (!transform) return;
    const p = new DOMPoint(event.clientX, event.clientY).matrixTransform(transform.inverse());
    setCursor(null);
    add([Math.round(p.x), Math.round(p.y)]);
  }
  function navigate(event) {
    const [x, y] = cursor || [350, 280];
    const directions = { ArrowUp: [0, -20], ArrowDown: [0, 20], ArrowLeft: [-20, 0], ArrowRight: [20, 0] };
    if (event.key === "Enter" || event.key === " ") {
      event.preventDefault();
      add([x, y]);
    } else if (Object.hasOwn(directions, event.key)) {
      event.preventDefault();
      const [dx, dy] = directions[event.key];
      setCursor([Math.max(12, Math.min(x + dx, 688)), Math.max(12, Math.min(y + dy, 548))]);
    }
  }
  const editor = {
    drawing,
    canvasProps: drawing ? {
      onClick: mark, onKeyDown: navigate, onBlur: () => setCursor(null), tabIndex: 0, role: "button",
      "aria-label": "Add a route stop. Use the arrow keys to move and press Enter to mark a stop.",
    } : {},
    cursor: drawing && cursor && <circle cx={cursor[0]} cy={cursor[1]} r="17" fill="none" stroke="white" strokeWidth="4" />,
  };
  return <main className="web-shell">
    <header className="web-bar">
      <a href="#top"><ArrowLeft size={18} weight="bold" /> Roam Control</a>
      <span className="kicker"><span className="signal" /> Web app</span>
    </header>
    <div className="web-tools">
      <h1>Route studio</h1>
      <label className="city-picker">
        {drawing ? <PencilSimpleLine size={18} weight="bold" /> : <MapPin size={17} weight="fill" />}
        {drawing ? "My route" : route.name}<CaretDown size={14} weight="bold" />
        <select aria-label="Choose a route" value={choice} onChange={e => setChoice(e.target.value)}>
          <option value="custom">My route</option>
          {routes.map(({ name }, i) => <option value={i} key={name}>{name}</option>)}
        </select>
      </label>
    </div>
    <p className="map-hint" aria-live="polite">{drawing ? hint : "Play a sample or choose My route to draw your own."}</p>
    <div className="studio">
      <Playback key={choice + "-" + points.length} route={route} editor={editor} />
    </div>
    {drawing && <div className="web-tools edit-row">
      <span>{points.length} {points.length === 1 ? "stop" : "stops"}</span>
      <button type="button" disabled={!points.length} onClick={() => change(points.slice(0, -1))}>
        <ArrowBendUpLeft size={18} weight="bold" /> Undo
      </button>
      <button type="button" disabled={!points.length} onClick={() => change([])}><Trash size={17} /> Clear</button>
    </div>}
    <div className="web-notes">
      {!standalone && <details>
        <summary>Add to Home Screen</summary>
        <p>On iPhone, tap Share in Chrome or Safari, then Add to Home Screen. If shown, turn on Open as Web App and tap Add. On Android, choose Add to Home screen from Chrome’s menu.</p>
      </details>}
      <p>Illustrated Toronto map · Distances are estimates. Only the marker moves. Your phone’s GPS stays unchanged.</p>
      {drawing && points.length > 0 && <p>{saved ? "Your route is saved in this browser." : "Storage is unavailable. Keep this page open to retain your route."}</p>}
    </div>
  </main>;
}
