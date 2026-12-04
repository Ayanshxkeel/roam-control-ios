# Build 53 — glowing cyan and clear route glass

Local unsigned iPhone build; not uploaded to GitHub releases.

- Replace emerald accents with bright cyan on map controls, the account icon, bottom actions and active map-tab indicator. Side icons have a small static cyan halo, applied to the glyph rather than the glass surface.
- Remove the route planner's white backing and forced light appearance. Restore native clear Liquid Glass, with an ultra-thin translucent fallback on older iOS.
- Use cyan route text with a small dark contrast shadow and cyan glow on explicit text labels, status and statistics. Keep the glow on text rather than applying a compositing effect to the glass panel. Filled primary-action labels retain contrasting dark/white lettering.
- Reduce Transparency uses an opaque dark surface, respecting that accessibility preference.

Unsigned iPhone compilation, whitespace checks and IPA archive integrity passed. No behavioral tests were added for this styling change. Visual contrast over different map imagery remains unverified on a physical phone.
