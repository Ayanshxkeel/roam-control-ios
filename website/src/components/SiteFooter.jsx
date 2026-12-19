import { links } from "../content/siteContent.js";
import { Brand } from "./Brand.jsx";

export function SiteFooter() {
  return (
    <footer className="site-footer">
      <Brand />
      <nav aria-label="Footer navigation">
        <a href={links.releases}>Releases</a>
        <a href={links.contributing}>Contribute</a>
        <a href={links.security}>Security</a>
        <a href={links.license}>GNU AGPL v3</a>
      </nav>
    </footer>
  );
}
