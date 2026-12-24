// The static runtime replaces the entire UI5 page on every app transition.
// Keep a single browser Back entry while UI5 has a parent. UI5 owns the stack.
(() => {
  // The runtime has replaced the initial document, including its head.
  const icon = document.querySelector('link[rel="icon"]') || document.createElement("link");
  icon.rel = "icon";
  icon.type = "image/svg+xml";
  icon.href = new URL("./favicon.svg", location.href).href;
  if (!icon.isConnected) document.head.append(icon);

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

// Let the browser paint feedback before running a catalog entry on the main thread.
(() => {
  let openingUntil = 0;
  document.addEventListener("click", event => {
    if (event.target.closest?.(".erpResults .sapMLIB")) openingUntil = performance.now() + 1000;
  }, true);
  const send = window.fetch;
  window.fetch = function (input, options) {
    if (performance.now() > openingUntil || (options?.method || input?.method)?.toUpperCase() !== "POST"
        || !isBackendUrl(hrefOf(input))) {
      return send.call(this, input, options);
    }
    openingUntil = 0;
    return withFeedback(() => send.call(this, input, options));
  };
  async function withFeedback(request) {
    const bar = document.createElement("progress");
    bar.setAttribute("aria-label", "Opening app");
    bar.style.cssText = "position:fixed;inset:0 0 auto;width:100%;height:6px;z-index:100000;accent-color:#0064d9";
    document.body.append(bar);
    try {
      await new Promise(resolve => {
        const timeout = setTimeout(resolve, 80);
        requestAnimationFrame(() => requestAnimationFrame(() => {
          clearTimeout(timeout);
          resolve();
        }));
      });
      return await request();
    } finally {
      bar.remove();
    }
  }
})();

// Hand off a selection made while UI5 was starting to its normal navigation.
window.openShowcaseSelection = ({ action, title, area, draft }) => {
  delete window.openShowcaseSelection;
  const press = node => window.sap.ui.require("sap/ui/core/Element").getElementById(node.id).firePress();
  if (draft) {
    window.showcaseDraft = draft;
    press(document.querySelector(".erpHero .erpActions button"));
  } else if (action) {
    const node = [...document.querySelectorAll(".erpPage button")].find(el => el.textContent.trim() === action);
    if (node) press(node);
  } else if (title) {
    const observer = new MutationObserver(() => {
      const row = [...document.querySelectorAll(".erpResults .sapMLIB")].find(el => {
        const item = window.sap.ui.require("sap/ui/core/Element").getElementById(el.id);
        return item?.getTitle?.() === title && item.getInfo() === area;
      });
      if (row) {
        observer.disconnect();
        press(row);
      }
    });
    observer.observe(document.body, { childList: true, subtree: true });
    setTimeout(() => observer.disconnect(), 15000);
    press([...document.querySelectorAll(".erpRow button")].find(el => el.textContent.trim() === "Business apps"));
  }
};
