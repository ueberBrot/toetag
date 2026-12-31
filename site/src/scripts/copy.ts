for (const button of document.querySelectorAll<HTMLElement>("[data-copy]")) {
  const label = button.querySelector("span");
  let timer = 0;
  button.addEventListener("click", async () => {
    if (!label) return;
    try {
      await navigator.clipboard.writeText(button.dataset.copy ?? "");
      label.textContent = "Copied";
    } catch {
      label.textContent = "Failed";
    }
    clearTimeout(timer);
    timer = window.setTimeout(() => (label.textContent = "Copy"), 1800);
  });
}
