// Interactive recreation of the Jotter main window for the project page. Made-up notes, kept in memory only:
// nothing is recorded, played, sent or stored. Behaviour follows Zytrel/Jotter (MainWindow, Strings, WaveFade).
(function(){
const root=document.getElementById("jotter-demo");
if(!root)return;

const S={
 en:{search:"Search notes and transcripts",head:"AUDIO NOTES",unread:"Unread {0}",starOnly:"Show starred notes only",long:"Recordings of 2 minutes or more",add:"Add audio files",denoise:"Remove noise",denoised:"Noise removed",today:"Today",yesterday:"Yesterday",month:"This month",year:"This year",older:"Older",
  retr:"Re-transcribe",del:"Delete",delQ:"Move “{0}” to the Recycle Bin?",delYes:"Move to Recycle Bin",cancel:"Cancel",dont:"Don't ask again",starred:"This note is starred. Remove the star to delete it.",
  norm:"Normalize volume",normed:"Volume normalized",save:"Save changes",proc:"Processing: off",procOn:"Transcribing {0}",auto:"Auto-transcribe",folder:"C:\\Voice Notes",
  recording:"Recording…",paused:"Paused",newRec:"New recording",discard:"Discard this recording? It cannot be restored.",discardYes:"Discard",none:"No notes found",empty:"No note selected",
  recorded:"Recorded",length:"Length",file:"File",na:"Not part of this demo.",waiting:"Waiting. Switch on auto-transcribe.",reDone:"Transcript created again.",back:"Back to the list",
  theme:"Light or dark",settings:"Settings",info:"Info",play:"Play or pause",speed:"Playback speed",mic:"Start recording",pause:"Pause or resume",stop:"Stop and save",
  hint:"Interactive demo with made-up notes. Playback is silent, the microphone is not used.",reset:"Reset demo",label:"Interactive demo of the Jotter window",
  newTitle:"A new idea",newText:"This note was made in the demo. In the real app Whisper writes down what you said, right on your computer, and a small local model gives it a short title."},
 de:{search:"Notizen und Transkripte durchsuchen",head:"AUDIO NOTES",unread:"Ungelesen {0}",starOnly:"Nur Notizen mit Stern anzeigen",long:"Aufnahmen ab 2 Minuten",add:"Audiodateien hinzufügen",denoise:"Rauschen entfernen",denoised:"Rauschen entfernt",today:"Heute",yesterday:"Gestern",month:"Dieser Monat",year:"Dieses Jahr",older:"Älter",
  retr:"Retranskribieren",del:"Löschen",delQ:"„{0}“ in den Papierkorb verschieben?",delYes:"In den Papierkorb",cancel:"Abbrechen",dont:"Nicht mehr fragen",starred:"Diese Notiz hat einen Stern. Zum Löschen zuerst den Stern entfernen.",
  norm:"Lautstärke normalisieren",normed:"Lautstärke normalisiert",save:"Änderungen speichern",proc:"Verarbeitung: aus",procOn:"Transkribiere {0}",auto:"Auto-Transkription",folder:"C:\\Sprachnotizen",
  recording:"Aufnahme läuft…",paused:"Pausiert",newRec:"Neue Aufnahme",discard:"Diese Aufnahme verwerfen? Sie kann nicht wiederhergestellt werden.",discardYes:"Verwerfen",none:"Keine Notizen gefunden",empty:"Keine Notiz ausgewählt",
  recorded:"Aufgenommen",length:"Länge",file:"Datei",na:"Nicht Teil dieser Demo.",waiting:"Wartet. Auto-Transkription einschalten.",reDone:"Transkript neu erstellt.",back:"Zurück zur Liste",
  theme:"Hell oder dunkel",settings:"Einstellungen",info:"Info",play:"Abspielen oder anhalten",speed:"Wiedergabetempo",mic:"Aufnahme starten",pause:"Pausieren oder fortsetzen",stop:"Stoppen und speichern",
  hint:"Interaktive Demo mit erfundenen Notizen. Die Wiedergabe ist stumm, das Mikrofon wird nicht benutzt.",reset:"Demo zurücksetzen",label:"Interaktive Demo des Jotter-Fensters",
  newTitle:"Eine neue Idee",newText:"Diese Notiz ist in der Demo entstanden. In der echten App schreibt Whisper direkt auf deinem Rechner mit, was du gesagt hast, und ein kleines lokales Modell vergibt einen kurzen Titel."}
};

// group, date, time, seconds, star, unread, [title, text] per language
const DATA=()=>[
 ["today","2026-12-25","09:15",24,1,0,["Call the dentist","Remember to call the dentist this morning and move the appointment from Friday to the following week. Ask for a slot in the afternoon, because the mornings are full with the Monday meetings. And bring the insurance card this time."],["Zahnarzt anrufen","Heute Morgen beim Zahnarzt anrufen und den Termin von Freitag auf die nächste Woche verschieben. Am besten einen Termin am Nachmittag erfragen, weil die Vormittage wegen der Montagsrunde voll sind. Und diesmal die Versichertenkarte nicht vergessen."]],
 ["today","2026-12-25","07:52",18,0,1,["Idea for the team newsletter","A short column where someone shows one tool that saves them time. Start with the shortcut (“short cut”?) list, and ask Sam whether they want to write the first one."],["Idee für den Team-Newsletter","Eine kurze Rubrik, in der jemand ein Werkzeug zeigt, das Zeit spart. Mit den Tastenkürzeln („Tasten Kürze“?) anfangen und Sam fragen, ob die erste Folge von Sam kommen kann."]],
 ["yesterday","2026-12-24","18:40",31,0,1,["Packing list for the trip","Passport, the charger for the watch, two warm sweaters, the rain jacket and the small camera. Print the train tickets, just in case."],["Packliste für die Reise","Reisepass, das Ladegerät für die Uhr, zwei warme Pullover, die Regenjacke und die kleine Kamera. Die Zugtickets zur Sicherheit ausdrucken."]],
 ["month","2026-12-17","19:30",17,1,0,["Book recommendation","The novel about the lighthouse keeper that was mentioned at dinner. Look for it at the library first."],["Buchempfehlung","Der Roman über den Leuchtturmwärter, von dem beim Abendessen die Rede war. Erst in der Bücherei danach schauen."]],
 ["month","2026-12-15","09:05",142,0,0,["Meeting prep Monday","Collect the open questions, bring the numbers from last week and suggest a shorter agenda. Thirty minutes should be enough."],["Vorbereitung Montagsmeeting","Offene Fragen sammeln, die Zahlen der letzten Woche mitbringen und eine kürzere Tagesordnung vorschlagen. Dreißig Minuten sollten reichen."]],
 ["year","2026-10-14","08:32",12,0,0,["Grocery list for the weekend","Eggs, oat milk, lemons, fresh basil, bread from the corner bakery."],["Einkaufsliste fürs Wochenende","Eier, Hafermilch, Zitronen, frisches Basilikum, Brot vom Bäcker an der Ecke."]],
 ["older","2025-11-02","11:00",27,0,0,["Ideas for the garden","A raised bed next to the shed, strawberries along the fence, and finally a water barrel under the gutter."],["Ideen für den Garten","Ein Hochbeet neben dem Schuppen, Erdbeeren am Zaun entlang und endlich eine Regentonne unter die Dachrinne."]]
].map((d,i)=>({id:i,group:d[0],date:d[1],time:d[2],secs:d[3],star:!!d[4],unread:!!d[5],norm:false,clean:false,pending:false,en:{title:d[6][0],text:d[6][1]},de:{title:d[7][0],text:d[7][1]}}));

const svg=(d,w,h,vw,vh,extra)=>`<svg width="${w}" height="${h}" viewBox="0 0 ${vw} ${vh}" aria-hidden="true"${extra||""}><path d="${d}"/></svg>`;
const STAR="M12,2 L15.09,8.63 L22,9.24 L16.54,13.97 L18.18,21 L12,17.27 L5.82,21 L7.46,13.97 L2,9.24 L9.19,8.63 Z";
const starSvg=(w)=>svg(STAR,w,w,24,23);
const BIN="M1,3.5 H13 M4.8,3.5 V1 H9.2 V3.5 M2.6,3.5 L3.4,14 H10.6 L11.4,3.5 M5.6,6.5 V11 M8.4,6.5 V11";
const SUN="M11.2,8 A3.2,3.2 0 1 1 4.8,8 A3.2,3.2 0 1 1 11.2,8 M8,.8 V2.2 M8,13.8 V15.2 M.8,8 H2.2 M13.8,8 H15.2 M2.9,2.9 L3.9,3.9 M12.1,12.1 L13.1,13.1 M2.9,13.1 L3.9,12.1 M12.1,3.9 L13.1,2.9";
const MOON="M13.5,9.6 A6,6 0 0 1 6.4,2.5 A6,6 0 1 0 13.5,9.6 Z";
const SKIP="M12,4 A8,8 0 1 1 5.07,8 M14.4,1.6 L12,4 L14.4,6.4";
const PLAY="M1,0 L15,9 L1,18 Z", PAUSE="M0,0 H5 V18 H0 Z M9,0 H14 V18 H9 Z";
const MIC="M12,14 C13.66,14 14.99,12.66 14.99,11 L15,5 C15,3.34 13.66,2 12,2 C10.34,2 9,3.34 9,5 V11 C9,12.66 10.34,14 12,14 Z M17.3,11 C17.3,14 14.76,16.1 12,16.1 C9.24,16.1 6.7,14 6.7,11 H5 C5,14.41 7.72,17.23 11,17.72 V21 H13 V17.72 C16.28,17.24 19,14.42 19,11 Z";
const ADD="M1,6.8 V9.5 M4.2,3.5 V12.8 M7.3,5.7 V10.6 M10.4,9 V11.2 M11.5,2.1 V6.7 M9.2,4.4 H13.8";
const micSvg=(w,h)=>`<svg width="${w}" height="${h}" viewBox="5 2 14 19" aria-hidden="true"><path d="${MIC}"/></svg>`;
const icon=(root.dataset.icon||"assets/img/jotter-icon.png");

root.innerHTML=`<div class="jd-frame"><div class="jd" role="region">
 <div class="jd-chrome"><img src="${icon}" alt="">Jotter<span class="wc" aria-hidden="true">
  <span>${svg("M0,5 H10",10,10,10,10,' style="stroke-width:1"')}</span><span>${svg("M.5,.5 H9.5 V9.5 H.5 Z",10,10,10,10,' style="stroke-width:1"')}</span><span>${svg("M0,0 L10,10 M10,0 L0,10",10,10,10,10,' style="stroke-width:1"')}</span></span></div>
 <div class="jd-top">
  <button class="ib jd-back" data-act="back">${svg("M10,3 L5,8 L10,13",16,16,16,16)}</button>
  <label class="jd-search">${svg("M11,6.5 A4.5,4.5 0 1 1 2,6.5 A4.5,4.5 0 1 1 11,6.5 M9.9,9.9 L13,13",14,14,14,14)}<input type="search" autocomplete="off"></label>
  <div class="jd-brand serif"><img src="${icon}" alt="">Jotter</div>
  <div class="jd-tools"><button class="ib" data-act="theme"></button><button class="ib" data-act="settings">${svg("M1,3 H8 M13,3 H15 M1,8 H3 M8,8 H15 M1,13 H10 M15,13 H15 M12.3,3 A1.8,1.8 0 1 1 8.7,3 A1.8,1.8 0 1 1 12.3,3 M7.3,8 A1.8,1.8 0 1 1 3.7,8 A1.8,1.8 0 1 1 7.3,8 M14.3,13 A1.8,1.8 0 1 1 10.7,13 A1.8,1.8 0 1 1 14.3,13",16,16,16,16)}</button></div>
 </div>
 <div class="jd-strip" hidden><div></div><div class="bar"><i></i></div></div>
 <div class="jd-main">
  <div class="jd-side">
   <div class="jd-head"><b></b><span id="jd-count"></span><button class="pill" data-act="fUnread" aria-pressed="false"><i></i><span></span></button><button class="pill star" data-act="fStar" aria-pressed="false">${starSvg(14)}</button><button class="pill long" data-act="fLong" aria-pressed="false">&gt;2m</button><button class="add" data-act="add">${svg(ADD,14,14,15,15)}</button></div>
   <div class="jd-list"></div>
   <button class="round rec" data-act="record">${micSvg(18,25)}</button>
  </div>
  <div class="jd-page">
   <div class="jd-note">
    <div class="jd-meta"><div class="mi"></div><button class="ghost" data-act="retr">${svg("M12.5,7 A5.5,5.5 0 1 1 10.9,3.1 M11.2,.8 V3.4 H8.6",14,14,14,14)}<span></span></button><button class="ib danger" data-act="delete">${svg(BIN,14,15,14,15)}</button></div>
    <div class="jd-titlerow"><div class="jd-title serif" contenteditable="true" spellcheck="false" role="textbox"></div><button class="save small" data-act="saveTitle" hidden></button></div>
    <div class="jd-rule"></div>
    <div class="jd-text" contenteditable="true" spellcheck="false" role="textbox" aria-multiline="true"></div>
    <button class="save" data-act="saveText" hidden></button>
   </div>
   <div class="jd-player">
    <button class="ghost skip" data-act="back5" aria-label="−5 s">${svg(SKIP,24,24,24,24)}<em>5</em></button>
    <button class="round" data-act="play"></button>
    <button class="ghost skip" data-act="fwd5" aria-label="+5 s">${svg(SKIP,24,24,24,24,' style="transform:scaleX(-1)"')}<em>5</em></button>
    <span class="jd-time" id="jd-pos"></span><div class="jd-wave"><canvas></canvas></div><span class="jd-time total"></span>
    <button class="speed" data-act="speed">1×</button>
    <button class="ib" data-act="info">${svg("M9,1.5 A7.5,7.5 0 1 1 8.99,1.5 Z M9,8 V12.5 M9,5.4 V5.5",18,18,18,18)}</button>
   </div>
   <div class="jd-empty serif" hidden><img src="${icon}" alt=""><span></span></div>
   <div class="jd-recpage" hidden><div class="name" style="color:var(--muted);font-size:14px"></div><div class="time serif"></div><div class="state"><i></i><span></span></div><canvas></canvas>
    <div class="ctl"><button class="rim" data-act="recDiscard">${svg("M6,7 L7,21 H17 L18,7 M4,5 H20 M9,5 V3 H15 V5",20,20,24,24)}</button><button class="round" data-act="recPause"></button><button class="rim" data-act="recStop">${svg("M1,6 L6,11 L17,1",18,13,18,12,' style="stroke-width:2"')}</button></div></div>
  </div>
 </div>
 <div class="jd-status"><button class="folder" data-act="folder">${svg("M1,3 C1,2.2 1.6,1.5 2.4,1.5 H5 L6.4,3 H11.6 C12.4,3 13,3.7 13,4.5 V10 C13,10.8 12.4,11.5 11.6,11.5 H2.4 C1.6,11.5 1,10.8 1,10 Z",14,13,14,13)}<span></span></button>
  <span id="jd-proc"></span><button class="switch" data-act="auto" aria-pressed="false"><span></span><i></i></button>
  <span class="jd-light" id="jd-cpu"><i></i>CPU</span><span class="jd-light" id="jd-gpu"><i></i>GPU</span><span class="jd-light" style="opacity:.55"><i></i>Cloud</span></div>
 <div class="jd-pop" hidden></div><div class="jd-scrim" hidden></div><div class="jd-toast" role="status" hidden></div>
</div></div><p class="jd-hint"><span></span><button type="button" data-act="reset"></button></p>`;

const $=s=>root.querySelector(s);
const jd=$(".jd"),frame=$(".jd-frame"),list=$(".jd-list"),search=$(".jd-search input"),titleEl=$(".jd-title"),textEl=$(".jd-text"),waveBox=$(".jd-wave"),canvas=$(".jd-wave canvas");
let lang="en",notes,sel,auto,askDelete,busy,playing,pos,speedI,rec,last=0,raf=0,toastT;
const SPEEDS=[1,1.25,1.5,2];
const t=(k,a)=>S[lang][k].replace("{0}",a===undefined?"":a);
const cur=()=>notes.find(n=>n.id===sel);
const fmt=s=>Math.floor(s/60)+":"+String(Math.floor(s%60)).padStart(2,"0");
const esc=s=>s.replace(/[&<>"]/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;"}[c]));
const title=n=>n.pending?t("newRec"):n[lang].title;
const fold=s=>s.normalize("NFD").replace(/[\u0300-\u036f]/g,"").toLowerCase();

function reset(){
  if(busy)clearInterval(busy.timer);
  notes=DATA();sel=0;auto=false;askDelete=true;busy=null;playing=false;pos=0;speedI=0;rec=null;
  search.value="";jd.classList.remove("open","light");
  root.querySelectorAll("[aria-pressed]").forEach(b=>b.setAttribute("aria-pressed","false"));
  $(".jd-strip").hidden=$(".jd-recpage").hidden=$(".jd-scrim").hidden=$(".jd-pop").hidden=true;
  lights(false);render();
}

function filtered(){
  const words=fold(search.value).split(/\s+/).filter(Boolean);
  const u=$('[data-act=fUnread]').getAttribute("aria-pressed")==="true",s=$('[data-act=fStar]').getAttribute("aria-pressed")==="true",l=$('[data-act=fLong]').getAttribute("aria-pressed")==="true";
  return notes.filter(n=>{
    if(u&&!n.unread||s&&!n.star||l&&n.secs<120)return false;
    const hay=fold([title(n),n.pending?"":n[lang].text,n.date,n.time].join(" "));
    return words.every(w=>hay.includes(w));
  });
}

function renderList(){
  const shown=filtered();let g="",h="";
  for(const n of shown){
    if(n.group!==g){g=n.group;h+=`<div class="jd-group">${t(g)}</div>`}
    const near=n.group==="today"||n.group==="yesterday";
    h+=`<div class="jd-row${n.id===sel?" sel":""}${n.unread?" new":""}" data-id="${n.id}" tabindex="0">${n.unread?'<span class="dot"></span>':'<span class="nodot"></span>'}
      <span class="t"><span class="n">${esc(title(n))}</span><span class="s">${near?"":n.date+" &nbsp;·&nbsp; "}${n.time} &nbsp;·&nbsp; ${fmt(n.secs)}</span></span>
      <button class="rstar${n.star?" on":""}" data-act="star" aria-label="Star" aria-pressed="${n.star}">${starSvg(17)}</button>
      ${n.star?"":`<button class="rbin" data-act="rowDelete" aria-label="${t("del")}">${svg(BIN,13,15,14,15)}</button>`}</div>`;
  }
  list.innerHTML=h||`<div class="jd-none">${t("none")}</div>`;
  $("#jd-count").textContent=notes.length;
  const u=notes.filter(n=>n.unread).length,label=$('[data-act=fUnread] span');
  label.textContent=t("unread",u);
  const head=$(".jd-head");if(head.scrollWidth>head.clientWidth)label.textContent=u; // like the app: only the number when the row is full
}

// The transcript; corrections of unclear words get the dotted gold line.
const FIX=/(\S+) \((?:“[^”]*”|„[^“]*“)\?\)/g;
function textHtml(s){return esc(s).replace(FIX,m=>`<span class="fix">${m}</span>`)}

function renderNote(){
  const n=cur();
  $(".jd-note").hidden=$(".jd-player").hidden=!n;$(".jd-empty").hidden=!!n;
  if(!n)return;
  $(".jd-meta .mi").innerHTML=`<span>${n.date}</span>·<span>${n.time}</span>·<span>${fmt(n.secs)}</span>·`+(n.clean?`<span>${t("denoised")}</span>`:`<button class="norm" data-act="denoise">${t("denoise")}</button>`)+"·"+(n.norm?`<span>${t("normed")}</span>`:`<button class="norm" data-act="norm">${t("norm")}</button>`);
  titleEl.textContent=title(n);titleEl.contentEditable=!n.pending;
  textEl.innerHTML=n.pending?`<span style="color:var(--muted)">${t(auto?"procOn":"waiting",auto?"…":"")}</span>`:textHtml(n[lang].text);
  textEl.contentEditable=!n.pending;
  $('[data-act=saveTitle]').hidden=$('[data-act=saveText]').hidden=true;
  player();
}

function render(){
  const x=S[lang];
  jd.setAttribute("aria-label",x.label);
  search.placeholder=x.search;search.setAttribute("aria-label",x.search);
  $(".jd-head b").textContent=x.head;
  $(".jd-empty span").textContent=x.empty;
  $(".folder span").textContent=x.folder;
  $("#jd-proc").textContent=busy?t("procOn","1/1"):x.proc;
  $('[data-act=auto] span').textContent=x.auto;
  $('[data-act=retr] span').textContent=x.retr;
  root.querySelectorAll(".save").forEach(b=>b.textContent=x.save);
  const names={back:"back",theme:"theme",settings:"settings",fStar:"starOnly",fLong:"long",add:"add",record:"mic",retr:"retr",delete:"del",play:"play",speed:"speed",info:"info",recDiscard:"discardYes",recPause:"pause",recStop:"stop"};
  for(const a in names){const b=$(`[data-act=${a}]`);b.setAttribute("aria-label",x[names[a]]);b.title=x[names[a]]}
  $('[data-act=theme]').innerHTML=svg(jd.classList.contains("light")?MOON:SUN,16,16,16,16);
  $(".jd-hint span").textContent=x.hint;$('[data-act=reset]').textContent=x.reset;
  renderList();renderNote();
}

function toast(msg){const e=$(".jd-toast");e.textContent=msg;e.hidden=false;clearTimeout(toastT);toastT=setTimeout(()=>e.hidden=true,2600)}

/* ---------- player and waveform ---------- */
function peak(n,i,count){ // made-up loudness, stable per note: syllables inside phrases with short pauses
  const k=i/count*n.secs,r=Math.sin((i*12.9898+(n.id+1)*78.233))*43758.5453,noise=r-Math.floor(r);
  const phrase=Math.sin(k*1.9+n.id)*.5+.5;
  return phrase<.08?.08:Math.min(1,.28+.5*noise+.22*phrase);
}
const mix=(a,b,p)=>{const c=h=>[1,3,5].map(i=>parseInt(h.substr(i,2),16));const x=c(a),y=c(b);return x.map((v,i)=>Math.round(v+(y[i]-v)*p))};
function fade(p){const d=Math.min(1,Math.abs(p-.5)*2);if(d<=.15)return 1;const q=(d-.15)/.85;return 1-.88*q*q*(3-2*q)}
function drawWave(){
  const n=cur(),w=waveBox.clientWidth,h=waveBox.clientHeight;if(!n||!w)return;
  const dpr=Math.min(3,(window.devicePixelRatio||1)*Math.max(1,scale));
  if(canvas.width!==Math.round(w*dpr)){canvas.width=Math.round(w*dpr);canvas.height=Math.round(h*dpr)}
  const c=canvas.getContext("2d");c.setTransform(dpr,0,0,dpr,0,0);c.clearRect(0,0,w,h);
  const css=getComputedStyle(jd),v=k=>css.getPropertyValue(k).trim();
  const quiet=v("--wave"),loud=v("--waveloud"),pq=v("--goldquiet"),pl=v("--gold");
  const bars=Math.floor(w/5),bw=w/bars-2;
  for(let i=0;i<bars;i++){
    const p=peak(n,i,bars),bh=Math.max(3,Math.max(.12,p)*h),played=(i+.5)/bars<=pos/n.secs;
    const col=played?mix(pq,pl,p):mix(quiet,loud,p),g=c.createLinearGradient(0,0,0,h);
    for(let s=0;s<=8;s++)g.addColorStop(s/8,`rgba(${col},${fade(s/8)})`);
    c.fillStyle=g;c.beginPath();
    if(c.roundRect)c.roundRect(i*(bw+2),(h-bh)/2,bw,bh,1.5);else c.rect(i*(bw+2),(h-bh)/2,bw,bh);
    c.fill();
  }
}
function player(){
  const n=cur();if(!n)return;
  $("#jd-pos").textContent=fmt(pos);$(".jd-time.total").textContent=fmt(n.secs);
  const b=$('[data-act=play]');
  if(b.dataset.p!==String(playing)){b.dataset.p=playing;b.classList.toggle("playing",playing);b.innerHTML=svg(playing?PAUSE:PLAY,playing?14:16,18,playing?14:16,18,playing?"":' style="margin-left:3px"')}
  $('[data-act=speed]').textContent=SPEEDS[speedI].toLocaleString(lang)+"×";
  drawWave();
}
function tick(now){
  const dt=Math.min(.25,(now-last)/1000);last=now;
  if(playing){const n=cur();pos+=dt*SPEEDS[speedI];if(pos>=n.secs){pos=0;playing=false}player()}
  if(rec&&!rec.paused){rec.secs+=dt;rec.t+=dt;if(rec.t>.07){rec.t=0;rec.levels.push(.15+Math.random()*Math.random()*.85);if(rec.levels.length>88)rec.levels.shift();drawRec()}}
  raf=(playing||rec&&!rec.paused)?requestAnimationFrame(tick):0;
}
function run(){if(!raf){last=performance.now();raf=requestAnimationFrame(tick)}}

/* ---------- recording (simulated, no microphone access) ---------- */
function drawRec(){
  const e=$(".jd-recpage"),cv=e.querySelector("canvas"),w=cv.clientWidth,h=cv.clientHeight,c=cv.getContext("2d");
  e.querySelector(".time").textContent=fmt(rec.secs);
  cv.width=w*2;cv.height=h*2;c.scale(2,2);
  const css=getComputedStyle(jd),bars=Math.floor(w/5);
  for(let i=0;i<bars;i++){
    const l=rec.levels[rec.levels.length-bars+i];
    c.fillStyle=css.getPropertyValue(l===undefined?"--wave":l>.55?"--gold":"--goldquiet").trim();
    const bh=Math.max(3,(l||0)*h);c.fillRect(i*5,(h-bh)/2,3,bh);
  }
}
function recState(){
  const e=$(".jd-recpage");e.classList.toggle("paused",rec.paused);
  e.querySelector(".name").textContent=t("newRec");e.querySelector(".state span").textContent=t(rec.paused?"paused":"recording");
  $('[data-act=recPause]').innerHTML=rec.paused?micSvg(22,30):svg(PAUSE,20,26,14,18);
  drawRec();
}
function stopRecording(save){
  const secs=Math.max(1,Math.round(rec.secs));rec=null;$(".jd-recpage").hidden=true;
  if(!save){if(!sel&&sel!==0)jd.classList.remove("open");return}
  const id=Math.max(-1,...notes.map(n=>n.id))+1,d=new Date();
  notes.unshift({id,group:"today",date:"2026-12-25",time:String(d.getHours()).padStart(2,"0")+":"+String(d.getMinutes()).padStart(2,"0"),secs,star:false,unread:false,norm:false,clean:false,pending:true,
    en:{title:S.en.newTitle,text:S.en.newText},de:{title:S.de.newTitle,text:S.de.newText}});
  search.value="";root.querySelectorAll(".pill").forEach(b=>b.setAttribute("aria-pressed","false"));
  open(id);
  if(auto)transcribe(cur());
}

/* ---------- processing (simulated) ---------- */
function lights(on){root.querySelectorAll("#jd-cpu,#jd-gpu").forEach(e=>e.classList.remove("on"));if(on)$("#jd-gpu").classList.add("on")}
function transcribe(n,again){
  if(busy)return;
  const strip=$(".jd-strip");let p=0;
  strip.hidden=false;lights(true);
  busy={timer:setInterval(()=>{
    p+=4;strip.querySelector("i").style.width=p+"%";strip.firstElementChild.textContent=t("procOn","1/1: "+title(n));
    if(p<100)return;
    clearInterval(busy.timer);busy=null;strip.hidden=true;lights(false);
    n.pending=false;n.norm=true;render();
    if(again)toast(t("reDone"));
    const next=auto&&notes.find(x=>x.pending);if(next)transcribe(next);
  },100)};
  $("#jd-proc").textContent=t("procOn","1/1");strip.firstElementChild.textContent=t("procOn","1/1: "+title(n));strip.querySelector("i").style.width="0";
}

/* ---------- actions ---------- */
function open(id){
  if(sel!==id){playing=false;pos=0}
  sel=id;const n=cur();if(n)n.unread=false;
  jd.classList.add("open");$(".jd-pop").hidden=true;render();
}
function dialog(text,yes,onYes,remember){
  const s=$(".jd-scrim");
  s.innerHTML=`<div class="jd-dialog" role="alertdialog" aria-modal="true"><p>${esc(text)}</p>${remember?`<label><input type="checkbox">${t("dont")}</label>`:""}<div class="row"><button class="ghost">${t("cancel")}</button><button class="save">${esc(yes)}</button></div></div>`;
  s.hidden=false;
  const [no,ok]=s.querySelectorAll("button");
  no.onclick=()=>s.hidden=true;
  ok.onclick=()=>{const box=s.querySelector("input");s.hidden=true;onYes(box&&box.checked)};
  ok.focus({preventScroll:true});
}
function remove(n){
  if(n.star)return toast(t("starred"));
  const go=()=>{
    const i=notes.indexOf(n);notes.splice(i,1);
    if(sel===n.id){const m=notes[Math.min(i,notes.length-1)];sel=m?m.id:null;playing=false;pos=0;jd.classList.remove("open")}
    render();
  };
  if(!askDelete)return go();
  dialog(t("delQ",title(n)),t("delYes"),dont=>{if(dont)askDelete=false;go()},true);
}
const press=b=>{b.setAttribute("aria-pressed",b.getAttribute("aria-pressed")!=="true");return b.getAttribute("aria-pressed")==="true"};
const seek=s=>{const n=cur();pos=Math.max(0,Math.min(n.secs,s));player()};

const actions={
  back:()=>{jd.classList.remove("open");playing=false;player()},
  theme:()=>{jd.classList.toggle("light");render();if(rec)drawRec()},
  settings:()=>toast(t("na")),folder:()=>toast(t("na")),
  fUnread:b=>{press(b);renderList()},fStar:b=>{press(b);renderList()},fLong:b=>{press(b);renderList()},
  add:()=>toast(t("na")),
  denoise:()=>{cur().clean=true;renderNote()},
  auto:b=>{auto=press(b);const n=notes.find(x=>x.pending);if(auto&&n)transcribe(n);else if(!auto&&busy){clearInterval(busy.timer);busy=null;$(".jd-strip").hidden=true;lights(false);$("#jd-proc").textContent=t("proc")}renderNote()},
  star:(b,n)=>{n.star=!n.star;renderList()},
  rowDelete:(b,n)=>remove(n),
  delete:()=>remove(cur()),
  retr:()=>transcribe(cur(),true),
  norm:()=>{cur().norm=true;renderNote()},
  saveTitle:()=>{const v=titleEl.textContent.trim();if(v)cur()[lang].title=v;render()},
  saveText:()=>{cur()[lang].text=textEl.innerText.replace(/\n$/,"");render()},
  play:()=>{playing=!playing;player();if(playing)run()},
  back5:()=>seek(pos-5),fwd5:()=>seek(pos+5),
  speed:()=>{speedI=(speedI+1)%SPEEDS.length;player()},
  info:()=>{const n=cur(),p=$(".jd-pop");p.innerHTML=`<dl><dt>${t("recorded")}</dt><dd>${n.date} ${n.time}</dd><dt>${t("length")}</dt><dd>${fmt(n.secs)}</dd><dt>${t("file")}</dt><dd>${esc(n.date+" "+n.time.replace(":","")+" - "+title(n))}.m4a</dd></dl>`;p.hidden=!p.hidden},
  record:()=>{playing=false;player();rec={secs:0,t:0,levels:[],paused:false};$(".jd-recpage").hidden=false;jd.classList.add("open");recState();run()},
  recPause:()=>{rec.paused=!rec.paused;recState();run()},
  recStop:()=>{const wasList=jd.classList.contains("open");stopRecording(true);if(!wasList)jd.classList.remove("open")},
  recDiscard:()=>dialog(t("discard"),t("discardYes"),()=>{stopRecording(false);jd.classList.remove("open")}),
  reset:()=>{reset()}
};

root.addEventListener("click",e=>{
  const fix=e.target.closest(".fix");
  if(fix){fix.outerHTML=esc(fix.textContent.replace(FIX,"$1"));cur()[lang].text=textEl.textContent;return}
  const b=e.target.closest("[data-act]"),row=e.target.closest(".jd-row");
  if(b){
    if(b.dataset.act!=="info")$(".jd-pop").hidden=true;
    actions[b.dataset.act](b,row&&notes.find(n=>n.id===+row.dataset.id));
  }else if(row)open(+row.dataset.id);
  else if(!e.target.closest(".jd-pop"))$(".jd-pop").hidden=true;
});
list.addEventListener("keydown",e=>{if((e.key==="Enter"||e.key===" ")&&e.target.classList.contains("jd-row")){e.preventDefault();open(+e.target.dataset.id)}});
search.addEventListener("input",renderList);
titleEl.addEventListener("input",()=>$('[data-act=saveTitle]').hidden=titleEl.textContent===title(cur()));
titleEl.addEventListener("keydown",e=>{if(e.key==="Enter"){e.preventDefault();actions.saveTitle();titleEl.blur()}if(e.key==="Escape"){renderNote();titleEl.blur()}});
textEl.addEventListener("input",()=>$('[data-act=saveText]').hidden=textEl.textContent===cur()[lang].text);
textEl.addEventListener("keydown",e=>{if((e.ctrlKey||e.metaKey)&&e.key.toLowerCase()==="s"){e.preventDefault();actions.saveText()}});

let dragging=false;
const at=e=>{const r=waveBox.getBoundingClientRect();seek((e.clientX-r.left)/r.width*cur().secs)};
waveBox.addEventListener("pointerdown",e=>{dragging=true;waveBox.setPointerCapture(e.pointerId);at(e)});
waveBox.addEventListener("pointermove",e=>{if(dragging)at(e)});
waveBox.addEventListener("pointerup",()=>dragging=false);
waveBox.addEventListener("pointercancel",()=>dragging=false);

// Wide pages show the window at its real proportions, scaled to fit; narrow ones get a compact layout.
let scale=1;
function fit(){
  const w=frame.clientWidth,narrow=w<700;
  jd.classList.toggle("narrow",narrow);
  scale=narrow?1:w/1286;
  jd.style.transform=narrow?"":`scale(${scale})`;
  frame.style.height=narrow?"":833*scale+"px";
  drawWave();
}

// Follows the page's EN/DE switch.
const pageLang=()=>document.documentElement.lang==="de"?"de":"en";
new MutationObserver(()=>{if(pageLang()!==lang){lang=pageLang();render();if(rec)recState()}}).observe(document.documentElement,{attributes:true,attributeFilter:["lang"]});
lang=pageLang();
reset();
new ResizeObserver(fit).observe(frame);
fit();
})();
