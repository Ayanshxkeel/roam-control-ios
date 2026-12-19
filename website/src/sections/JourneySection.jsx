import { memo, useEffect, useRef, useState } from "react";
import { ArrowClockwise, CaretDown, MapPin, Pause, Play, Shuffle } from "@phosphor-icons/react";
import { City } from "../components/City.jsx";

const Toronto = memo(City);
const routes = [
  {
    name: "Downtown Toronto", distance: 3.6, duration: 18,
    path: "M114 330H177Q186 330 186 321V284Q186 275 195 275H308Q317 275 317 266V229Q317 220 326 220H436Q445 220 445 211V174Q445 165 454 165H498",
    start: [114, 330], end: [498, 165],
  },
  {
    name: "Waterfront", distance: 4.8, duration: 24,
    path: "M114 220V321Q114 330 123 330H230Q239 330 239 339V393Q239 414 277 427Q327 444 395 447L479 447Q498 447 498 428V341Q498 330 509 330H560",
    start: [114, 220], end: [560, 330],
  },
  {
    name: "Queen Street", distance: 3.1, duration: 15,
    path: "M186 110V207Q186 220 199 220H485Q498 220 498 233V330",
    start: [186, 110], end: [498, 330],
  },
];

export function JourneySection() {
  const [routeIndex, setRoute] = useState(0);
  return (
    <section className="preview" id="features" aria-label="Interactive route preview">
      <div className="preview-heading">
        <label className="city-picker">
          <MapPin size={17} weight="fill" />
          {routes[routeIndex].name}
          <CaretDown size={14} weight="bold" />
          <select aria-label="Preview a route" value={routeIndex} onChange={event => setRoute(+event.target.value)}>
            {routes.map(({ name }, i) => <option value={i} key={name}>{name}</option>)}
          </select>
        </label>
        <button className="next-route" aria-label="Next route" type="button" onClick={() => setRoute((routeIndex + 1) % routes.length)}>
          <Shuffle size={20} />
        </button>
      </div>
      <Playback key={routeIndex} route={routes[routeIndex]} />
    </section>
  );
}

function Playback({ route }) {
  const path = useRef(null);
  const vehicle = useRef(null);
  const [playing, setPlaying] = useState(false);
  const [progress, setProgress] = useState(0.34);

  useEffect(() => {
    const line = path.current;
    const at = progress * line.getTotalLength();
    const point = line.getPointAtLength(at);
    const before = line.getPointAtLength(at - 1), after = line.getPointAtLength(at + 1);
    const angle = Math.atan2(after.y - before.y, after.x - before.x) * 180 / Math.PI;
    vehicle.current.setAttribute("transform", `translate(${point.x} ${point.y}) rotate(${angle})`);
  }, [progress]);

  const done = progress >= 1;
  useEffect(() => {
    if (!playing || done) return;
    let frame;
    let last = performance.now();
    const tick = now => {
      const seconds = (now - last) / 1000;
      last = now;
      setProgress(value => Math.min(1, value + seconds / route.duration));
      frame = requestAnimationFrame(tick);
    };
    frame = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(frame);
  }, [playing, route, done]);

  function toggle() {
    if (done) setProgress(0);
    setPlaying(done || !playing);
  }

  return <>
    <svg className="map" viewBox="0 0 700 560" preserveAspectRatio="xMidYMid slice" aria-hidden="true">
      <g transform="rotate(-17 350 280)">
        <Toronto />
        <g fill="#a0bcc6" fontWeight="700" opacity=".8" textAnchor="middle" letterSpacing="2">
          <text x="138" y="147" fontSize="11" transform="rotate(17 138 147)">KENSINGTON</text>
          <text x="352" y="364" fontSize="18" letterSpacing="4" transform="rotate(17 352 364)">TORONTO</text>
          <text x="564" y="300" fontSize="11" transform="rotate(17 564 300)">CORKTOWN</text>
        </g>
        <g fill="none" strokeLinecap="round" strokeLinejoin="round">
          <path d={route.path} stroke="#042634" strokeWidth="13" />
          <path d={route.path} stroke="#16e8db" strokeWidth="11" className="route-haze" />
          <path d={route.path} stroke="#40edc0" strokeWidth="6.4" ref={path} />
          <path d={route.path} stroke="#6bbfff" strokeWidth="6.4" pathLength="1" strokeDasharray={`${progress} 1`} />
        </g>
        <g transform={`translate(${route.start})`}>
          <circle r="26" fill="#62a4ff" opacity=".18" />
          <circle r="11" stroke="white" strokeWidth="4" fill="#3786ff" />
        </g>
        <g transform={`translate(${route.end}) rotate(17)`}>
          <ellipse rx="22" ry="9" fill="#31e8b9" opacity=".5" />
          <path d="M0 0C-6 -8 -26 -29 -26 -44A26 26 0 1 1 26 -44C26 -29 6 -8 0 0Z" fill="#5affe1" stroke="#bcffef" strokeWidth="2" />
          <circle cy="-44" r="10" fill="#0e2831" />
        </g>
        <g ref={vehicle}>
          <circle r="37" fill="#69c7ff" opacity=".15" />
          <circle r="23" fill="#207ef0" stroke="#fff" strokeWidth="3" />
          <path d="M12 0 -10 10 -6 0 -10 -10Z" stroke="#fff" fill="#fff" strokeLinejoin="round" strokeWidth="2.2" />
        </g>
      </g>
    </svg>
    <div className="playback">
      <button type="button" className="play" aria-label={done ? "Replay route" : playing ? "Pause route" : "Play route"} onClick={toggle}>
        {done ? <ArrowClockwise size={21} weight="bold" /> : playing ? <Pause size={21} weight="fill" /> : <Play size={21} weight="fill" />}
      </button>
      <div className="play-state">
        <div>
          <strong>{done ? "Route complete" : playing ? "Simulating route" : "Route preview"}</strong>
          <span>{(progress * route.distance).toFixed(1)} / {route.distance} km</span>
        </div>
        <input type="range" min="0" max="1000" value={Math.round(progress * 1000)}
          aria-label="Route progress" aria-valuetext={`${Math.round(progress * 100)} percent`}
          style={{ "--progress": `${progress * 100}%` }}
          onChange={event => {setPlaying(false); setProgress(event.target.value / 1000);}} />
      </div>
    </div>
  </>;
}
