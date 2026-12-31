// La ligne d'eau reste fixe à l'écran : la page s'enfonce dedans quand on défile.
// Dans le menu du titre, l'eau rejoint le choix survolé, comme dans le jeu.
"use strict";
const racine = document.documentElement;
const calme = matchMedia("(prefers-reduced-motion: reduce)");
const menu = [...document.querySelectorAll(".menu a")];
const MENU_EAU = 120;            // ms, comme « menu_eau » dans le thème
let choix = menu[0];
let y = 0;

const noyees = [...document.querySelectorAll(".piece")].map((piece) => {
  const copie = document.createElement("div");
  copie.className = "noye";
  copie.setAttribute("aria-hidden", "true");
  copie.inert = true;
  copie.append(piece.querySelector(".dedans").cloneNode(true));
  copie.querySelectorAll("[id]").forEach((e) => e.removeAttribute("id"));
  piece.append(copie);
  // le vrai lien est sous l'eau : on montre son focus sur la copie
  const vrais = piece.querySelectorAll(":scope > .dedans :is(a, button)");
  const doubles = copie.querySelectorAll("a, button");
  vrais.forEach((v, i) => {
    v.addEventListener("focus", () => doubles[i].classList.toggle("focus", v.matches(":focus-visible")));
    v.addEventListener("blur", () => doubles[i].classList.remove("focus"));
  });
  return { piece, copie };
});

function couper() {
  for (const { piece, copie } of noyees) {
    const r = piece.getBoundingClientRect();
    if (r.bottom < 0 || r.top > innerHeight) continue;
    copie.style.setProperty("--coupe", Math.min(Math.max(y - r.top, 0), r.height) + "px");
  }
  racine.style.setProperty("--part", Math.min(scrollY / (innerHeight * 0.9), 1));
  racine.style.setProperty("--fuite", scrollY * 0.6 + "px");
}

function poser(valeur) {
  y = valeur;
  racine.style.setProperty("--y", y + "px");
  couper();
}

// hauteur de la ligne pour un choix, page remontée tout en haut
const hauteur = (a) => a.getBoundingClientRect().bottom + scrollY;

let anim = 0;
function rejoindre(a) {
  choix = a;
  cancelAnimationFrame(anim);
  const depart = y, but = hauteur(a), t0 = performance.now();
  if (calme.matches) return poser(but);
  const pas = (t) => {
    const k = Math.min(Math.max((t - t0) / MENU_EAU, 0), 1);
    poser(depart + (but - depart) * k * (2 - k));
    if (k < 1) anim = requestAnimationFrame(pas);
  };
  anim = requestAnimationFrame(pas);
}
menu.forEach((a) => {
  a.addEventListener("pointerenter", (e) => { if (e.pointerType === "mouse" && scrollY < 40) rejoindre(a); });
  a.addEventListener("focus", () => { if (scrollY < 40) rejoindre(a); });
});

let prevu = false;
addEventListener("scroll", () => {
  if (prevu) return;
  prevu = true;
  requestAnimationFrame(() => { prevu = false; couper(); });
}, { passive: true });
const replacer = () => poser(Math.min(hauteur(choix), innerHeight * 0.86));
new ResizeObserver(replacer).observe(document.body);
addEventListener("resize", replacer);
document.fonts.ready.then(replacer);
replacer();

// Vidéo : elle tourne seulement quand on la voit, et jamais d'elle-même si les animations sont réduites
const video = document.querySelector("video");
const son = document.getElementById("son");
son.hidden = false;
let arretVoulu = false, arretAuto = false;
video.addEventListener("pause", () => { arretVoulu = !arretAuto; arretAuto = false; });
video.addEventListener("play", () => { arretVoulu = false; });
new IntersectionObserver(([e]) => {
  if (e.isIntersecting && !calme.matches && !arretVoulu) video.play().catch(() => {});
  else if (!e.isIntersecting && !video.paused) { arretAuto = true; video.pause(); }
}, { threshold: 0.35 }).observe(video);
son.addEventListener("click", () => {
  video.muted = !video.muted;
  if (!video.muted) video.play().catch(() => {});
});
video.addEventListener("volumechange", () => {
  son.textContent = video.muted ? "Mettre le son" : "Couper le son";
  son.setAttribute("aria-pressed", String(!video.muted));
});

// Téléphone : le jeu ne s'y lance pas, on propose de garder le lien
const mobile = /Android|iPhone|iPad|Mobile/i.test(navigator.userAgent);
if (mobile) {
  document.querySelectorAll(".telephone").forEach((e) => { e.hidden = false; });
  document.getElementById("partager").addEventListener("click", async (e) => {
    const lien = location.origin + location.pathname;
    try {
      if (navigator.share) await navigator.share({ title: "NIVEAU", url: lien });
      else { await navigator.clipboard.writeText(lien); e.target.textContent = "Lien copié"; }
    } catch { /* partage annulé */ }
  });
} else if (/Linux/i.test(navigator.userAgent)) {
  document.querySelectorAll(".versions").forEach((u) => u.prepend(u.querySelector("[data-os=linux]")));   // la tienne d'abord
}
