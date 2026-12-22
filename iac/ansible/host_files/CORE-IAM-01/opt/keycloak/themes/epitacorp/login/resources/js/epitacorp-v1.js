/* EpitaCorp — page de connexion : sélecteur FR | EN, accroche, orbite animée (epitacorp-orbite.js). */
(function () {
  "use strict";

  /* Langue : boutons FR | EN à la place du menu ; français imposé à la première visite */
  function langue() {
    var sel = document.getElementById("login-select-toggle");
    if (!sel) return false;
    var urls = {}, actuelle = (document.documentElement.lang || "fr").slice(0, 2);
    Array.prototype.forEach.call(sel.options, function (o) { var m = /kc_locale=(\w+)/.exec(o.value); if (m) urls[m[1]] = o.value; });
    var choix = null; try { choix = localStorage.getItem("epitacorp-langue"); } catch (e) { /* navigation privée */ }
    if (!choix && actuelle !== "fr" && urls.fr) {
      try { localStorage.setItem("epitacorp-langue", "fr"); } catch (e) { /* rien */ }
      window.location.replace(urls.fr); return true;
    }
    var zone = sel.closest(".pf-v5-c-login__main-header-utilities") || sel.parentElement;
    zone.classList.add("ec-masque");
    var g = document.createElement("div");
    g.className = "ec-langue"; g.setAttribute("role", "group"); g.setAttribute("aria-label", actuelle === "en" ? "Language" : "Langue");
    ["fr", "en"].forEach(function (l) {
      if (!urls[l]) return;
      var b = document.createElement("a");
      b.href = urls[l]; b.textContent = l.toUpperCase(); b.lang = l;
      b.setAttribute("aria-current", l === actuelle ? "true" : "false");
      b.addEventListener("click", function () { try { localStorage.setItem("epitacorp-langue", l); } catch (e) { /* rien */ } });
      g.appendChild(b);
    });
    document.body.appendChild(g);
    return false;
  }

  function demarre() {
    if (langue()) return;
    var tete = document.getElementById("kc-header");
    if (!tete) return;
    document.documentElement.classList.add("ec-js");
    if (document.getElementById("kc-totp-settings") || document.getElementById("kc-totp-settings-form")) {
      document.documentElement.classList.add("ec-totp");
    }

    var en = /^en/i.test(document.documentElement.lang || "");
    var h = new Date().getHours();
    var t = en
      ? { badge: "Employee portal", soir: "Good evening.", jour: "Hello.", bientot: "See you soon.", instant: "One moment.",
          ligne: "Welcome to EpitaCorp.", texte: "One account for every company service.",
          aide: 'Trouble signing in? Write to <a href="mailto:helpdesk@epitacorp.fr">IT support</a>. IT support will never ask for your password.' }
      : { badge: "Espace collaborateurs", soir: "Bonsoir.", jour: "Bonjour.", bientot: "À bientôt.", instant: "Un instant.",
          ligne: "Bienvenue chez EpitaCorp.", texte: "Un seul compte pour tous les services de l\u2019entreprise.",
          aide: 'Un problème pour vous connecter ? Écrivez au <a href="mailto:helpdesk@epitacorp.fr">support informatique</a>. Le support ne vous demandera jamais votre mot de passe.' };
    var salut = (h >= 18 || h < 5) ? t.soir : t.jour;
    var titre = ((document.getElementById("kc-page-title") || {}).textContent || "").toLowerCase();
    if (document.getElementById("kc-logout-confirm") || /déconnect|logout|logged out|sign out/.test(titre)) salut = t.bientot;
    else if (document.getElementById("kc-error-message") || /désolé|sorry|erreur|error/.test(titre)) salut = t.instant;

    var acc = document.createElement("div");
    acc.className = "ec-accroche";
    acc.innerHTML =
      '<p class="ec-badge"><span aria-hidden="true"></span>' + t.badge + "</p>" +
      "<h2><span>" + salut + '</span><span class="ec-degrade">' + t.ligne + "</span></h2>" +
      '<p class="ec-texte">' + t.texte + "</p>";
    tete.appendChild(acc);

    var pied = document.createElement("p");
    pied.className = "ec-legende"; pied.setAttribute("aria-hidden", "true");
    pied.textContent = en ? "○ Fig. 01 — EpitaCorp network" : "○ Fig. 01 — Réseau EpitaCorp";
    tete.appendChild(pied);

    var principal = document.querySelector(".pf-v5-c-login__main");
    if (principal && !document.querySelector(".ec-aide")) {
      var aide = document.createElement("p");
      aide.className = "ec-aide"; aide.innerHTML = t.aide;
      principal.appendChild(aide);
    }

    var toile = document.createElement("canvas");
    toile.className = "ec-toile"; toile.setAttribute("aria-hidden", "true");
    tete.insertBefore(toile, tete.firstChild);
    if (window.EpitaCorpOrbite) {
      window.EpitaCorpOrbite(toile, {
        densite: 0.8,
        centre: function (L, H) { return L < 700 ? [L * 0.8, H * 0.3] : [L * 0.56, H * 0.42]; },
        taille: function (L, H) { return L < 700 ? Math.min(L, H) * 0.32 : Math.min(L * 0.34, H * 0.3); }
      });
    }
  }

  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", demarre); else demarre();
})();
