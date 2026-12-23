(async () => {
  const url = new URL(location.href);
  if (fileURL(url)) {
    if (!document.body || /html|xml/i.test(document.contentType)) return;
    const code = (document.querySelector("pre") || document.body).textContent;
    const box = document.createElement("div");
    box.style.cssText = "position:fixed;bottom:max(20px,env(safe-area-inset-bottom));right:16px;z-index:2147483647";
    const root = box.attachShadow({mode:"closed"});
    const button = document.createElement("button");
    button.style.cssText = "background:#100635;color:#56ffbd;font:600 17px system-ui;border:1px solid #56ffbd;border-radius:32px;padding:15px 22px;box-shadow:0 6px 24px #0004;cursor:pointer";
    button.textContent = "↓  Baixar no Nox";
    button.onclick = async event => {
      if (!event.isTrusted) return;
      if (code.length > 500000) { button.textContent = "Limite de 500 mil caracteres"; return; }
      button.disabled = true;
      try {
        if (!await browser.runtime.sendMessage({type:"review",code})) throw Error();
      } catch { button.textContent = "Falha • Tentar novamente"; }
      finally { button.disabled = false; }
    };
    root.append(button);
    document.body.append(box);
    return;
  }
  const data = await browser.storage.local.get(null);
  for (const [key, script] of Object.entries(data)) {
    if (!key.startsWith("script-") || !applies(script, url)) continue;
    const tag = document.createElement("script");
    tag.textContent = "(function(){\n" + script.code + "\n}).call(window);";
    document.documentElement.append(tag);
    tag.remove();
  }
})().catch(error => console.warn("Nox",error));
