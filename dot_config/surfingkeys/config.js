// Surfingkeys base settings. The generated ~/.surfingkeys.js appends the Matugen theme.

// Default search: DuckDuckGo (`d`). Change this single value to switch defaults.
// Built-in aliases: d = DuckDuckGo. Custom alias below: dg = degoog.org.
settings.defaultSearchEngine = "d";

// Immediate second option: `odg` opens the omnibar for degoog.org, `sdg` searches the selection.
api.addSearchAlias(
  "dg",
  "degoog.org",
  "https://degoog.org/search?q=",
  "s",
  "https://degoog.org/api/suggest/opensearch?q=",
  function (response) {
    try {
      return JSON.parse(response.text)[1] || [];
    } catch (e) {
      return [];
    }
  }
);

// Google is intentionally removed from Surfingkeys.
api.removeSearchAlias("g");
