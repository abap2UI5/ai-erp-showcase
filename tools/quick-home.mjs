// The same cost calculation and mock customers as the ABAP order station.
import { buyers, quote } from "./warehouse/quote.mjs";

export function quickHome(root, open) {
  const get = id => root.querySelector("#" + id);
  const search = get("find"), list = get("list"), form = get("draft"), home = get("welcome");
  const entries = [...list.querySelectorAll("[data-app]")];
  const screens = [home, list, form];
  let pending;
  function show(screen) {
    for (const other of screens) other.hidden = other !== screen;
    get("return").hidden = screen === home;
    root.scrollTop = 0;
  }
  function filter(area) {
    const term = search.value.trim().toLowerCase();
    let count = 0;
    for (const entry of entries) {
      entry.hidden = area ? entry.dataset.area !== area : !entry.textContent.toLowerCase().includes(term);
      if (!entry.hidden) count++;
    }
    get("matches").textContent = (area || "Business apps") + " · " + count;
    get("empty").hidden = count !== 0;
    show(list);
  }
  function launch(action) {
    pending = action;
    root.setAttribute("aria-busy","true");
    get("waiting").hidden = false;
    open();
  }
  search.oninput = () => filter("");
  for (const buyer of buyers) form.elements.buyer.add(new Option(buyer));
  function update() {
    const f = form.elements;
    const {valid,total} = quote(+f.motor.value, f.housing.selectedIndex === 1, +f.qty.value);
    get("estimate").textContent = valid ? "Quote · € " + total.toLocaleString("en") : "Use 1–999 pumps. The 11 kW drive needs a stainless housing.";
    get("review").disabled = !valid;
  }
  form.oninput = update;
  form.onsubmit = e => {
    e.preventDefault();
    launch({ draft: Object.fromEntries(new FormData(form)) });
  };
  root.onclick = e => {
    const button = e.target.closest("button");
    if (!button) return;
    if (button.id === "stop") {
      pending = null;
      get("waiting").hidden = true;
      root.removeAttribute("aria-busy");
    } else if (button.id === "return") {
      search.value = "";
      show(home);
      open();
    } else if (button.id === "create") {
      show(form);
      update();
    } else if (button.hasAttribute("data-area") && !button.dataset.app) {
      search.value = "";
      filter(button.dataset.area);
    } else if (button.dataset.app) launch({ title: button.dataset.app, area: button.dataset.area });
    else if (button.dataset.action) launch({ action: button.dataset.action });
  };
  root.dataset.ready = "true";
  return () => {
    if (pending) return pending;
    if (home.hidden || search === document.activeElement) return null;
    return {};
  };
}
