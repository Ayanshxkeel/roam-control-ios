import { AndroidLogo, AppleLogo } from "@phosphor-icons/react";
import { Disclosure } from "../components/Disclosure.jsx";
import { TextLink } from "../components/TextLink.jsx";
import { fileNames, links, setup, tag } from "../content/siteContent.js";

export function SetupSection({ platform, setPlatform }) {
  const ios = platform === "ios";
  return (
    <section className="setup" id="setup" aria-labelledby="setup-title">
      <div className="setup-intro">
        <p className="kicker">Setup guide</p>
        <h2 id="setup-title">Get started</h2>
        <div className="platforms" role="group" aria-label="Installation instructions">
          <button type="button" aria-pressed={ios} onClick={() => setPlatform("ios")}><AppleLogo size={20} weight="fill" />iPhone</button>
          <button type="button" aria-pressed={!ios} onClick={() => setPlatform("android")}><AndroidLogo size={20} weight="fill" />Android</button>
        </div>
      </div>
      <div className="guide" key={platform}>
        <ol>
          {setup[platform].map(({ title, text, actions }, i) => (
            <li key={title}>
              <span className="number" aria-hidden="true">{i + 1}</span>
              <div>
                <h3>{title}</h3>
                <p>{text}</p>
                {actions?.map(([label, href]) => <TextLink key={label} href={href}>{label}</TextLink>)}
              </div>
            </li>
          ))}
        </ol>
        {ios ? <>
          <Disclosure id="vpn-help" label="Can I use the built-in VPN on iPhone?">
            <p>The experimental VPN build is for registered development devices. It requires an Apple Developer team that can sign both the app and its Packet Tunnel extension. Standard free signing won’t enable it. The tunnel connects only to this phone.</p>
            <TextLink href={links.github + "/blob/main/docs/LOCAL_TUNNEL.md"}>Signing instructions</TextLink>
            <TextLink href={links.releases + "/download/" + tag + "/" + fileNames.vpn}>Download experimental VPN IPA</TextLink>
          </Disclosure>
          <Disclosure id="renew" label="Why did my iPhone app expire?">
            <p>Free Apple signing lasts seven days. Refresh both SideStore and Roam Control before they expire. If SideStore no longer opens, reinstall it using the same Apple Account, then refresh both apps.</p>
            <TextLink href={links.sideStore}>SideStore instructions</TextLink>
          </Disclosure>
          <Disclosure id="pairing-help" label="How do I replace a pairing record?">
            <p>Import from SideStore, or connect your unlocked iPhone to a trusted computer by USB. Create a fresh pairing record and import it in Roam Control from Files. Never share your record.</p>
            <TextLink href={links.pairingTool}>Pairing tool</TextLink>
          </Disclosure>
        </> : <Disclosure id="galaxy-help" label="Where is Developer options on my Galaxy?">
          <p>After enabling it, look near the bottom of Settings. If this is a managed device, your administrator may restrict developer options.</p>
          <TextLink href={links.developerOptions}>Android documentation</TextLink>
        </Disclosure>}
        <Disclosure id="preview-help" label="Can I save the web app to my Home Screen?">
          <p>Open the <a className="web-link" href="#app">web app</a>. In Chrome, use Share on iPhone or the menu on Android and choose Add to Home Screen. If the option is missing on iPhone, open this page in Safari and use Share. The web app can work offline once your browser caches it. It only moves the marker on this page.</p>
        </Disclosure>
        <Disclosure id="demo-help" label="Does the route preview change my phone’s location?">
          <p>The preview runs entirely in this page on an illustrated map. To simulate location on your own device, use the native app.</p>
        </Disclosure>
      </div>
    </section>
  );
}
