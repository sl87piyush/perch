(() => {
  const preferenceKey = "perch-color-theme";
  const systemTheme = matchMedia("(prefers-color-scheme: dark)");
  let savedTheme;

  try {
    savedTheme = localStorage.getItem(preferenceKey);
  } catch {
    // The theme still works when storage is unavailable.
  }

  let chosenTheme = ["day", "night"].includes(savedTheme) ? savedTheme : null;

  function currentTheme() {
    return chosenTheme ?? (systemTheme.matches ? "night" : "day");
  }

  function renderTheme() {
    const theme = currentTheme();
    document.documentElement.dataset.theme = theme;
    document.querySelector('meta[name="theme-color"]')?.setAttribute(
      "content", theme === "day" ? "#F5F5F7" : "#171A20"
    );
    const label = theme === "night" ? "Switch to light mode" : "Switch to dark mode";
    for (const button of document.querySelectorAll(".theme-toggle")) {
      button.setAttribute("aria-label", label);
      button.title = label;
    }
  }

  renderTheme();
  systemTheme.addEventListener("change", renderTheme);
  document.addEventListener("DOMContentLoaded", () => {
    renderTheme();
    for (const button of document.querySelectorAll(".theme-toggle")) {
      button.hidden = false;
      button.addEventListener("click", () => {
        chosenTheme = currentTheme() === "night" ? "day" : "night";
        try {
          localStorage.setItem(preferenceKey, chosenTheme);
        } catch {
          // Keep the choice in memory for this page.
        }
        renderTheme();
      });
    }
  });
})();
