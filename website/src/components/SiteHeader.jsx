import { GithubLogo } from "@phosphor-icons/react";
import { links } from "../content/siteContent.js";
import { Brand } from "./Brand.jsx";

export function SiteHeader() {
  return (
    <header className="site-header">
      <Brand />
      <nav aria-label="Primary navigation">
        <a href="#setup">Setup guide</a>
        <a className="source" href={links.github} aria-label="GitHub source">
          <GithubLogo size={22} weight="fill" /><span>GitHub</span>
        </a>
      </nav>
    </header>
  );
}
