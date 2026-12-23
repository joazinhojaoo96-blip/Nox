const $ = id => document.getElementById(id);
const db = browser.storage.local;
let editing, original;
function warn(error) { $("notice").textContent = error.message || String(error); }
function button(text, action) {
  const b = document.createElement("button");
  b.textContent = text;
  b.onclick = () => action().catch(warn);
  return b;
}
async function list() {
  $("editor").hidden = true;
  $("library").hidden = false;
  $("add").hidden = false;
  $("notice").textContent = "";
  const items = $("list");
  items.replaceChildren();
  for (const [key,s] of Object.entries(await db.get(null))) {
    if (!key.startsWith("script-")) continue;
    const row = document.createElement("article");
    row.append(button(s.name + "  ›", async () => edit(s,key)),
      button(s.enabled ? "✓ Ativo" : "Desativado", async () => {
        await db.set({[key]:{...s,enabled:!s.enabled}});
        await list();
      }),
      button("Excluir", async () => {
        if (!confirm("Excluir " + s.name + "?")) return;
        await db.remove(key);
        await list();
      }));
    items.append(row);
  }
  if (!items.childElementCount) items.textContent = "Abra um .js no Safari ou toque em ＋ Novo para colar um script.";
}
function preview() {
  $("save").disabled = true;
  $("template").hidden = $("code").value.includes("==UserScript==");
  try {
    const s = inspectScript($("code").value);
    $("title").textContent = s.name + (s.version ? " · v" + s.version : "");
    $("scope").textContent = s.include.map(r=>"✓ "+r).concat(s.exclude.map(r=>"− "+r)).join("\n");
    $("save").disabled = false;
  } catch(e) {
    $("title").textContent = "Revise o cabeçalho";
    $("scope").textContent = e.message;
  }
}
function edit(s={}, key=null) {
  editing = key;
  original = s;
  $("library").hidden = $("add").hidden = true;
  $("editor").hidden = false;
  $("notice").textContent = "";
  $("source").textContent = s.source || "Código local";
  $("code").value = s.code || "";
  $("save").textContent = key ? "Salvar" : "Instalar";
  preview();
}
$("download").onclick = () => {
  const link = document.createElement("a");
  link.href = URL.createObjectURL(new Blob([$("code").value], {type:"text/javascript;charset=utf-8"}));
  link.download = "Nox.user.js";
  document.body.append(link);
  link.click();
  link.remove();
  setTimeout(() => URL.revokeObjectURL(link.href), 30000);
};
$("template").onclick = () => {
  $("code").value = "// ==UserScript==\n// @name Meu script\n// @match https://example.com/*\n// @grant none\n// ==/UserScript==\n" + $("code").value;
  preview();
};
$("add").onclick = () => edit();
$("import").onclick = () => $("file").click();
$("file").onchange = async () => {
  const file = $("file").files[0];
  $("file").value = "";
  if (!file) return;
  try {
    if (!/\.js$/i.test(file.name) || file.size > 2000000) throw Error("Selecione um .js de até 2 MB.");
    const code = new TextDecoder("utf-8", {fatal:true}).decode(await file.arrayBuffer());
    inspectScript(code);
    edit({code, source:file.name});
  } catch (e) { warn(e); }
};
$("cancel").onclick = () => list().catch(warn);
$("code").oninput = preview;
$("save").onclick = async () => {
  try {
    const s = inspectScript($("code").value);
    const key = editing || "script-" + crypto.randomUUID();
    $("save").disabled = true;
    await db.set({[key]:{...s,enabled:original.enabled ?? true,source:original.source || "Código local"}});
    await list();
    $("notice").textContent = "Salvo. Abra ou recarregue o site para testar.";
  } catch(e) { warn(e); preview(); }
};
async function start() {
  const token = location.hash.slice(1);
  if (!/^draft-[a-f0-9-]+$/.test(token)) return list();
  const draft = (await db.get(token))[token];
  await db.remove(token);
  if (!draft || draft.expires < Date.now()) {
    await list();
    throw Error("A revisão expirou. Abra o arquivo de novo.");
  }
  edit(draft);
}
start().catch(warn);
