/* EpitaCorp — « orbite » de particules (élément de marque commun : intranet, connexion, bastion).
   Usage : EpitaCorpOrbite(canvas, { centre: (L, H) => [x, y], taille: (L, H) => rayon })
   Se met en pause hors écran / onglet caché ; image fixe si l'utilisateur réduit les animations. */
(function (global) {
  "use strict";
  var PALETTE = [[38, 96, 255], [64, 132, 255], [120, 170, 255], [170, 205, 255], [128, 120, 255], [150, 110, 245]];
  function couleur(k, a) {
    var c = PALETTE[Math.min(PALETTE.length - 1, (k * k * PALETTE.length) | 0)];
    return "rgba(" + c[0] + "," + c[1] + "," + c[2] + "," + a + ")";
  }

  function EpitaCorpOrbite(toile, options) {
    var ctx = toile && toile.getContext && toile.getContext("2d");
    if (!ctx) return;
    options = options || {};
    var centre = options.centre || function (L, H) { return [L * 0.5, H * 0.5]; };
    var taille = options.taille || function (L, H) { return Math.min(L, H) * 0.3; };
    var densite = options.densite || 1;
    var calme = global.matchMedia && global.matchMedia("(prefers-reduced-motion: reduce)").matches;

    var BRINS = Math.round(190 * densite), POINTS = 150, ETINCELLES = Math.round(1500 * densite);
    var R = 1, r = 0.36, i;
    var brins = [];
    for (i = 0; i < BRINS; i++) {
      brins.push({ v0: Math.random() * 6.283, tours: (Math.random() < 0.5 ? -1 : 1) * (0.5 + Math.random() * 1.6),
        ecart: 0.35 + Math.random() * 0.75, phase: Math.random() * 6.283, teinte: Math.random() });
    }
    var etincelles = [];
    for (i = 0; i < ETINCELLES; i++) {
      etincelles.push({ b: (Math.random() * BRINS) | 0, u: Math.random() * 6.283, vit: 0.0012 + Math.random() * 0.004,
        taille: Math.random() < 0.08 ? 1.9 : 0.6 + Math.random() * 0.9 });
    }
    var poussiere = [];
    for (i = 0; i < 260; i++) poussiere.push({ x: Math.random(), y: Math.random(), a: Math.random() * 0.5, s: Math.random() * 1.1 + 0.2 });

    var L = 0, H = 0, cx = 0, cy = 0, ech = 1;
    function dimensionner() {
      var dpr = Math.min(global.devicePixelRatio || 1, 2);
      L = toile.clientWidth; H = toile.clientHeight;
      toile.width = L * dpr; toile.height = H * dpr;
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      var c = centre(L, H); cx = c[0]; cy = c[1]; ech = taille(L, H);
    }

    var cible = { x: 0, y: 0 }, souris = { x: 0, y: 0 };
    global.addEventListener("pointermove", function (e) {
      cible.x = e.clientX / global.innerWidth - 0.5; cible.y = e.clientY / global.innerHeight - 0.5;
    }, { passive: true });

    function point(br, u, temps) {
      var v = br.v0 + br.tours * u + Math.sin(u * 2 + br.phase + temps * 0.25) * 0.35;
      var rr = r * br.ecart * (1 + 0.12 * Math.sin(u * 3 + br.phase));
      var x = (R + rr * Math.cos(v)) * Math.cos(u), y = (R + rr * Math.cos(v)) * Math.sin(u), z = rr * Math.sin(v);
      var ax = 0.98 + souris.y * 0.25, az = -0.55 + souris.x * 0.25, ay = 0.18 + Math.sin(temps * 0.15) * 0.06;
      var y1 = y * Math.cos(ax) - z * Math.sin(ax), z1 = y * Math.sin(ax) + z * Math.cos(ax); y = y1; z = z1;
      var x1 = x * Math.cos(ay) + z * Math.sin(ay); z1 = -x * Math.sin(ay) + z * Math.cos(ay); x = x1; z = z1;
      x1 = x * Math.cos(az) - y * Math.sin(az); y1 = x * Math.sin(az) + y * Math.cos(az); x = x1; y = y1;
      var p = 3.2 / (3.2 + z);
      return [cx + x * ech * p, cy + y * ech * p, z];
    }

    var visible = true, t0 = global.performance.now(), anim = 0;
    function dessiner(maintenant) {
      var temps = (maintenant - t0) / 1000, j, q;
      souris.x += (cible.x - souris.x) * 0.04; souris.y += (cible.y - souris.y) * 0.04;
      ctx.clearRect(0, 0, L, H);
      for (j = 0; j < poussiere.length; j++) {
        q = poussiere[j]; ctx.fillStyle = "rgba(150,170,255," + (q.a * 0.35) + ")"; ctx.fillRect(q.x * L, q.y * H, q.s, q.s);
      }
      ctx.globalCompositeOperation = "lighter";
      ctx.lineWidth = 0.6;
      for (j = 0; j < brins.length; j++) {
        var br = brins[j];
        ctx.beginPath();
        for (var k = 0; k <= POINTS; k++) {
          var p = point(br, (k / POINTS) * 6.283, temps);
          if (k) ctx.lineTo(p[0], p[1]); else ctx.moveTo(p[0], p[1]);
        }
        ctx.strokeStyle = couleur(br.teinte, 0.16 + (1.1 - br.ecart) * 0.14);
        ctx.stroke();
      }
      for (j = 0; j < etincelles.length; j++) {
        var e = etincelles[j];
        if (!calme) e.u += e.vit;
        var b = brins[e.b], pt = point(b, e.u, temps);
        var a = Math.max(0.25, Math.min(1, 0.95 - pt[2] * 1.1));
        ctx.fillStyle = e.taille > 1.8 ? "rgba(225,235,255," + a + ")" : couleur(b.teinte, a);
        ctx.beginPath(); ctx.arc(pt[0], pt[1], e.taille * (1 - pt[2] * 0.35), 0, 6.283); ctx.fill();
      }
      ctx.globalCompositeOperation = "source-over";
      if (!calme && visible && !global.document.hidden) anim = global.requestAnimationFrame(dessiner);
    }
    function relancer() { global.cancelAnimationFrame(anim); anim = global.requestAnimationFrame(dessiner); }

    dimensionner();
    global.addEventListener("resize", function () { dimensionner(); if (calme) relancer(); });
    /* La toile peut être créée dans un écran encore masqué (taille nulle) : suivre sa taille réelle. */
    if ("ResizeObserver" in global) {
      new global.ResizeObserver(function () {
        if (toile.clientWidth !== L || toile.clientHeight !== H) { dimensionner(); relancer(); }
      }).observe(toile);
    }
    if ("IntersectionObserver" in global) {
      new global.IntersectionObserver(function (en) { visible = en[0].isIntersecting; if (visible) relancer(); }).observe(toile);
    }
    global.document.addEventListener("visibilitychange", function () { if (!global.document.hidden) relancer(); });
    relancer();
  }

  global.EpitaCorpOrbite = EpitaCorpOrbite;
})(window);
