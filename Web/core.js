function fileURL(url) {
  return /^https?:$/.test(url.protocol) && /\.js$/i.test(url.pathname);
}
function parseRule(rule) {
  const m = /^(\*|https?):\/\/(\*|(?:\*\.)?[a-z0-9.-]+)(\/\S*)$/i.exec(rule);
  if (!m) throw Error("Regra não suportada • " + rule);
  return m;
}
function matches(rule, url) {
  const [, protocol, host, path] = parseRule(rule);
  if (!/^https?:$/.test(url.protocol) || (protocol !== "*" && protocol + ":" !== url.protocol)) return false;
  const domain = host.toLowerCase();
  if (domain !== "*" && domain !== url.hostname &&
    !(domain.startsWith("*.") && (url.hostname === domain.slice(2) || url.hostname.endsWith(domain.slice(1))))) return false;
  const parts = path.split("*");
  const value = url.pathname + url.search;
  if (parts.length === 1) return value === path;
  if (!value.startsWith(parts[0]) || !value.endsWith(parts.at(-1))) return false;
  let pos = parts[0].length;
  for (const part of parts.slice(1,-1)) {
    const index = value.indexOf(part, pos);
    if (index < 0) return false;
    pos = index + part.length;
  }
  return pos <= value.length - parts.at(-1).length;
}
function inspectScript(code) {
  if (!code.trim() || code.length > 500000) throw Error("Use de 1 a 500 mil caracteres.");
  const block = code.match(/^\s*\/\/\s*==UserScript==\s*$([\s\S]*?)^\/\/\s*==\/UserScript==\s*$/m);
  if (!block) throw Error("Adicione um cabeçalho ==UserScript== com @name e @match.");
  const meta = Object.create(null);
  for (const line of block[1].split("\n")) {
    const field = line.match(/^\s*\/\/\s*@([\w:-]+)\s*(.*?)\s*$/);
    if (field) (meta[field[1]] ??= []).push(field[2]);
  }
  if (!meta.name?.[0] || !meta.match?.length) throw Error("Informe @name e @match.");
  for (const key of Object.keys(meta)) {
    if (!["name","match","exclude-match","exclude","description","grant","version","author","namespace","license","noframes","run-at","icon","homepage","homepageURL","updateURL","downloadURL","supportURL"].includes(key))
      throw Error("Diretiva não suportada • @" + key);
  }
  if (meta.grant?.some(g => g !== "none")) throw Error("Somente @grant none é aceito.");
  if (meta["run-at"]?.some(t => t !== "document-end")) throw Error("Somente document-end é aceito.");
  const exclude = [...(meta.exclude || []), ...(meta["exclude-match"] || [])];
  [...meta.match,...exclude].forEach(parseRule);
  return {name:meta.name[0], version:meta.version?.[0], include:meta.match, exclude, code};
}
function applies(script, url) {
  return script.enabled && script.include.some(r=>matches(r,url)) && !script.exclude.some(r=>matches(r,url));
}
if (typeof module !== "undefined") module.exports = {fileURL, inspectScript, applies};
