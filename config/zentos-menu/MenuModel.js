.pragma library

function stripJsonc(raw) {
  var out = "";
  var inStr = false;
  var esc = false;
  var line = false;
  var block = false;
  for (var i = 0; i < raw.length; i++) {
    var c = raw[i];
    var n = i + 1 < raw.length ? raw[i + 1] : "";
    if (line) { if (c === "\n") { line = false; out += c; } continue; }
    if (block) { if (c === "*" && n === "/") { block = false; i++; } continue; }
    if (inStr) {
      out += c;
      if (esc) esc = false;
      else if (c === "\\") esc = true;
      else if (c === '"') inStr = false;
      continue;
    }
    if (c === '"') { inStr = true; out += c; continue; }
    if (c === "/" && n === "/") { line = true; i++; continue; }
    if (c === "/" && n === "*") { block = true; i++; continue; }
    out += c;
  }
  // remove trailing commas
  return out.replace(/,\s*([}\]])/g, "$1");
}

function parseMenu(raw) {
  var text = stripJsonc(String(raw || ""));
  var obj = JSON.parse(text);
  var items = obj.items && typeof obj.items === "object" ? obj.items : obj;
  var title = obj.title || "ZentrOS";
  var map = {};
  var order = [];
  // root
  map.root = { id: "root", parent: "", label: title, icon: "", action: "", description: "", title: "", kind: "menu" };
  order.push("root");

  for (var id in items) {
    if (!items.hasOwnProperty(id)) continue;
    var v = items[id] || {};
    if (typeof v !== "object") continue;
    var parent = v.parent;
    if (parent === undefined || parent === null || parent === "") {
      parent = id.indexOf(".") >= 0 ? id.substring(0, id.lastIndexOf(".")) : "root";
    }
    if (id === "root") parent = "";
    var entry = {
      id: id,
      parent: parent,
      label: v.label || id,
      icon: v.icon || "",
      action: v.action || "",
      description: v.description || "",
      title: v.title || "",
      kind: v.action ? "action" : "menu"
    };
    map[id] = entry;
    order.push(id);
  }
  return { title: title, items: map, order: order };
}

function children(model, parentId) {
  var out = [];
  for (var i = 0; i < model.order.length; i++) {
    var id = model.order[i];
    var it = model.items[id];
    if (it && it.parent === parentId) out.push(it);
  }
  return out;
}

function hasChildren(model, id) {
  for (var i = 0; i < model.order.length; i++) {
    var it = model.items[model.order[i]];
    if (it && it.parent === id) return true;
  }
  return false;
}

function getItem(model, id) {
  return model.items[id] || null;
}

function breadcrumb(model, stack) {
  var parts = [];
  for (var i = 0; i < stack.length; i++) {
    var it = getItem(model, stack[i]);
    parts.push(it ? it.label : stack[i]);
  }
  return parts.join("  ›  ");
}

function filterItems(items, query) {
  if (!query || !query.trim()) return items;
  var q = query.toLowerCase();
  var out = [];
  for (var i = 0; i < items.length; i++) {
    var it = items[i];
    var hay = ((it.label || "") + " " + (it.description || "") + " " + (it.id || "")).toLowerCase();
    if (hay.indexOf(q) !== -1) out.push(it);
  }
  return out;
}
