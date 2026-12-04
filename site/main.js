(() => {
  const form = document.getElementById("notify-form");
  const status = document.getElementById("notify-status");
  const email = document.getElementById("notify-email");

  if (!form || !status || !email) return;

  form.addEventListener("submit", (event) => {
    event.preventDefault();
    status.classList.remove("is-ok", "is-err");

    if (!email.value.trim() || !email.checkValidity()) {
      status.textContent = "Enter a valid email to be notified.";
      status.classList.add("is-err");
      email.focus();
      return;
    }

    // Local placeholder only — no backend yet.
    try {
      const key = "tlu-wishlist";
      const existing = JSON.parse(localStorage.getItem(key) || "[]");
      const next = Array.from(new Set([...existing, email.value.trim().toLowerCase()]));
      localStorage.setItem(key, JSON.stringify(next));
    } catch (_) {
      // Storage may be blocked; still acknowledge the intent.
    }

    status.textContent = "Noted. We’ll use this when the demo opens — no spam list yet.";
    status.classList.add("is-ok");
    form.reset();
  });
})();
