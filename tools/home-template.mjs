const escape = s => s.replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll('"', "&quot;");
export function homeTemplate({ apps, modules, art }) {
  // Avoid colliding with SVG ids in the live page during handoff.
  const svg = art.replaceAll('id="', 'id="boot-').replaceAll("url(#", "url(#boot-");
  return `<header><button id="return" hidden aria-label="Back">‹</button>
    <b>AI ERP Showcase</b><a href="https://github.com/abap2UI5/ai-erp-showcase" target="_blank" rel="noopener">GitHub ↗</a>
    <input id="find" type="search" aria-label="Find apps" placeholder="Find apps"></header>
    <div id="welcome">
    <article><div><small>✓ Interactive demo</small><h1>Explore ERP in action.</h1>
    <p>Built with AI. Purely in ABAP. Open source.<br>Run a virtual factory and ship your first order.</p>
    <button class="primary" id="create">Create your first order</button> <button data-action="3D factory">3D factory</button> <button data-action="Challenges">Challenges</button>
    <p class="facts"><b>${apps.length}</b> Apps　 <b>${modules.length}</b> Modules</p></div>${svg}</article>
    <div class="line"><h2>Order journey</h2><button data-action="Start guided tour">Start guided tour</button></div>
    <div class="steps">${["Sales orders","Production","Quality check","Picking","Dispatch","Tracking","Controlling"].map(x=>`<button data-action="${x}">${x}</button>`).join("")}</div>
    <div class="line"><h2>Business modules</h2><button data-area="">Business apps →</button></div>
    <div class="tiles">${modules.map(m=>`<button data-area="${escape(m.key)}"><b>${escape(m.title)}</b>${escape(m.description)}<small>${escape(m.footer)}</small></button>`).join("")}</div>
    <button data-action="Digital Warehouse">Digital Warehouse →</button></div>
    <div id="list" hidden><h2 id="matches"></h2><p id="empty" hidden>No matches. Try a module code or another keyword.</p>
    ${apps.map(a=>`<button data-area="${escape(a.area)}" data-app="${escape(a.title)}"><b>${escape(a.area)} · ${escape(a.title)}</b> ${escape(a.detail)}</button>`).join("")}</div>
    <form id="draft" hidden><h2>Create sales order</h2><p>Pump assembly · P-100</p>
    <label>Sold to<select name="buyer"></select></label>
    <label>Customer reference<input name="reference" maxlength="20" placeholder="e.g. PO-2048 (optional)"></label>
    <label>Motor · kW<select name="motor"><option>3</option><option selected>5</option><option>11</option></select></label>
    <label>Housing<select name="housing"><option>Cast iron</option><option>Stainless steel</option></select></label>
    <label>Quantity<input name="qty" type="number" min="1" max="999" required value="12"></label>
    <h2 id="estimate" aria-live="polite"></h2><button class="primary" id="review">Review order →</button></form>
    <div id="waiting" hidden role="status">Opening your selection… <button id="stop">Cancel</button></div>`;
}
