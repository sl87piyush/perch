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

  function renderTheme() {
    const theme = chosenTheme ?? (systemTheme.matches ? "night" : "day");
    document.documentElement.dataset.theme = theme;
    document.querySelector('meta[name="theme-color"]')?.setAttribute(
      "content", theme === "day" ? "#F5F5F7" : "#171A20"
    );
    for (const button of document.querySelectorAll("[data-set-theme]")) {
      button.setAttribute("aria-pressed", String(button.dataset.setTheme === theme));
    }
  }

  renderTheme();
  systemTheme.addEventListener("change", renderTheme);
  document.addEventListener("DOMContentLoaded", () => {
    renderTheme();
    for (const control of document.querySelectorAll(".theme-switch")) {
      control.hidden = false;
      control.addEventListener("click", (event) => {
        const button = event.target.closest("[data-set-theme]");
        if (!button) return;

        chosenTheme = button.dataset.setTheme;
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
