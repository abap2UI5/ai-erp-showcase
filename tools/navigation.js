// The static runtime replaces the entire UI5 page on every app transition.
// Keep a single browser Back entry while UI5 has a parent. UI5 owns the stack.
(() => {
  const positions = new Map();
  let current, frame, unwinding = false;
  const backButton = page => page?.querySelector(".erpBack, .sapMBarLeft .sapMBarChild.sapMBtn[id$='navButton']");
  const isChild = () => history.state?.showcaseChild === true;
  function sync() {
    frame = 0;
    const page = document.querySelector(".erpPage, .erpWork");
    const section = page?.querySelector(":scope > section");
    if (!section || !section.clientHeight) return;
    if (section !== current) {
      current = section;
      // Remember only launcher pages. A new search or module has its own list.
      const list = page.querySelector(".erpResults, .erpModules, .erpModuleStats, .erpLabDeck");
      if (list) {
        const key = [list.className, page.querySelector(".erpTitle")?.innerText,
          page.querySelector(".erpSearch input")?.value].join("|");
        section.scrollTop = positions.get(key) || 0;
        section.addEventListener("scroll", () => {
          if (section === current && section.isConnected) positions.set(key, section.scrollTop);
        }, { passive: true });
      }
    }
    if (unwinding) return;
    if (backButton(page)) {
      if (!isChild()) history.pushState({ ...history.state, showcaseChild: true }, "");
    } else if (isChild()) {
      unwinding = true;
      history.back();
    }
  }
  window.addEventListener("popstate", () => {
    if (unwinding) { unwinding = false; return; }
    if (isChild()) return;
    const button = backButton(current?.parentElement);
    if (!button) return;
    const control = window.sap?.ui?.require("sap/ui/core/Element")?.getElementById(button.id);
    if (control) control.firePress();
    else button.click();
  });
  new MutationObserver(() => {
    if (!frame) frame = requestAnimationFrame(sync);
  }).observe(document, { childList: true, subtree: true });
})();
