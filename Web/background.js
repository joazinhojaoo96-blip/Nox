browser.runtime.onMessage.addListener((message, sender) => {
  if (message.type !== "review" || !sender.tab || sender.frameId > 0) return;
  const url = new URL(sender.url || sender.tab.url);
  if (!/^https?:$/.test(url.protocol) || !/\.js$/i.test(url.pathname) ||
      typeof message.code !== "string" || message.code.length > 500000) return;
  return (async () => {
    const token = "draft-" + crypto.randomUUID();
    const db = browser.storage.local;
    const data = await db.get(null);
    await db.remove(Object.keys(data).filter(k => k.startsWith("draft-") && data[k].expires < Date.now()));
    await db.set({[token]:{code:message.code, source:url.origin + url.pathname, expires:Date.now()+600000}});
    await browser.tabs.create({url:browser.runtime.getURL("panel.html") + "#" + token});
    return true;
  })();
});
