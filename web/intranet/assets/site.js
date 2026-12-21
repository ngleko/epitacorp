/* EpitaCorp — intranet : langue, navigation, recherche, animations. Aucun appel externe. */
(() => {
  "use strict";
  const doc = document.documentElement;
  doc.classList.add("js");
  const $ = (s, r = document) => r.querySelector(s);
  const $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const mouvementReduit = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const mail = doc.dataset.domaineMail || "epitacorp.fr";

  /* ---------- Langue (FR par défaut, choix mémorisé) ---------- */
  const EN = {
    evitement: "Skip to tools", nav_outils: "Tools", nav_pratique: "Essentials", nav_admin: "Administration", nav_support: "Support",
    badge: "Employee intranet", titre_1: "All your tools,", titre_2: "in one place.",
    hero_texte: "Engineering firm serving the tech industry. One account, one secure sign-in, every company service.",
    cta_outils: "Open your tools", cta_aide: "Get help", defiler: "Scroll", legende: "Fig. 01 — EpitaCorp network",
    sur_outils: "Applications", h_outils: "Your tools", rechercher: "Search a tool", rechercher_ph: "ERP, e-mail, vault…",
    d_erp: "Customers, quotes, purchasing and invoicing.", t_mail: "E-mail", d_mail: "Company mailbox.",
    t_chat: "Team chat", d_chat: "Team discussions and project rooms.", t_ia: "AI assistant", d_ia: "Internal assistant, hosted in-house.",
    t_git: "Git forge", d_git: "Versioned code and projects.", t_vault: "Password vault", d_vault: "Personal and shared passwords.",
    t_glpi: "IT support", d_glpi: "Requests and incidents.", t_fichiers: "Files", d_fichiers: "Department folders and common share.",
    t_status: "Service status", d_status: "Real-time availability.", vide: "No tool matches this search.",
    sur_pratique: "Day to day", h_pratique: "Essentials", imap: "Incoming (IMAP)", smtp: "Outgoing (SMTP)",
    mail_id: `Login: firstname.lastname@${mail}`, copier_serveur: "Copy server", copier: "Copy",
    f_services: "Department folders", f_commun: "Common share", t_teletravail: "Remote work", vpn_texte: "NetBird client, server:",
    t_cert: "Company certificate", cert_dl: "Download",
    cert_win: "Open the file → Install certificate → Local machine → Trusted root certification authorities.",
    cert_ff: "Settings → Privacy & security → View certificates → Authorities → Import.",
    sur_admin: "IT team", h_admin: "Administration", a_bastion: "Bastion", a_supervision: "Monitoring", a_sauvegardes: "Backups",
    a_sso: "Identities (SSO)", a_status: "Status page", a_fw: "Firewall", a_hv: "Hypervisor",
    h_aide: "Need help?", aide_texte: `Open a request or write to helpdesk@${mail}. Support will never ask for your password.`,
    aide_btn: "Open a request", pied: "Engineering firm · Tech industry",
    copie_ok: "Copied to clipboard", copie_ko: "Copy failed",
  };
  const FR = { copie_ok: "Copié dans le presse-papiers", copie_ko: "Copie impossible" };
  $$("[data-i18n]").forEach((el) => { FR[el.dataset.i18n] ??= el.textContent; });
  $$("[data-i18n-ph]").forEach((el) => { FR[el.dataset.i18nPh] ??= el.placeholder; });

  let langue = "fr";
  const t = (cle) => (langue === "en" ? EN : FR)[cle] ?? FR[cle] ?? cle;
  function appliquerLangue(l) {
    langue = l === "en" ? "en" : "fr";
    doc.lang = langue;
    $$("[data-i18n]").forEach((el) => { el.textContent = t(el.dataset.i18n); });
    $$("[data-i18n-ph]").forEach((el) => { el.placeholder = t(el.dataset.i18nPh); });
    $$(".langue button").forEach((b) => b.setAttribute("aria-pressed", String(b.dataset.langue === langue)));
    document.title = langue === "en" ? "Intranet — EpitaCorp" : "Intranet — EpitaCorp";
    try { localStorage.setItem("epitacorp-langue", langue); } catch (_) { /* navigation privée */ }
  }
  $$(".langue button").forEach((b) => b.addEventListener("click", () => appliquerLangue(b.dataset.langue)));
  let memo = null;
  try { memo = localStorage.getItem("epitacorp-langue"); } catch (_) { /* rien */ }
  appliquerLangue(memo || "fr");

  /* ---------- Barre de navigation ---------- */
  const nav = $("#nav");
  const surDefilement = () => nav.classList.toggle("est-defile", scrollY > 24);
  addEventListener("scroll", surDefilement, { passive: true });
  surDefilement();
  const liens = $$(".nav__liens a");
  const obsSections = new IntersectionObserver((entrees) => {
    entrees.forEach((e) => {
      if (e.isIntersecting) liens.forEach((a) => a.classList.toggle("actif", a.hash === "#" + e.target.id));
    });
  }, { rootMargin: "-45% 0px -50% 0px" });
  ["outils", "pratique", "admin"].forEach((id) => { const s = document.getElementById(id); if (s) obsSections.observe(s); });

  /* ---------- Apparition au défilement ---------- */
  const obsRevele = new IntersectionObserver((entrees) => {
    entrees.forEach((e) => { if (e.isIntersecting) { e.target.classList.add("vu"); obsRevele.unobserve(e.target); } });
  }, { rootMargin: "0px 0px -8% 0px" });
  $$(".revele").forEach((el) => {
    const freres = [...el.parentElement.children].filter((c) => c.classList.contains("revele"));
    el.style.setProperty("--delai", `${Math.min(freres.indexOf(el), 8) * 0.06}s`);
    obsRevele.observe(el);
  });

  /* ---------- Halo qui suit la souris sur les cartes ---------- */
  $$(".carte a").forEach((a) => a.addEventListener("pointermove", (e) => {
    const r = a.getBoundingClientRect();
    a.style.setProperty("--mx", `${e.clientX - r.left}px`);
    a.style.setProperty("--my", `${e.clientY - r.top}px`);
  }));

  /* ---------- Recherche ---------- */
  const filtre = $("#filtre");
  const cartes = $$("#liste .carte");
  const sansAccent = (s) => s.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
  filtre?.addEventListener("input", () => {
    const q = sansAccent(filtre.value.trim());
    let n = 0;
    cartes.forEach((c) => {
      const ok = !q || sansAccent(c.dataset.mots + " " + c.textContent).includes(q);
      c.hidden = !ok; if (ok) { n++; c.classList.add("vu"); }
    });
    $("#vide").hidden = n > 0;
  });
  addEventListener("keydown", (e) => {
    if (e.key === "/" && document.activeElement !== filtre && !/input|textarea/i.test(document.activeElement.tagName)) {
      e.preventDefault(); filtre.focus({ preventScroll: true }); filtre.scrollIntoView({ block: "center", behavior: mouvementReduit ? "auto" : "smooth" });
    }
    if (e.key === "Escape" && document.activeElement === filtre) { filtre.value = ""; filtre.dispatchEvent(new Event("input")); filtre.blur(); }
  });

  /* ---------- Copier ---------- */
  const toast = $("#toast");
  let minuteur;
  const notifier = (msg) => { toast.textContent = msg; toast.classList.add("visible"); clearTimeout(minuteur); minuteur = setTimeout(() => toast.classList.remove("visible"), 2200); };
  $$(".copier").forEach((b) => b.addEventListener("click", async () => {
    try {
      await navigator.clipboard.writeText(b.dataset.copie);
      b.classList.add("ok"); setTimeout(() => b.classList.remove("ok"), 1400); notifier(t("copie_ok"));
    } catch (_) { notifier(t("copie_ko")); }
  }));

  /* ---------- Onglets du certificat ---------- */
  const onglets = $$('[role="tab"]');
  onglets.forEach((o, i) => {
    o.addEventListener("click", () => {
      onglets.forEach((x) => { const sel = x === o; x.setAttribute("aria-selected", String(sel)); x.tabIndex = sel ? 0 : -1; document.getElementById(x.getAttribute("aria-controls")).hidden = !sel; });
    });
    o.addEventListener("keydown", (e) => {
      const d = e.key === "ArrowRight" ? 1 : e.key === "ArrowLeft" ? -1 : 0;
      if (d) { const n = onglets[(i + d + onglets.length) % onglets.length]; n.focus(); n.click(); }
    });
  });

  /* ---------- Orbite de particules (bannière) : branding/js/epitacorp-orbite.js ---------- */
  if (window.EpitaCorpOrbite) {
    window.EpitaCorpOrbite($("#toile"), {
      centre: (L, H) => (L < 760 ? [L * 0.5, H * 0.36] : [L * 0.72, H * 0.48]),
      taille: (L, H) => Math.min(L * (L < 760 ? 0.34 : 0.215), H * 0.40),
    });
  }
})();
