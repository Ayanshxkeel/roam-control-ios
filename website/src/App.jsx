import { useState, useLayoutEffect } from "react";
import { SiteFooter } from "./components/SiteFooter.jsx";
import { SiteHeader } from "./components/SiteHeader.jsx";
import { HeroSection } from "./sections/HeroSection.jsx";
import { JourneySection } from "./sections/JourneySection.jsx";
import { SetupSection } from "./sections/SetupSection.jsx";

import { WebApp } from "./sections/WebApp.jsx";

function showWebApp() {
  return location.hash === "#app" ||
    (!location.hash && (navigator.standalone || matchMedia("(display-mode: standalone)").matches));
}

export function App() {
  const [web, setWeb] = useState(showWebApp);
  useLayoutEffect(() => {
    const onHash = () => setWeb(showWebApp());
    window.addEventListener("hashchange", onHash);
    return () => window.removeEventListener("hashchange", onHash);
  }, []);
  useLayoutEffect(() => {
    if (web || location.hash === "#top") window.scrollTo({ top: 0, behavior: "instant" });
  }, [web]);
  const [platform, setPlatform] = useState(/Android/i.test(navigator.userAgent) ? "android" : "ios");
  if (web) return <WebApp />;
  return (
    <div className="site-shell" id="top">
      <a className="skip-link" href="#main-content">Skip to content</a>
      <SiteHeader />
      <main id="main-content" tabIndex="-1">
        <div className="hero">
          <HeroSection setPlatform={setPlatform} />
          <JourneySection />
        </div>
        <SetupSection platform={platform} setPlatform={setPlatform} />
      </main>
      <SiteFooter />
    </div>
  );
}
