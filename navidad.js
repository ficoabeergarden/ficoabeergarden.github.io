// Navidad automática: 1 dic – 6 ene. Forzar con ?xm=1, apagar con ?xm=0.
(function () {
  var p = new URLSearchParams(location.search).get('xm'), d = new Date(), m = d.getMonth(), n = d.getDate();
  var on = p ? p === '1' : (m === 11 || (m === 0 && n <= 6));
  var H = document.documentElement;
  if (!on || H.classList.contains('hw')) return;
  H.classList.add('xm');
  var calm = matchMedia('(prefers-reduced-motion: reduce)').matches;

  var css = document.createElement('style');
  css.textContent =
    'html.xm body{padding-top:68px}' +
    '.xm-top{position:absolute;top:0;left:0;right:0;height:68px;z-index:30;pointer-events:none;background:linear-gradient(180deg,#0f2a1a 0%,#17150f 100%);box-shadow:0 3px 0 #c8102e,0 6px 0 #fff,0 9px 0 #c8102e}' +
    '.xm-top i{position:absolute;inset:0;background:url(bgc/xm-luces.webp) repeat-x 50% -8px/auto 80px;filter:drop-shadow(0 0 6px rgba(255,200,90,.55));animation:xm-tw 2.6s ease-in-out infinite}' +
    '.xm-top b{position:absolute;left:0;right:0;bottom:7px;text-align:center;font:700 10px/1 system-ui,sans-serif;letter-spacing:.34em;text-transform:uppercase;color:#f6e7c1;text-shadow:0 1px 0 #000}' +
    '@keyframes xm-tw{0%,100%{filter:drop-shadow(0 0 5px rgba(255,200,90,.45)) brightness(1)}50%{filter:drop-shadow(0 0 10px rgba(255,210,110,.85)) brightness(1.15)}}' +
    '.xm-snow{position:fixed;inset:0;width:100%;height:100%;pointer-events:none;z-index:35}' +
    '.xm-sleigh{position:fixed;top:84px;left:0;width:210px;z-index:34;pointer-events:none;transform:translateX(-260px);filter:drop-shadow(0 0 6px rgba(255,205,110,.7));animation:xm-fly 24s linear 2s infinite}' +
    '@keyframes xm-fly{0%{transform:translate(-260px,30px) rotate(-4deg)}38%{transform:translate(calc(100vw + 40px),-20px) rotate(-8deg)}38.1%,100%{transform:translate(calc(100vw + 60px),-20px)}}' +
    'html.xm .btn-primary,html.xm .btn-wood{background:linear-gradient(180deg,#d4202f,#a50f1c)!important;color:#fff!important;border-color:#7a0a14!important}' +
    'html.xm .btn-primary:hover,html.xm .btn-wood:hover{background:linear-gradient(180deg,#e33240,#b8131f)!important}' +
    'html.xm .btn{outline:1.5px dashed rgba(255,255,255,.85);outline-offset:-5px}' +
    'html.xm .btn{position:relative;overflow:visible}' +
    'html.xm .btn::before{content:"";position:absolute;top:-8px;left:-5px;right:-5px;height:19px;pointer-events:none;z-index:2;background:url("data:image/svg+xml,%3Csvg xmlns=%27http://www.w3.org/2000/svg%27 viewBox=%270 0 34 20%27%3E%3Cg transform=%27%27%3E%3Cpath d=%27M0 13 C0 6 5 1 12 2 C17 -1 27 1 31 7 C34 9 34 12 34 13 L34 14 C31 14 30 15 29 15 C26 15 25 14 22 14 C20 14 19 19 17 19 C15 19 15 14 12 14 C8 14 6 17 4 17 C1 17 0 15 0 13 Z%27 fill=%27%23fff%27 stroke=%27%23cfdbe6%27 stroke-width=%27.8%27/%3E%3Cpath d=%27M6 5 C9 3 13 3 15 4%27 stroke=%27%23e8f0f7%27 stroke-width=%271.4%27 fill=%27none%27 stroke-linecap=%27round%27/%3E%3C/g%3E%3C/svg%3E") left top/34px 19px no-repeat,url("data:image/svg+xml,%3Csvg xmlns=%27http://www.w3.org/2000/svg%27 viewBox=%270 0 34 20%27%3E%3Cg transform=%27translate(34 0) scale(-1 1)%27%3E%3Cpath d=%27M0 13 C0 6 5 1 12 2 C17 -1 27 1 31 7 C34 9 34 12 34 13 L34 14 C31 14 30 15 29 15 C26 15 25 14 22 14 C20 14 19 19 17 19 C15 19 15 14 12 14 C8 14 6 17 4 17 C1 17 0 15 0 13 Z%27 fill=%27%23fff%27 stroke=%27%23cfdbe6%27 stroke-width=%27.8%27/%3E%3Cpath d=%27M6 5 C9 3 13 3 15 4%27 stroke=%27%23e8f0f7%27 stroke-width=%271.4%27 fill=%27none%27 stroke-linecap=%27round%27/%3E%3C/g%3E%3C/svg%3E") right top/34px 19px no-repeat,url("data:image/svg+xml,%3Csvg xmlns=%27http://www.w3.org/2000/svg%27 viewBox=%270 0 40 12%27%3E%3Cpath d=%27M0 12V5Q10 0 20 4T40 5V9C37 9 36 11 34 11S31 9 28 9 25 12 22 12 20 9 16 9 12 10 9 10 6 9 3 9 0 10 0 10Z%27 fill=%27%23fff%27/%3E%3C/svg%3E") 0 3px/40px 12px repeat-x;background-clip:border-box;-webkit-mask:none;filter:drop-shadow(0 1px 1px rgba(30,50,80,.35))}' +
    'html.xm .btn-sm::before{top:-6px;height:14px;background-size:24px 14px,24px 14px,30px 9px}' +
    'html.xm .box:not(.fx-ticket),html.xm .fx-lift:not(.fx-ticket),html.xm h1{position:relative}' +
    'html.xm .box:not(.fx-ticket)::after,html.xm .fx-lift:not(.fx-ticket)::after,html.xm h1::before{content:"";position:absolute;top:-24px;left:-14px;width:46px;height:41px;pointer-events:none;z-index:3;background:url("data:image/svg+xml,%3Csvg xmlns=%27http://www.w3.org/2000/svg%27 viewBox=%270 0 52 46%27%3E%3Cpath d=%27M7 33 C9 17 19 6 33 5 C41 5 46 10 46 18 C42 15 38 15 35 18 C32 23 31 29 33 33 Z%27 fill=%27%23c8102e%27/%3E%3Cpath d=%27M22 32 C24 22 30 14 38 12 C42 12 45 14 46 18 C42 15 38 15 35 18 C32 23 31 29 33 33 Z%27 fill=%27%238f0a1a%27 opacity=%27.55%27/%3E%3Crect x=%273%27 y=%2730%27 width=%2735%27 height=%2711%27 rx=%275.5%27 fill=%27%23fff%27 stroke=%27%23cfdbe6%27/%3E%3Ccircle cx=%2746%27 cy=%2720%27 r=%275.5%27 fill=%27%23fff%27 stroke=%27%23cfdbe6%27/%3E%3C/svg%3E") center/contain no-repeat;transform:rotate(-20deg);filter:drop-shadow(0 2px 2px rgba(0,0,0,.35))}' +
    'html.xm h1::before{top:-.42em;left:-.3em;width:.9em;height:.8em;min-width:30px;min-height:27px}' +
    '@media (prefers-reduced-motion:reduce){.xm-top i,.xm-sleigh{animation:none}.xm-sleigh{display:none}}';
  document.head.appendChild(css);

  function mount() {
    var top = document.createElement('div');
    top.className = 'xm-top'; top.setAttribute('aria-hidden', 'true');
    top.innerHTML = '<i></i>';
    document.body.appendChild(top);

    var sl = new Image(); sl.className = 'xm-sleigh'; sl.alt = ''; sl.setAttribute('aria-hidden', 'true');
    sl.decoding = 'async'; sl.src = 'bgc/xm-trineo.webp';
    document.body.appendChild(sl);

    if (calm) return;
    var c = document.createElement('canvas'); c.className = 'xm-snow'; c.setAttribute('aria-hidden', 'true');
    document.body.appendChild(c);
    var x = c.getContext('2d'), W, Hh, dpr = Math.min(2, devicePixelRatio || 1), F = [];
    function size() { W = innerWidth; Hh = innerHeight; c.width = W * dpr; c.height = Hh * dpr; x.setTransform(dpr, 0, 0, dpr, 0, 0); }
    size(); addEventListener('resize', size);
    var N = Math.round(Math.min(90, W / 6));
    for (var i = 0; i < N; i++) F.push(mk(true));
    function mk(any) {
      var r = Math.random(), big = r > .86;
      return { x: Math.random() * W, y: any ? Math.random() * Hh : -12, s: big ? 5 + Math.random() * 4 : 1.2 + Math.random() * 2.4,
        v: big ? .5 + Math.random() * .4 : .4 + Math.random() * .9, a: Math.random() * 6.28, w: .4 + Math.random() * .8, big: big, rot: Math.random() * 6.28 };
    }
    function crystal(f) {
      x.save(); x.translate(f.x, f.y); x.rotate(f.rot); x.beginPath();
      for (var k = 0; k < 6; k++) { x.moveTo(0, 0); x.lineTo(0, -f.s); x.moveTo(0, -f.s * .55); x.lineTo(f.s * .3, -f.s * .8); x.moveTo(0, -f.s * .55); x.lineTo(-f.s * .3, -f.s * .8); x.rotate(Math.PI / 3); }
      x.stroke(); x.restore();
    }
    var last = 0;
    function tick(t) {
      requestAnimationFrame(tick);
      if (document.hidden || t - last < 30) return; last = t;
      x.clearRect(0, 0, W, Hh);
      x.fillStyle = 'rgba(255,255,255,.92)'; x.strokeStyle = 'rgba(255,255,255,.95)'; x.lineWidth = 1.1;
      x.shadowColor = 'rgba(70,90,120,.55)'; x.shadowBlur = 3;
      for (var i = 0; i < F.length; i++) {
        var f = F[i]; f.a += .02; f.y += f.v; f.x += Math.sin(f.a) * f.w * .6; f.rot += .006;
        if (f.y > Hh + 12) F[i] = mk(false);
        if (f.big) crystal(f); else { x.beginPath(); x.arc(f.x, f.y, f.s, 0, 6.28); x.fill(); }
      }
    }
    requestAnimationFrame(tick);
  }
  if (document.body) mount(); else document.addEventListener('DOMContentLoaded', mount);
})();
