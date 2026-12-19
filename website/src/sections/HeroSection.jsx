import { AndroidLogo, AppleLogo, DownloadSimple } from "@phosphor-icons/react";
import { fileNames } from "../content/siteContent.js";
import { downloads } from "../hooks/useDownloads.js";

function Download({ name, icon: Icon, platform, setPlatform }) {
  const file = downloads[platform];
  return (
    <a className={`download ${platform}`} href={file}
      download={fileNames[platform]} onClick={() => setPlatform(platform)}>
      <Icon size={27} weight="fill" aria-hidden="true" />
      <span>
        <small>Download {platform === "ios" ? "IPA" : "APK"}</small>
        <strong>{name}</strong>
      </span>
      <DownloadSimple size={19} weight="bold" />
    </a>
  );
}

export function HeroSection({ setPlatform }) {
  return (
    <section className="hero-copy" aria-labelledby="hero-title">
      <p className="kicker"><span className="signal" /> Location simulator <span className="beta">Beta</span></p>
      <h1 id="hero-title">Go anywhere.<br /><em>Stay right here.</em></h1>
      <p className="intro">Test a location with a pin, walk it with the joystick, or preview a route right here.</p>
      <div className="downloads">
        <Download name="iPhone" icon={AppleLogo} platform="ios" setPlatform={setPlatform} />
        <Download name="Android" icon={AndroidLogo} platform="android" setPlatform={setPlatform} />
      </div>
      <p className="requirements">iPhone requires signing and a local VPN. Android 10+ uses mock location.</p>
    </section>
  );
}
