import { androidTag, fileNames, links, tag } from "../content/siteContent.js";

// Stable release links work even when the public API is rate limited.
const mirror = import.meta.env.VITE_DOWNLOAD_BASE?.trim();
export const downloads = Object.fromEntries(
  Object.entries(fileNames).map(([key, file]) => {
    const base = mirror || links.releases + "/download/" + (key === "android" ? androidTag : tag);
    return [key, base.replace(/\/$/, "") + "/" + file];
  }),
);
