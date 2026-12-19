// Shared EN/DE switch. Pages define window.T = {en:{...}, de:{...}} before loading this file.
(function(){
  const T=window.T;
  function setLang(l){
    document.documentElement.lang=l;
    document.querySelectorAll("[data-i18n]").forEach(e=>{const v=T[l][e.dataset.i18n];if(v!==undefined)e.innerHTML=v});
    document.querySelectorAll("[data-i18n-aria]").forEach(e=>e.setAttribute("aria-label",T[l][e.dataset.i18nAria]));
    document.querySelectorAll(".lang button").forEach(b=>b.setAttribute("aria-pressed",b.dataset.lang===l));
    document.querySelectorAll("a[data-app]").forEach(a=>a.setAttribute("href",a.getAttribute("href").split("?")[0]+"?"+l));
    try{localStorage.setItem("lang",l)}catch(e){}
  }
  document.querySelectorAll(".lang button").forEach(b=>b.addEventListener("click",()=>setLang(b.dataset.lang)));
  let saved;try{saved=localStorage.getItem("lang")}catch(e){}
  setLang(saved==="de"||saved==="en"?saved:"en");
})();
