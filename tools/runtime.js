/* Speer-Yachts · kleine Laufzeit für die Design-Vorlagen (sc-for, sc-if, dc-import, {{Platzhalter}}) */
(function () {
  const registry = {};
  let root = null, rootName = null, rootProps = null, pending = false;

  class DCLogic {
    constructor(props) { this.props = props || {}; this.state = {}; }
    setState(patch) {
      Object.assign(this.state, typeof patch === 'function' ? patch(this.state) : patch);
      if (!pending) { pending = true; queueMicrotask(() => { pending = false; draw(); }); }
    }
  }

  const EXACT = /^\s*\{\{\s*([^}]+?)\s*\}\}\s*$/;
  const ANY = /\{\{\s*([^}]+?)\s*\}\}/g;
  function get(scope, path) {
    if (path === 'true') return true;
    if (path === 'false') return false;
    return path.split('.').reduce((o, k) => (o == null ? undefined : o[k]), scope);
  }
  function str(v) { return v == null || v === false ? '' : String(v); }
  function interp(text, scope) { return text.replace(ANY, (_, p) => str(get(scope, p))); }

  function renderChildren(src, scope, out) {
    for (const n of Array.from(src.childNodes)) renderNode(n, scope, out);
  }

  function renderNode(n, scope, out) {
    if (n.nodeType === 3) { out.appendChild(document.createTextNode(interp(n.nodeValue, scope))); return; }
    if (n.nodeType !== 1) return;
    const tag = n.localName;
    if (tag === 'template' && n.hasAttribute('data-for')) {
      const list = get(scope, n.getAttribute('data-for').match(EXACT)[1]) || [];
      const as = n.getAttribute('data-as');
      list.forEach((item, i) => { const s = Object.create(scope); s[as] = item; s.$index = i; renderChildren(n.content, s, out); });
      return;
    }
    if (tag === 'template' && n.hasAttribute('data-if')) {
      if (get(scope, n.getAttribute('data-if').match(EXACT)[1])) renderChildren(n.content, scope, out);
      return;
    }
    if (tag === 'dc-import') {
      const props = {};
      for (const a of Array.from(n.attributes)) {
        if (a.name === 'name' || a.name.startsWith('hint-')) continue;
        const m = a.value.match(EXACT);
        props[a.name] = m ? get(scope, m[1]) : a.value;
      }
      renderComponent(n.getAttribute('name'), props, out);
      return;
    }
    const el = n.cloneNode(false);
    let bindValue;
    for (const a of Array.from(n.attributes)) {
      if (a.name.startsWith('hint-')) { el.removeAttribute(a.name); continue; }
      if (!a.value.includes('{{')) continue;
      const m = a.value.match(EXACT);
      const orig = n.getAttribute(a.name);
      const lower = a.name.toLowerCase();
      if (lower.startsWith('on') && m) {
        el.removeAttribute(a.name);
        const fn = get(scope, m[1]);
        const ev = lower.slice(2);
        if (typeof fn === 'function') el.addEventListener(ev, fn);
        continue;
      }
      if (lower === 'value' && m) { el.removeAttribute(a.name); bindValue = get(scope, m[1]); el.dataset.bound = '1'; continue; }
      if (m) {
        const v = get(scope, m[1]);
        if (v === false || v == null) el.removeAttribute(a.name); else el.setAttribute(a.name, v === true ? '' : String(v));
      } else el.setAttribute(a.name, interp(orig, scope));
    }
    renderChildren(n, scope, el);
    if (bindValue !== undefined) el.value = str(bindValue);
    out.appendChild(el);
  }

  function renderComponent(name, props, out, inst) {
    const def = registry[name];
    if (!def) throw new Error('Unbekannte Komponente ' + name);
    const c = inst || new def.Component(props);
    c.props = props;
    renderChildren(def.tpl.content, c.renderVals(), out);
    return c;
  }

  function path(node, stop) {
    const p = [];
    while (node && node !== stop) { p.unshift(Array.prototype.indexOf.call(node.parentNode.childNodes, node)); node = node.parentNode; }
    return p;
  }

  function draw() {
    const host = document.getElementById('app');
    const active = document.activeElement && host.contains(document.activeElement) ? document.activeElement : null;
    const fpath = active ? path(active, host) : null;
    let sel = null;
    try { if (active && typeof active.selectionStart === 'number') sel = [active.selectionStart, active.selectionEnd]; } catch (e) {}
    const fields = Array.from(host.querySelectorAll('input,textarea,select')).map((f) => ({ v: f.value, c: f.checked, b: f.dataset.bound }));
    const frag = document.createDocumentFragment();
    root = renderComponent(rootName, rootProps, frag, root);
    host.replaceChildren(frag);
    const now = Array.from(host.querySelectorAll('input,textarea,select'));
    if (now.length === fields.length) now.forEach((f, i) => { if (!f.dataset.bound && !fields[i].b) { f.value = fields[i].v; f.checked = fields[i].c; } });
    if (fpath) {
      let n = host; for (const i of fpath) { n = n && n.childNodes[i]; }
      if (n && n.focus) { n.focus(); if (sel) try { n.setSelectionRange(sel[0], sel[1]); } catch (e) {} }
    }
  }

  window.DCLogic = DCLogic;
  window.DC = {
    define(name, factory) { registry[name] = { tpl: document.getElementById('tpl-' + name), Component: factory() }; },
    mount(name, props) { rootName = name; rootProps = props || {}; root = null; draw(); },
    reset(name, props) { if (name !== rootName) root = null; rootName = name; rootProps = props || {}; draw(); }
  };
})();
