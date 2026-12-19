import { fileNames, links, tag } from "../content/siteContent.js";

// Stable release links remain available even when GitHub API requests are rate limited.
const base = import.meta.env.VITE_DOWNLOAD_BASE?.trim() || links.releases + "/download/" + tag;
export const downloads = Object.fromEntries(
  Object.entries(fileNames).map(([key, file]) => [key, base.replace(/\/$/, "") + "/" + file]),
);
