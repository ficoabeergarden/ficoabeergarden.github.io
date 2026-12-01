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
