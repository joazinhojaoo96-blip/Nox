// ==UserScript==
// @name         Nox • Modo noturno
// @match        https://example.com/*
// @version      1.0
// @grant        none
// ==/UserScript==
document.documentElement.style.colorScheme = "dark";
document.body.style.background = "#101328";
document.body.style.color = "#9afad8";
document.querySelector("h1")?.prepend("☾ ");
