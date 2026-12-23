const test = require('node:test');
const assert = require('node:assert/strict');
const {fileURL, inspectScript, applies} = require('../Web/core');
const sample = require('node:fs').readFileSync('example.user.js','utf8');
const script = {...inspectScript(sample),enabled:true};
const run = (url,s=script)=>applies(s,new URL(url));
test("direct scripts",()=>{
  assert(fileURL(new URL('https://a.com/b.user.JS?version=1')));
  assert(fileURL(new URL('https://a.com/b.js')));
  assert(!fileURL(new URL('https://a.com/?b.js')));
});
test("exact scope",()=>{
  assert(run("https://example.com/?x"));
  assert(!run("http://example.com/"));
  assert(!run("https://example.com.evil.org/"));
  assert(!run("https://example.com/",{...script,enabled:false}));
});
test("subdomains and exclusions",()=>{
  const s = {...script,include:["*://*.example.com/doc*"],exclude:["*://*.example.com/docs/private*"]};
  assert(run("https://a.example.com/docs",s));
  assert(!run("https://a.example.com/docs/private",s));
  assert(!run("https://badexample.com/docs",s));
});
test("reject invalid or privileged scripts",()=>{
  for(const code of ["alert(1)",sample.replace("none","GM_download"),sample.replace("@match","@include"),sample.replace("https:","file:")])
    assert.throws(()=>inspectScript(code));
});
