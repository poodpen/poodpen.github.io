/* Thai Talk, Better Work: visual layer v0.5
   - ICONS: hand-drawn line icons (original, 24x24, stroke = currentColor)
   - mascot(): original SVG elephant "mascot" in a shop apron, 4 moods
   - scene(): illustrated store-shelf card around a vocabulary picture
   - emojify: swaps any emoji left in the page for Fluent Emoji Flat art (fe.js, MIT) */
(function(){
const P = {
  home:'<path d="M3.5 10.5 12 3.8l8.5 6.7"/><path d="M5.5 9v10.2c0 .7.5 1.2 1.2 1.2H10v-6h4v6h3.3c.7 0 1.2-.5 1.2-1.2V9"/>',
  map:'<path d="M9 4.5 3.8 6.6v13l5.2-2.1 6 2.1 5.2-2.1v-13L15 6.6z"/><path d="M9 4.5v13M15 6.6v13"/>',
  chart:'<path d="M4 20h16"/><rect x="5.5" y="11" width="3" height="6.5" rx="1"/><rect x="10.5" y="6.5" width="3" height="11" rx="1"/><rect x="15.5" y="13.5" width="3" height="4" rx="1"/>',
  user:'<circle cx="12" cy="8.3" r="3.8"/><path d="M4.8 20c.8-3.6 3.6-5.6 7.2-5.6s6.4 2 7.2 5.6"/>',
  sound:'<path d="M4 9.5h3.2L12 5.5v13l-4.8-4H4z"/><path d="M15.5 9a4.2 4.2 0 0 1 0 6M18.3 6.4a8 8 0 0 1 0 11.2"/>',
  slow:'<path d="M3 16.5h13.5c2.5 0 4-1.6 4-3.6 0-1.4-1-2.4-2.3-2.4-1 0-1.7.6-1.9 1.4"/><path d="M5 16.5c0-4.2 2.6-7.2 6.2-7.2 2.7 0 4.6 1.7 5.1 4"/><path d="M8.5 16.5c0-2.3 1.2-3.8 2.9-3.8"/><path d="M6.5 16.5v2.2M14.5 16.5v2.2"/>',
  mic:'<rect x="9" y="3.5" width="6" height="11" rx="3"/><path d="M5.8 11.5a6.2 6.2 0 0 0 12.4 0M12 17.7v3"/>',
  x:'<path d="M6 6l12 12M18 6 6 18"/>',
  check:'<path d="m4.5 12.5 4.8 4.8L19.5 7"/>',
  lock:'<rect x="5" y="10.5" width="14" height="10" rx="2.5"/><path d="M8.2 10.5V8a3.8 3.8 0 0 1 7.6 0v2.5"/>',
  play:'<path d="M8 5.5v13l10.5-6.5z" fill="currentColor"/>',
  refresh:'<path d="M19.5 12a7.5 7.5 0 1 1-2.2-5.3"/><path d="M19.5 4.5v4h-4"/>',
  arrow:'<path d="M5 12h14M13 6l6 6-6 6"/>',
  cloud:'<path d="M7 18.5h10.2a4 4 0 0 0 .6-7.9 5.8 5.8 0 0 0-11.2 1.4A3.3 3.3 0 0 0 7 18.5z"/>',
  logout:'<path d="M14 4.5H6.5A1.5 1.5 0 0 0 5 6v12a1.5 1.5 0 0 0 1.5 1.5H14"/><path d="M10 12h10M16.5 8.5 20 12l-3.5 3.5"/>',
  plus:'<path d="M12 5v14M5 12h14"/>',
  key:'<circle cx="8" cy="14.5" r="4"/><path d="m11 11.5 8-8M16.5 6l2.5 2.5"/>',
  book:'<path d="M4 5.5c2.8-1.2 5.5-1.2 8 .8 2.5-2 5.2-2 8-.8v13c-2.8-1.2-5.5-1.2-8 .8-2.5-2-5.2-2-8-.8z"/><path d="M12 6.3v13"/>',
  target:'<circle cx="12" cy="12" r="8"/><circle cx="12" cy="12" r="4"/><circle cx="12" cy="12" r=".8" fill="currentColor"/>',
  sparkle:'<path d="M12 3.5c.6 4.4 2.1 5.9 6.5 6.5-4.4.6-5.9 2.1-6.5 6.5-.6-4.4-2.1-5.9-6.5-6.5 4.4-.6 5.9-2.1 6.5-6.5z"/><path d="M18.5 15.5c.2 1.6.8 2.2 2.4 2.4-1.6.2-2.2.8-2.4 2.4-.2-1.6-.8-2.2-2.4-2.4 1.6-.2 2.2-.8 2.4-2.4z"/>',
  download:'<path d="M12 4v11M7.5 10.5 12 15l4.5-4.5"/><path d="M4.5 15v3.5A1.5 1.5 0 0 0 6 20h12a1.5 1.5 0 0 0 1.5-1.5V15"/>',
  upload:'<path d="M12 15V4M7.5 8.5 12 4l4.5 4.5"/><path d="M4.5 15v3.5A1.5 1.5 0 0 0 6 20h12a1.5 1.5 0 0 0 1.5-1.5V15"/>',
  trash:'<path d="M4.5 7h15M9.5 7V4.8h5V7M6.5 7l1 13h9l1-13"/>',
  search:'<circle cx="10.5" cy="10.5" r="6"/><path d="m15 15 5 5"/>',
  users:'<circle cx="9" cy="8.5" r="3.3"/><path d="M3 19c.6-3 2.9-4.8 6-4.8s5.4 1.8 6 4.8"/><path d="M15.5 5.6a3.2 3.2 0 0 1 0 6M17.5 14.6c1.8.6 3 2.1 3.5 4.4"/>',
  bolt:'<path d="M13 3 5.5 13.5H12L11 21l7.5-10.5H12z"/>',
  chev:'<path d="m9 5.5 6.5 6.5L9 18.5"/>',
  flame:'<path d="M12 21c-3.9 0-6.5-2.6-6.5-6.2 0-3.6 2.7-5.5 3.6-8.8 2 1.2 2.7 3 2.6 4.7 1-.7 1.9-2.2 1.9-4.2 3 2.1 4.9 5.2 4.9 8.3 0 3.6-2.6 6.2-6.5 6.2z" fill="currentColor" stroke="none"/><path d="M12 20.5c-1.7 0-2.8-1.1-2.8-2.7 0-1.7 1.4-2.5 1.9-4 1.6 1 3.7 2.2 3.7 4 0 1.6-1.1 2.7-2.8 2.7z" fill="#ffe08a" stroke="none"/>',
  gem:'<path d="M7 4.5h10l3.5 5L12 20 3.5 9.5z" fill="currentColor" stroke="none"/><path d="M3.5 9.5h17M9.5 4.5 8 9.5l4 10.5 4-10.5-1.5-5" stroke="#fff" stroke-opacity=".55" stroke-width="1.2"/>',
  chat:'<path d="M4 5.5A2.5 2.5 0 0 1 6.5 3h11A2.5 2.5 0 0 1 20 5.5v8a2.5 2.5 0 0 1-2.5 2.5H10l-4.5 4v-4h0A1.5 1.5 0 0 1 4 14.5z"/><path d="M8 8.5h8M8 12h5"/>',
  expand:'<path d="M14 4h6v6M10 20H4v-6M20 4l-7 7M4 20l7-7"/>',
  staro:'<path d="m12 3.3 2.7 5.6 6.1.8-4.5 4.3 1.1 6.1L12 17.2l-5.4 2.9 1.1-6.1-4.5-4.3 6.1-.8z"/>',
  star:'<path d="m12 3.3 2.7 5.6 6.1.8-4.5 4.3 1.1 6.1L12 17.2l-5.4 2.9 1.1-6.1-4.5-4.3 6.1-.8z" fill="currentColor"/>',
  trophy:'<path d="M7.5 4.5h9v4.8a4.5 4.5 0 0 1-9 0z"/><path d="M7.5 6.5H4.5c0 2.6 1.3 4 3.3 4.2M16.5 6.5h3c0 2.6-1.3 4-3.3 4.2M12 13.8v3.2M8.5 20h7l-.8-3h-5.4z"/>',
};
window.icon = (n, cls="") => `<svg class="i ${cls}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${P[n]||""}</svg>`;

/* -------- mascot: an original white shop cat in a red staff polo, 4 moods -------- */
window.mascot = (mood="happy", size=72) => {
  const O="#cfd6e2", INK="#1d2433";
  const eyes = {
    happy:`<g class="eye"><ellipse cx="47" cy="51" rx="5.2" ry="6.6" fill="${INK}"/><ellipse cx="73" cy="51" rx="5.2" ry="6.6" fill="${INK}"/><circle cx="48.8" cy="48.4" r="2" fill="#fff"/><circle cx="74.8" cy="48.4" r="2" fill="#fff"/></g>`,
    cheer:`<path d="M41 52q6-8 12 0M67 52q6-8 12 0" stroke="${INK}" stroke-width="3.4" fill="none" stroke-linecap="round"/>`,
    sad:`<g class="eye"><ellipse cx="47" cy="53" rx="4.4" ry="5.4" fill="${INK}"/><ellipse cx="73" cy="53" rx="4.4" ry="5.4" fill="${INK}"/></g><path d="M40 45l11-3.5M80 45l-11-3.5" stroke="${INK}" stroke-width="2.6" stroke-linecap="round"/>`,
    think:`<g class="eye"><ellipse cx="48" cy="49" rx="5" ry="6.4" fill="${INK}"/><ellipse cx="74" cy="49" rx="5" ry="6.4" fill="${INK}"/><circle cx="50" cy="46" r="1.9" fill="#fff"/><circle cx="76" cy="46" r="1.9" fill="#fff"/></g>`,
  }[mood] || "";
  const arm=(x1,y1,x2,y2)=>`<path d="M${x1} ${y1}L${x2} ${y2}" stroke="${O}" stroke-width="11" stroke-linecap="round"/><path d="M${x1} ${y1}L${x2} ${y2}" stroke="#fff" stroke-width="8" stroke-linecap="round"/>`;
  const star=(x,y)=>`<path d="M${x} ${y}l2.5 4.6 5 .8-3.6 3.5.9 5-4.8-2.4-4.4 2.4.8-5-3.6-3.5 5-.8z" fill="#ffc20e"/>`;
  const arms = mood==="cheer"
    ? arm(38,88,24,70)+arm(82,88,96,70)+'<ellipse cx="36" cy="86" rx="7" ry="6" fill="#d7141e"/><ellipse cx="84" cy="86" rx="7" ry="6" fill="#d7141e"/>'+star(18,58)+star(102,58)
    : arm(36,90,30,104)+arm(84,90,90,104)+'<ellipse cx="36" cy="87" rx="7" ry="6" fill="#d7141e"/><ellipse cx="84" cy="87" rx="7" ry="6" fill="#d7141e"/>';
  const mouth = mood==="sad"
    ? `<path d="M55 70q5-3.5 10 0" stroke="${INK}" stroke-width="2.2" fill="none" stroke-linecap="round"/>`
    : mood==="cheer" ? `<path d="M54 64q6 9 12 0z" fill="#e5484d" stroke="${INK}" stroke-width="2" stroke-linejoin="round"/>`
    : `<path d="M54 64q3 4 6 0q3 4 6 0" stroke="${INK}" stroke-width="2.2" fill="none" stroke-linecap="round"/>`;
  return `<svg class="mascot-svg cat mood-${mood}" width="${size}" height="${size}" viewBox="0 0 120 124" role="img" aria-label="mascot">
  <ellipse cx="60" cy="119" rx="30" ry="4" fill="${INK}" opacity=".12"/>
  <g class="m-body">
   ${mood==="cheer"?"":arms}
   <path d="M38 84q0-6 6-7h32q6 1 6 7v24q0 9-9 9H47q-9 0-9-9z" fill="#d7141e"/>
   <path d="M50 77l10 9 10-9" fill="#b8101a"/><path d="M50 77l-5 7 9 3 6-1zM70 77l5 7-9 3-6-1z" fill="#ee2b34" stroke="#b8101a" stroke-width="1"/>
   <path d="M60 86v12" stroke="#b8101a" stroke-width="1.4"/><circle cx="60" cy="90" r="1.5" fill="#fff"/><circle cx="60" cy="95.5" r="1.5" fill="#fff"/>
   <rect x="66" y="93" width="11" height="10" rx="2" fill="none" stroke="#b8101a" stroke-width="1.4"/>
   <ellipse cx="49" cy="117" rx="8.5" ry="4.6" fill="#fff" stroke="${O}" stroke-width="1.5"/><ellipse cx="71" cy="117" rx="8.5" ry="4.6" fill="#fff" stroke="${O}" stroke-width="1.5"/>
  </g>
  <g class="m-head">
   <g class="ear-l"><path d="M28 42 33 9q1-4 4-1l19 20z" fill="#fff" stroke="${O}" stroke-width="1.6" stroke-linejoin="round"/><path d="M33 36 36 16 48 28z" fill="#ff8fa3"/></g>
   <g class="ear-r"><path d="M92 42 87 9q-1-4-4-1L64 28z" fill="#fff" stroke="${O}" stroke-width="1.6" stroke-linejoin="round"/><path d="M87 36 84 16 72 28z" fill="#ff8fa3"/></g>
   <ellipse cx="60" cy="52" rx="35" ry="29" fill="#fff" stroke="${O}" stroke-width="1.6"/>
   <path d="M33 38q8-10 20-11" stroke="#eef1f6" stroke-width="4" fill="none" stroke-linecap="round"/>
   ${eyes}
   <path d="M56.5 59.5h7q1.5 0 .6 1.4l-2.7 3q-.9 1-1.8 0l-2.7-3q-.9-1.4.6-1.4z" fill="${INK}"/>
   ${mouth}
   <ellipse cx="39" cy="62" rx="5.5" ry="3.3" fill="#ff8fa3" opacity=".45"/><ellipse cx="81" cy="62" rx="5.5" ry="3.3" fill="#ff8fa3" opacity=".45"/>
   <path d="M30 58l-9-2M30 62.5l-9 1.5M90 58l9-2M90 62.5l9 1.5" stroke="${O}" stroke-width="1.6" stroke-linecap="round"/>
  </g>${mood==="cheer"?`<g class="m-arms">${arms}</g>`:""}</svg>`;
};

/* -------- illustrated store scene behind a vocabulary picture -------- */
const TONES=[["#fde8e9","#f9c5c8"],["#e5eefb","#c6d8f5"],["#fff5d6","#ffe39a"],["#e3f4f4","#bfe5e5"],["#efe9fb","#d9cdf5"]];
window.scene = (emo, tone=0, big=true) => {
  const [a,b]=TONES[tone%TONES.length];
  return `<div class="scene ${big?"big":""}" style="--sa:${a};--sb:${b}">
   <svg class="scene-bg" viewBox="0 0 200 150" preserveAspectRatio="none" aria-hidden="true">
     <rect x="14" y="22" width="172" height="6" rx="3" fill="#fff" opacity=".7"/>
     <rect x="14" y="70" width="172" height="6" rx="3" fill="#fff" opacity=".7"/>
     <g opacity=".35"><rect x="22" y="6" width="16" height="16" rx="3" fill="${b}"/><rect x="42" y="10" width="12" height="12" rx="3" fill="#fff"/><rect x="150" y="4" width="14" height="18" rx="3" fill="#fff"/><rect x="168" y="9" width="12" height="13" rx="3" fill="${b}"/>
     <rect x="24" y="50" width="12" height="20" rx="3" fill="#fff"/><rect x="40" y="56" width="16" height="14" rx="3" fill="${b}"/><rect x="146" y="52" width="16" height="18" rx="3" fill="${b}"/><rect x="166" y="58" width="12" height="12" rx="3" fill="#fff"/></g>
     <rect x="0" y="118" width="200" height="32" fill="#fff" opacity=".45"/>
     <rect x="150" y="98" width="34" height="18" rx="4" fill="#fff"/><rect x="155" y="104" width="20" height="3" rx="1.5" fill="#ffb020"/><rect x="155" y="109" width="13" height="3" rx="1.5" fill="#cbd5e1"/>
   </svg>
   <div class="scene-art">${emo}</div><i class="scene-shadow"></i></div>`;
};

/* -------- emoji -> Fluent Emoji Flat art -------- */
const RE=/(?:[\u{1F000}-\u{1FAFF}☀-➿⭐⬆↔-⇿])(?:[️‍\u{1F3FB}-\u{1F3FF}\u{1F000}-\u{1FAFF}♀♂])*/gu;
const SKIP={SCRIPT:1,STYLE:1,TEXTAREA:1,INPUT:1,TITLE:1,OPTION:1};
function fix(root){
  if(!window.FE) return;
  const w=document.createTreeWalker(root, NodeFilter.SHOW_TEXT, {acceptNode:n=>{
    for(let p=n.parentNode;p&&p!==document;p=p.parentNode){ if(SKIP[p.nodeName]||(p.classList&&p.classList.contains("noemo"))) return NodeFilter.FILTER_REJECT; if(p===root) break; }
    RE.lastIndex=0; return RE.test(n.nodeValue)?NodeFilter.FILTER_ACCEPT:NodeFilter.FILTER_SKIP; }});
  const list=[]; while(w.nextNode()) list.push(w.currentNode);
  list.forEach(n=>{
    const s=n.nodeValue; let last=0, any=false; const frag=document.createDocumentFragment();
    s.replace(RE,(m,off)=>{ const k=m.replace(/️/g,""); const svg=FE[k]; if(!svg) return m;
      any=true; if(off>last) frag.appendChild(document.createTextNode(s.slice(last,off)));
      const sp=document.createElement("span"); sp.className="fe"; sp.setAttribute("role","img"); sp.setAttribute("aria-label",m); sp.innerHTML=svg; frag.appendChild(sp);
      last=off+m.length; return m; });
    if(!any) return; if(last<s.length) frag.appendChild(document.createTextNode(s.slice(last)));
    n.parentNode.replaceChild(frag,n);
  });
}
window.emojify=fix;
const mo=new MutationObserver(ms=>{ for(const m of ms){ if(m.type==="characterData"){ if(m.target.parentNode) fix(m.target.parentNode); } else m.addedNodes.forEach(n=>{ if(n.nodeType===1) fix(n); else if(n.nodeType===3&&n.parentNode) fix(n.parentNode); }); } });
function start(){ fix(document.body); mo.observe(document.body,{childList:true,subtree:true,characterData:true}); }
if(document.body) start(); else document.addEventListener("DOMContentLoaded",start);
})();
