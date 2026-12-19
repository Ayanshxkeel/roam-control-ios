import { useState } from "react";
import { SiteFooter } from "./components/SiteFooter.jsx";
import { SiteHeader } from "./components/SiteHeader.jsx";
import { HeroSection } from "./sections/HeroSection.jsx";
import { JourneySection } from "./sections/JourneySection.jsx";
import { SetupSection } from "./sections/SetupSection.jsx";

export function App() {
  const [platform, setPlatform] = useState(/Android/i.test(navigator.userAgent) ? "android" : "ios");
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
