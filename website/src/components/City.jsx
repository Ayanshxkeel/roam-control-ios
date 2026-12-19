// Original schematic of the Toronto waterfront. The three routes share this
// coordinate space, so changing screen size or pixel density never moves a pin.
function Blocks({ x, y, columns, rows, width, height, seed = 0 }) {
  const blocks = [];
  for (let i = 0; i < columns; i++) {
    for (let j = 0; j < rows; j++) {
      const mix = (i * 13 + j * 37 + i * j + seed) % 19;
      const w = width - 3.2, h = height - 3.2;
      const a = x + i * width + 1.6, b = y + j * height + 1.6;
      blocks.push(
        <g key={i + "-" + j} transform={`translate(${a} ${b})`}>
          <rect width={w} height={h} rx="1.6" fill={mix === 9 ? "#164942" : mix < 8 ? "#172e3c" : "#142b38"} />
          {mix % 3 ? <path d={`M${w * .4} 0v${h}M0 ${h * .6}h${w}`} stroke="#1f3947" strokeWidth=".8" /> :
          <rect x="3" y="3" rx=".7" width={w - 7} height={h - 6} fill="none" stroke="#213b48" />}
        </g>
      );
    }
  }
  return blocks;
}

export function City() {
  const coast = "M-60 -180H880V582H728L711 564H626V541H562V531H519V514H485V510H447V524H427V501H401V513H374V493H352V518H337V491H288V502H272V485H235V472H206L184 452 126 452 104 437 28 437-17 391H-60Z";
  return (
    <g aria-hidden="true">
      <defs>
        <linearGradient id="water" x2="1" y2="1">
          <stop stopColor="#0e2e45" /><stop offset="1" stopColor="#095372" />
        </linearGradient>
        <clipPath id="shores"><path d={coast} /></clipPath>
        <pattern id="water-grain" width="21" height="19" patternUnits="userSpaceOnUse">
          <path d="M2 0h1M13 9h1" stroke="#61c6e6" opacity=".2" />
        </pattern>
        <radialGradient id="edges" r=".68">
          <stop offset=".38" stopColor="#06131a" stopOpacity="0" />
          <stop offset="1" stopColor="#03141f" stopOpacity=".63" />
        </radialGradient>
      </defs>
      <rect x="-200" y="-200" width="1200" height="1100" fill="url(#water)" />
      <rect x="-200" y="-200" width="1200" height="1100" fill="url(#water-grain)" />
      <path d={coast} fill="#203b4a" stroke="#65afc3" strokeOpacity=".4" strokeWidth="2" />
      <g clipPath="url(#shores)">
        <Blocks x={-90} y={-95} columns={12} rows={9} width={26} height={29} />
        <Blocks x={222} y={-95} columns={10} rows={9} width={31} height={29} seed={2} />
        <Blocks x={532} y={-95} columns={10} rows={9} width={23} height={29} seed={8} />
        <Blocks x={-85} y={166} columns={9} rows={11} width={30} height={32} seed={10} />
        <Blocks x={185} y={166} columns={12} rows={13} width={26} height={27} seed={6} />
        <Blocks x={497} y={166} columns={9} rows={12} width={32} height={36} seed={1} />
        <path d="M213 64h76v79h-76z M501 207h57v104h-57z M39 300h75v44H39z M118 387h58v53h-58z M348 439h35v33h-35z"
          fill="#145545" stroke="#256154" strokeWidth="2" />
        <path d="M213 64l76 79m-76 0 76-79M501 207l57 104m-57 0 57-104M39 300l75 44M118 387l58 53"
          stroke="#3d8971" strokeWidth="1.4" opacity=".55" />
        <path d="M671 -60C619 14 580 47 611 113S664 151 632 215 586 309 613 377 688 480 634 565"
          stroke="#125041" strokeWidth="52" fill="none" />
        <path d="M671 -60C619 14 580 47 611 113S664 151 632 215 586 309 613 377 688 480 634 565"
          stroke="#135475" strokeWidth="19" fill="none" />
        <g stroke="#334f5d" strokeWidth="4" fill="none">
          <path d="M-70 165H747M-70 220H755M-53 275H749M-56 330H687M-40 384H720M-50 437H638" />
          <path d="M114 -30V474M186 -64V489M239 -98V513M317 -45V535M395 -45V535M445 -54V545M498 -30V539M560 -35V560" />
        </g>
        <path d="M-10 332Q125 362 223 409T377 448Q543 446 584 432T802 410" stroke="#0e2331" strokeWidth="19" fill="none" />
        <path d="M-10 332Q125 362 223 409T377 448Q543 446 584 432T802 410" stroke="#344957" strokeWidth="8" fill="none" />
        <path d="M-10 332Q125 362 223 409T377 448Q543 446 584 432T802 410" stroke="#0d222d" strokeWidth="3" fill="none" />
        <path d="M-12 405Q72 406 138 429T282 464L529 477Q666 485 773 444" stroke="#365260" strokeWidth="4" fill="none" />
        <g fill="#87a2af" fontSize="10.5" fontWeight="600" letterSpacing=".3">
          <text x="263" y="157">Dundas St W</text><text x="28" y="213">Queen St W</text>
          <text x="396" y="320">King St E</text><text x="322" y="473">Queens Quay W</text>
          <text transform="translate(387 268) rotate(-90)">Yonge St</text>
          <text transform="translate(178 288) rotate(-90)">Spadina Ave</text>
          <text transform="translate(553 389) rotate(-90)">Parliament St</text>
        </g>
      </g>
      <rect x="-160" y="-160" width="1120" height="1020" fill="url(#edges)" />
    </g>
  );
}
