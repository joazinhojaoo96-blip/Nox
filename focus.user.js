// ==UserScript==
// @name Destaque de links
// @version 1.0
// @match https://example.com/*
// @grant none
// ==/UserScript==
const style = document.createElement("style");
style.textContent = "a:focus-visible { outline: 3px solid #008e7a; outline-offset: 4px; }";
document.head.append(style);
