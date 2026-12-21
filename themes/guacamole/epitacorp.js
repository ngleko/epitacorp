/* EpitaCorp — bastion : français par défaut (anglais dans Paramètres > Préférences), orbite animée sur l'écran de connexion. */
(function () {
  "use strict";
  try {
    var k = "GUAC_PREFERENCES", p = JSON.parse(window.localStorage.getItem(k) || "{}");
    if (!p.language) { p.language = "fr"; window.localStorage.setItem(k, JSON.stringify(p)); }
  } catch (e) { /* navigation privée */ }

  /* L'écran de connexion est créé et recréé par l'application : on y ajoute la toile quand il apparaît. */
  function habiller() {
    var ui = document.querySelector("div.login-ui");
    if (!ui || ui.querySelector(".ec-toile")) return;
    var toile = document.createElement("canvas");
    toile.className = "ec-toile"; toile.setAttribute("aria-hidden", "true");
    ui.insertBefore(toile, ui.firstChild);
    if (window.EpitaCorpOrbite) {
      window.EpitaCorpOrbite(toile, {
        densite: 0.8,
        centre: function (L, H) { return L < 760 ? [L * 0.5, H * 0.22] : [L * 0.74, H * 0.5]; },
        taille: function (L, H) { return L < 760 ? Math.min(L, H) * 0.3 : Math.min(L * 0.2, H * 0.36); }
      });
    }
  }
  new MutationObserver(habiller).observe(document.documentElement, { childList: true, subtree: true });
  if (document.readyState !== "loading") habiller(); else document.addEventListener("DOMContentLoaded", habiller);
})();
