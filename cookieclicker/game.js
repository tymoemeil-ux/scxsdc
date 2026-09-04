/* ═══════════════════════════════════════════════════════════
   COOKIE CLICKER BUT IT'S ROBLOX
   Feat. admin panel (password: 11111), fake multiplayer,
   brainrot commands, events, announcements, lucks, boosts
   and 10,000,000,000 admin options.
   ═══════════════════════════════════════════════════════════ */

'use strict';

/* ─────────────── tiny utils ─────────────── */
const $ = s => document.querySelector(s);
const $$ = s => [...document.querySelectorAll(s)];
const rand = (a, b) => a + Math.random() * (b - a);
const randInt = (a, b) => Math.floor(rand(a, b + 1));
const pick = arr => arr[Math.floor(Math.random() * arr.length)];

const SUFFIXES = ['','K','M','B','T','Qa','Qi','Sx','Sp','Oc','No','Dc','Ud','Dd','Rz','Sg','Sk','Gy','Oh','Br'];
function fmt(n) {
  if (n === Infinity) return '∞';
  if (n < 0) return '-' + fmt(-n);
  if (n < 1000) return Math.floor(n).toLocaleString('en-US');
  let tier = Math.floor(Math.log10(n) / 3);
  if (tier >= SUFFIXES.length) tier = SUFFIXES.length - 1;
  const scaled = n / Math.pow(1000, tier);
  return (scaled >= 100 ? scaled.toFixed(0) : scaled.toFixed(2).replace(/\.?0+$/, '')) + SUFFIXES[tier];
}
function parseNum(str) {
  if (typeof str === 'number') return str;
  if (!str) return NaN;
  const m = String(str).toLowerCase().match(/^([\d.]+)(e\d+)?([kmbtrq]?)/);
  if (!m) return NaN;
  let v = parseFloat(m[1]);
  if (m[2]) v *= Math.pow(10, parseInt(m[2].slice(1)));
  const mults = { k:1e3, m:1e6, b:1e9, t:1e12, r:1e15, q:1e18 };
  if (m[3] && mults[m[3]]) v *= mults[m[3]];
  return v;
}
function mulberry32(a) {
  return function () {
    a |= 0; a = a + 0x6D2B79F5 | 0;
    let t = Math.imul(a ^ a >>> 15, 1 | a);
    t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t;
    return ((t ^ t >>> 14) >>> 0) / 4294967296;
  };
}
function hashStr(s) { let h = 2166136261; for (let i = 0; i < s.length; i++) { h ^= s.charCodeAt(i); h = Math.imul(h, 16777619); } return h >>> 0; }

/* ─────────────── tiny sound (web audio) ─────────────── */
let AC = null;
function beep(f = 500, d = .07, type = 'square', v = .06) {
  try {
    AC = AC || new (window.AudioContext || window.webkitAudioContext)();
    const o = AC.createOscillator(), g = AC.createGain();
    o.type = type; o.frequency.value = f; g.gain.value = v;
    o.connect(g); g.connect(AC.destination);
    o.start();
    g.gain.exponentialRampToValueAtTime(.0001, AC.currentTime + d);
    o.stop(AC.currentTime + d);
  } catch (e) {}
}
const sClick = () => beep(rand(380, 640), .06, 'square', .045);
const sCoin  = () => { beep(880, .08, 'triangle', .07); setTimeout(() => beep(1320, .12, 'triangle', .07), 70); };
const sBuy   = () => beep(700, .09, 'triangle', .07);
const sErr   = () => beep(140, .25, 'sawtooth', .06);

/* ─────────────── game data ─────────────── */
const BUILDINGS = [
  { id:'cursor',   name:'Noob Cursor',          icon:'👆', desc:'A noob clicks cookies for you', cost:15,        cps:0.1 },
  { id:'bacon',    name:'Bacon Hair',           icon:'🥓', desc:'Fresh out of the avatar shop',   cost:100,       cps:1 },
  { id:'grandma',  name:'Cookie Grandma',       icon:'👵', desc:'She bakes. She judges.',         cost:1100,      cps:8 },
  { id:'farm',     name:'Blox Wheat Farm',      icon:'🌾', desc:'Grows dough-wheat plants',       cost:12000,     cps:47 },
  { id:'factory',  name:'Cookie Factory',       icon:'🏭', desc:'Industrial cookie production',   cost:130000,    cps:260 },
  { id:'mine',     name:'Robux Mine',           icon:'⛏️', desc:'Wait, these are cookies?',       cost:1.4e6,     cps:1400 },
  { id:'bank',     name:'Blox National Bank',   icon:'🏦', desc:'Interest paid in cookies',       cost:20e6,      cps:7800 },
  { id:'temple',   name:'Builderman Temple',    icon:'🛕', desc:'Pray for cookies daily',         cost:330e6,     cps:44000 },
  { id:'wizard',   name:'Admin Wizard Tower',   icon:'🧙', desc:'Casts ":give cookies me"',       cost:5.1e9,     cps:260000 },
  { id:'mainframe',name:'1x1x1x1 Mainframe',    icon:'🖥️', desc:'Definitely not hacked',          cost:75e9,      cps:1.6e6 },
  { id:'toilet',   name:'Skibidi Toilet',       icon:'🚽', desc:'dop dop dop yes yes',            cost:1e12,      cps:10e6 },
  { id:'sigmahq',  name:'Sigma Grindset HQ',    icon:'🗿', desc:'the grind never stops',          cost:140e12,    cps:420e6 },
];

const UPGRADES = [
  { id:'c1', name:'Sturdier Finger',     icon:'👆', desc:'Clicking power x2',   cost:100,    req:50,    kind:'click', mult:2 },
  { id:'p1', name:'Bigger Ovens',        icon:'🔥', desc:'Buildings produce x2',cost:5000,   req:1000,   kind:'build', mult:2 },
  { id:'c2', name:'Iron Noob Fist',      icon:'🥊', desc:'Clicking power x2',   cost:2500,   req:2000,   kind:'click', mult:2 },
  { id:'p2', name:'Factory Overtime',    icon:'🏭', desc:'Buildings produce x2',cost:250000, req:100000, kind:'build', mult:2 },
  { id:'c3', name:'Golden Mouse',        icon:'🖱️', desc:'Clicking power x3',   cost:80000,  req:50000,  kind:'click', mult:3 },
  { id:'p3', name:'Robux-Powered Ovens', icon:'🪙', desc:'Buildings produce x2',cost:12e6,   req:5e6,    kind:'build', mult:2 },
  { id:'c4', name:'Sigma Clicker',       icon:'🗿', desc:'Clicking power x3',   cost:5e6,    req:3e6,    kind:'click', mult:3 },
  { id:'p4', name:'Admin Backdoor',      icon:'🔓', desc:'Buildings produce x3',cost:800e6,  req:300e6,  kind:'build', mult:3 },
  { id:'p5', name:'Skibidi Optimization',icon:'🚽', desc:'Buildings produce x3',cost:50e9,   req:20e9,   kind:'build', mult:3 },
];

/* ─────────────── state ─────────────── */
const SAVE_KEY = 'rbxCookieClickerTycoon_v1';
const ADMIN_PASSWORD = '11111';

const S = {
  cookies: 0, totalEarned: 0, clicks: 0, bobux: 0,
  buildings: {},        // id -> count
  upgrades: {},         // id -> true
  players: [],
  effects: {},          // id -> {until, cps, click, luckAdd, label}
  luck: 5, clickMult: 1, cpsMult: 1, speed: 1,
  chatSpam: true,
  adminUnlocked: false,
  optActivated: 0,
  nextGolden: 0,
};

function bldCount(id) { return S.buildings[id] || 0; }
function bldCost(b) { return Math.ceil(b.cost * Math.pow(1.15, bldCount(b.id))); }
function baseCps() {
  let c = 0;
  for (const b of BUILDINGS) c += b.cps * bldCount(b.id);
  return c;
}
function upMult(kind) {
  let m = 1;
  for (const u of UPGRADES) if (S.upgrades[u.id] && u.kind === kind) m *= u.mult;
  return m;
}
function effectMult(kind, now = Date.now()) {
  let m = 1;
  for (const id in S.effects) {
    const e = S.effects[id];
    if (now < e.until && e[kind]) m *= e[kind];
  }
  return m;
}
function luckNow(now = Date.now()) {
  let l = S.luck;
  for (const id in S.effects) { const e = S.effects[id]; if (now < e.until && e.luckAdd) l += e.luckAdd; }
  return Math.min(100, l);
}
function curCps() { return baseCps() * upMult('build') * S.cpsMult * effectMult('cps'); }
function curClick() {
  const cursorBonus = bldCount('cursor') * 0.1; // classic: cursors help clicks a little
  return Math.ceil((1 + cursorBonus) * upMult('click') * S.clickMult * effectMult('click'));
}

function addCookies(n) {
  S.cookies += n;
  S.totalEarned += Math.max(0, n);
}

/* ─────────────── save / load ─────────────── */
function save() {
  try {
    localStorage.setItem(SAVE_KEY, JSON.stringify({
      v: 1,
      cookies: S.cookies, totalEarned: S.totalEarned, clicks: S.clicks, bobux: S.bobux,
      b: S.buildings, u: S.upgrades, opt: S.optActivated,
      sets: { luck: S.luck, clickMult: S.clickMult, cpsMult: S.cpsMult, speed: S.speed, chatSpam: S.chatSpam },
    }));
  } catch (e) {}
}
function load() {
  try {
    const d = JSON.parse(localStorage.getItem(SAVE_KEY));
    if (!d) return;
    S.cookies = d.cookies || 0; S.totalEarned = d.totalEarned || 0;
    S.clicks = d.clicks || 0; S.bobux = d.bobux || 0;
    S.buildings = d.b || {}; S.upgrades = d.u || {};
    S.optActivated = d.opt || 0;
    if (d.sets) Object.assign(S, d.sets);
  } catch (e) {}
}

/* ─────────────── chat ─────────────── */
const chatBox = $('#chatBox');
function addChat(name, text, type = '') {
  const div = document.createElement('div');
  div.className = 'chat-msg ' + type;
  const tag = (type === 'admin') ? ' <span class="p-tag admin">ADMIN</span>' : '';
  div.innerHTML = `<span class="c-name">${name}${tag}:</span> <span class="c-text"></span>`;
  div.querySelector('.c-text').textContent = text;
  chatBox.appendChild(div);
  while (chatBox.children.length > 80) chatBox.removeChild(chatBox.firstChild);
  chatBox.scrollTop = chatBox.scrollHeight;
}

/* ─────────────── banners ─────────────── */
function banner(icon, title, text, kind = '', duration = 6000) {
  const b = document.createElement('div');
  b.className = 'banner ' + kind;
  b.innerHTML = `<div class="b-icon">${icon}</div><div><div class="b-title"></div><div class="b-text"></div></div>`;
  b.querySelector('.b-title').textContent = title;
  b.querySelector('.b-text').textContent = text;
  $('#bannerZone').appendChild(b);
  setTimeout(() => { b.classList.add('out'); setTimeout(() => b.remove(), 450); }, duration);
}

function toast(text) {
  const t = document.createElement('div');
  t.className = 'toast';
  t.textContent = text;
  document.body.appendChild(t);
  setTimeout(() => t.remove(), 2600);
}

/* ─────────────── fake multiplayer ─────────────── */
const NAME_A = ['xX_','Xx_','Itz','The','Real','Big','Lil','Pro','Noob','Bacon','Sigma','Skibidi','Rizz','Ohio','Gyatt','Tralala','Mewing','Fanum','Blox','Guest','1x1x','John','Jane','Builder','Tofuu','Doge','Chill','Chad','Karen','Gamer','Potato','Cooky','Brick','Stud'];
const NAME_B = ['Skibidi','Rizzler','Sigma','Ohio','Gyatt','Bacon','Noob','Cookie','Grandma','Toilet','Shark','Mew','Fanum','Bobux','Brick','Stud','Guest','Potato','Cat','Doge','Chill','Chad','Gamer','Lord','King','Queen','Boss','Kid','Man','Mouse','Hax','Ninja','Pirate','Zombie'];
const NAME_C = ['_Xx','Xx','99','69','123','420','YT','Roblox','_lol','_fr','_TV','Man','Kid','Lord','King','Queen','Boss','_offical','_alt','777','360','_squad'];
const TORSOS = ['#0f5eb8','#c13c3c','#3a8a2c','#8a5cf6','#e8862a','#2a9d8f','#d64a8b','#444','#f5cd30','#191970'];
const LEGS = ['#3a8a2c','#2c5aa0','#5a3a1f','#333','#7a1f1f','#6a1b9a'];

function makeName() {
  let n = pick(NAME_A) + pick(NAME_B);
  if (Math.random() < .6) n += pick(NAME_C);
  return n.slice(0, 22);
}
function makePlayer(name) {
  name = name || makeName();
  return {
    id: Math.random().toString(36).slice(2),
    name,
    cookies: randInt(0, 5000),
    head: '#f5cd30',
    torso: pick(TORSOS),
    legs: pick(LEGS),
    admin: false,
  };
}
function avatarHTML(p, big = false) {
  return `<div class="avatar ${big ? 'big' : 'mini'}" style="--head:${p.head};--torso:${p.torso};--legs:${p.legs}"><div class="a-head"></div><div class="a-torso"></div><div class="a-legL"></div><div class="a-legR"></div></div>`;
}

const CHAT_LINES = [
  'skibidi dop dop dop yes yes','who keeps stealing my cookies bro 😭','gyatt dang',
  'this game is actually sigma','fanum tax on the new kid fr','mewing since 2009 no cap',
  'tralalero tralala 🦈','anyone else lagging or is it just ohio','FREE BOBUX WHEN???',
  'i got banned for saying skibidi (not clickbait)','ratio + you fell off','W game W dev',
  'grandmas cookies kinda fresh ngl','addmultiplayer pls server is dead','is that a skibidi toilet behind you',
  'rizz too strong rn','nobody: me at 3am: mewing','admin pls give cookies i have 0',
  'this server is cooked','ohio moment 💀','🍪🍪🍪','who wants to trade bobux',
  'i think i saw builderman in game','click faster noobs','my cps is higher than ur iq',
  'new meta: grandmas only','wait this aint roblox','why is the toilet producing cookies',
  'sigma rule #42 never stop clicking','rizzing up the cookie rn','gyatt cookies lookin THICC',
];
const STEAL_REACTIONS = ['bro REALLY just stole my cookies 😭','REPORT ADMIN ABUSE!!!','that is NOT very sigma of you','my grandma saw that. she is disappointed','okay okay you can have them jeez','that was my college fund man','fanum tax but REVERSE?!?'];

function findPlayer(query) {
  if (!query) return pick(S.players);
  const q = query.toLowerCase();
  return S.players.find(p => p.name.toLowerCase().includes(q)) || null;
}

function addPlayers(n, silent = false) {
  let added = 0;
  for (let i = 0; i < n; i++) {
    if (S.players.length >= 60) break;
    const p = makePlayer();
    S.players.push(p);
    added++;
    if (!silent) {
      addChat('🔔 SERVER', `${p.name} joined the server.`, 'sys');
      if (Math.random() < .35) setTimeout(() => addChat(p.name, pick(CHAT_LINES)), rand(600, 2200));
    }
  }
  renderPlayers();
  return added;
}
function removePlayer(p, msg) {
  const row = document.querySelector(`[data-pid="${p.id}"]`);
  if (row) { row.classList.add('leaving'); setTimeout(() => renderPlayers(), 380); }
  S.players = S.players.filter(x => x.id !== p.id);
  if (msg) addChat('🔔 SERVER', msg, 'sys');
  setTimeout(renderPlayers, 400);
}
function kickPlayer(p, byAdmin = true) {
  if (!p) return false;
  removePlayer(p, byAdmin ? `${p.name} was kicked by an admin. 🥾` : `${p.name} left the server.`);
  return true;
}
function banPlayer(p) {
  if (!p) return false;
  removePlayer(p, `${p.name} was banned by an admin. 🔨 (ban hammer #${randInt(1000,9999)})`);
  return true;
}

function renderPlayers() {
  $('#playerCount').textContent = S.players.length + 1;
  const list = $('#playerList');
  list.innerHTML = `<div class="player-row" style="order:-1">${avatarHTML({head:'#f5cd30',torso:'#0f5eb8',legs:'#3a8a2c'})}
    <span class="p-name">You</span>${S.adminUnlocked ? '<span class="p-tag admin">ADMIN</span>' : ''}<span class="p-name" style="flex:0;color:var(--text-dimmer)">${fmt(S.cookies)}🍪</span></div>`
    + S.players.map(p => `
    <div class="player-row" data-pid="${p.id}">
      ${avatarHTML(p)}
      <span class="p-name">${p.name}</span>
      ${p.admin ? '<span class="p-tag admin">ADMIN</span>' : ''}
      <span style="flex:0;color:var(--text-dimmer);font-size:11px">${fmt(p.cookies)}🍪</span>
    </div>`).join('');

  const mp = $('#mpPlayerList');
  mp.innerHTML = S.players.map(p => `
    <div class="mp-player" data-pid="${p.id}">
      ${avatarHTML(p)}
      <span class="p-name">${p.name} <span style="color:var(--text-dimmer);font-weight:400">(${fmt(p.cookies)}🍪)</span></span>
      ${p.admin ? '<span class="p-tag admin">ADMIN</span>' : ''}
      <button class="steal" data-mp="steal" data-name="${p.name}">🦹 steal</button>
      <button class="give" data-mp="admin" data-name="${p.name}">⭐ admin</button>
      <button data-mp="kick" data-name="${p.name}">kick</button>
      <button data-mp="ban" data-name="${p.name}">ban</button>
    </div>`).join('') || '<div style="color:var(--text-dimmer);font-size:13px;padding:8px">No players online. Use addmultiplayer!</div>';
}

/* ─────────────── effects ─────────────── */
function addEffect(id, durSec, opts) {
  S.effects[id] = Object.assign({ until: Date.now() + durSec * 1000, cps: 1, click: 1, luckAdd: 0, label: id }, opts);
}
function activeEffectLabels(now = Date.now()) {
  const out = [];
  for (const id in S.effects) {
    const e = S.effects[id];
    if (now < e.until && e.label) out.push(`${e.label} (${Math.ceil((e.until - now) / 1000)}s)`);
  }
  return out;
}

/* ─────────────── core events ─────────────── */
function cmdFrenzy(sec = 30) {
  addEffect('frenzy', sec, { cps: 7, click: 7, label: '🔥 FRENZY x7' });
  banner('🔥', 'FRENZY!', `Cookie production x7 for ${sec} seconds!`, 'gold');
  document.body.classList.add('frenzy');
  setTimeout(() => document.body.classList.remove('frenzy'), sec * 1000);
  beep(200, .3, 'sawtooth', .08);
}
function cmdRain(sec = 12) {
  banner('🌧️', 'COOKIE RAIN!', 'Click the falling cookies before they hit the baseplate!', 'gold');
  const spawner = setInterval(() => {
    const c = document.createElement('img');
    c.src = 'assets/cookie.png';
    c.className = 'rain-cookie';
    c.style.left = rand(2, 92) + 'vw';
    c.style.top = '-60px';
    const dur = rand(2.5, 4);
    const gain = Math.max(Math.ceil(curCps() * 5), curClick() * 10, 25);
    c.onclick = e => {
      e.stopPropagation();
      addCookies(gain);
      floatAt(e.clientX, e.clientY, '+' + fmt(gain), 'rain');
      sCoin(); c.remove();
    };
    document.body.appendChild(c);
    requestAnimationFrame(() => { c.style.transition = `top ${dur}s linear`; c.style.top = '110vh'; });
    setTimeout(() => c.remove(), dur * 1000 + 200);
  }, 350);
  setTimeout(() => clearInterval(spawner), sec * 1000);
}
function cmdGrandma() {
  addEffect('grandma', 20, { cps: 5, click: .5, label: '👵 GRANDMAPOCALYPSE x5' });
  banner('👵', 'GRANDMAPOCALYPSE', 'The grandmas are angry... and productive. Production x5, clicks half. 20s.', 'red');
  addChat('👵 grandma #4', 'have a cookie dear. *stares*', 'sys');
}
function cmdLuckyDay() {
  addEffect('luckyday', 60, { luckAdd: 90, label: '🌈 LUCKY DAY' });
  banner('🌈', 'LUCKY DAY!', 'Golden cookies everywhere for 60 seconds!', 'purple');
}
function cmdClickStorm() {
  addEffect('clickstorm', 15, { click: 20, label: '⚡ CLICK STORM x20' });
  banner('⚡', 'CLICK STORM!', 'Click power x20 for 15 seconds! GO GO GO!', 'gold');
}
function cmdNuke() {
  addEffect('downtime', 5, { cps: 0, label: '💀 SERVER DOWN' });
  banner('💥', 'SERVER NUKE', 'Server restarting... expect 5 seconds of downtime.', 'red', 7000);
  const f = document.createElement('div');
  f.className = 'screen-flash';
  document.body.appendChild(f); setTimeout(() => f.remove(), 600);
  document.body.classList.add('shake'); setTimeout(() => document.body.classList.remove('shake'), 500);
  addChat('🔔 SERVER', 'server crashed?? what did you do', 'sys');
  sErr();
}
function cmdFreeBobux(n = 25) {
  S.bobux += n;
  banner('🪙', 'FREE BOBUX!', `You found ${n} Bobux under the baseplate! (not a scam)`, 'gold');
  sCoin();
}
function cmdOhio() {
  banner('🌪️', 'OHIO EVENT', 'Players are being teleported to Ohio. Pray.', 'brainrot', 7000);
  document.body.classList.add('shake'); setTimeout(() => document.body.classList.remove('shake'), 500);
  const iv = setInterval(() => {
    if (Math.random() < .6 && S.players.length > 2) {
      const p = pick(S.players);
      removePlayer(p, `${p.name} was sent to Ohio and never came back. 🌪️`);
    }
    if (Math.random() < .3) document.body.classList.add('shake'), setTimeout(() => document.body.classList.remove('shake'), 250);
  }, 1200);
  setTimeout(() => clearInterval(iv), 8000);
}
function cmdParty() {
  banner('🎉', 'SERVER PARTY!', 'An admin started a party. Double chaos!', 'purple');
  cmdFrenzy(30);
  setTimeout(cmdRain, 800);
}

/* ─────────────── brainrot commands ─────────────── */
function cmdSkibidi() {
  addEffect('skibidi', 30, { cps: 3, label: '🚽 SKIBIDI x3' });
  banner('🚽', 'SKIBIDI TOILET INVASION', 'Toilets overrun the server. Production x3 for 30s. dop dop yes yes', 'brainrot');
  addChat('xX_SkibidiXx', 'SKIBIDI DOP DOP DOP 💀💀', 'sys');
  for (let i = 0; i < 12; i++) {
    setTimeout(() => {
      const t = document.createElement('div');
      t.className = 'fx-emoji';
      t.textContent = '🚽';
      t.style.left = rand(2, 90) + 'vw';
      t.style.top = '-70px';
      const dur = rand(2.2, 3.6);
      t.onclick = e => {
        e.stopPropagation();
        const g = randInt(1000, 50000) * Math.max(1, curCps() / 100);
        addCookies(g);
        floatAt(e.clientX, e.clientY, '+' + fmt(g), 'gold');
        sCoin(); t.remove();
      };
      document.body.appendChild(t);
      requestAnimationFrame(() => { t.style.transition = `top ${dur}s linear`; t.style.top = '110vh'; });
      setTimeout(() => t.remove(), dur * 1000 + 200);
    }, i * 260);
  }
}
function cmdSigma() {
  addEffect('sigma', 30, { cps: 10, label: '🗿 SIGMA x10' });
  banner('🗿', 'SIGMA GRINDSET', 'Production x10. The grind never stops. 30 seconds.', 'brainrot');
  addChat('SigmaRizzler99', 'what the sigma 💀', 'sys');
}
function cmdRizz(target) {
  const p = target || pick(S.players);
  if (!p) return cprint('err', 'No players to rizz. Use addmultiplayer first.');
  const amount = Math.max(p.cookies, 69);
  addCookies(amount);
  p.cookies = 0;
  banner('😏', 'UNSPOKEN RIZZ', `You rizzed ${p.name} so hard they gave you ${fmt(amount)} cookies.`, 'brainrot');
  addChat(p.name, pick(['okay fine... take the cookies 🫠', 'the rizz worked... im cooked', 'fine. theyre yours. wow.', 'nobody has ever rizzed me like that']), 'sys');
  sCoin();
}
function cmdGyatt() {
  banner('🌽', 'GYATT COOKIE!', 'A giant cookie appeared. CLICK IT!', 'brainrot', 9000);
  const g = document.createElement('img');
  g.src = 'assets/cookie.png';
  g.className = 'golden-cookie';
  g.style.width = g.style.height = '170px';
  g.style.position = 'fixed';
  g.style.left = 'calc(50% - 85px)'; g.style.top = '60vh';
  g.style.zIndex = 150;
  const reward = Math.max(Math.ceil(curCps() * 600), Math.ceil(S.cookies * 0.08), 5000);
  const onClick = e => {
    e.stopPropagation();
    addCookies(reward);
    floatAt(window.innerWidth / 2, window.innerHeight / 2, '+' + fmt(reward), 'gold');
    banner('🌽', 'GYATT!', `You clicked the giant cookie for ${fmt(reward)} cookies!`, 'brainrot', 4000);
    sCoin(); g.remove();
  };
  g.onclick = onClick;
  document.body.appendChild(g);
  setTimeout(() => g.remove(), 9000);
}
function cmdFanumTax() {
  const tax = Math.ceil(S.cookies * 0.13);
  addEffect('fanum', 60, { cps: 5, label: '🧾 FANUM TAX x5' });
  banner('🧾', 'FANUM TAX!', `13% of your cookies (${fmt(tax)}) were fanum-taxed... but production x5 for 60s.`, 'brainrot');
  addChat('FanumTaxed', '🧾 tax collected. thank u for ur contribution', 'sys');
}
function cmdMewing() {
  addEffect('mewing', 20, { click: 5, label: '😤 MEWING x5 clicks' });
  banner('😤', 'GRANDMAS MEWING', 'All grandmas started mewing. Click power x5 for 20s.', 'brainrot');
  addChat('👵 grandma #1', 'mewing since 1947 dear', 'sys');
}
function cmdTralala() {
  banner('🦈', 'TRALALERO TRALALA!', 'A shark is swimming across the server. Click it!', 'brainrot', 9000);
  const s = document.createElement('div');
  s.className = 'fx-emoji';
  s.textContent = '🦈';
  s.style.fontSize = '100px';
  s.style.top = rand(30, 65) + 'vh';
  s.style.left = '-120px';
  s.style.transition = 'left 7s linear';
  const reward = Math.max(Math.ceil(curCps() * 300), 2000);
  s.onclick = e => {
    e.stopPropagation();
    addCookies(reward);
    floatAt(e.clientX, e.clientY, '+' + fmt(reward), 'gold');
    addChat('TralalaShark', 'tralalero tralala 🦈', 'sys');
    sCoin(); s.remove();
  };
  document.body.appendChild(s);
  requestAnimationFrame(() => { s.style.left = '110vw'; });
  setTimeout(() => s.remove(), 7200);
}
function cmdBrainrotMax() {
  banner('🧠', 'BRAINROT MAXIMUM', 'Every brainrot event at once. Science has gone too far.', 'brainrot', 9000);
  addChat('🔔 SERVER', 'BRAINROT LEVELS CRITICAL 📈📈📈', 'sys');
  cmdSkibidi();
  setTimeout(cmdSigma, 600);
  setTimeout(cmdGyatt, 1200);
  setTimeout(cmdTralala, 1800);
  setTimeout(cmdOhio, 2400);
}
function cmdSteal(targetName) {
  if (!S.players.length) return cprint('err', 'No players in the server. Try: addmultiplayer 10');
  const p = findPlayer(targetName);
  if (!p) return cprint('err', `Player "${targetName}" not found.`);
  const pct = rand(0.5, 0.9);
  let amount = Math.floor(p.cookies * pct);
  if (amount < 69) amount = 69; // they had cookies in their other pocket
  addCookies(amount);
  p.cookies = Math.max(0, p.cookies - amount);
  banner('🦹', 'BRAINROT STEAL!', `You stole ${fmt(amount)} cookies from ${p.name}!`, 'brainrot');
  addChat(p.name, pick(STEAL_REACTIONS), 'sys');
  const stage = $('#cookieStage');
  floatAt(stage.getBoundingClientRect().left + stage.offsetWidth / 2, stage.getBoundingClientRect().top + 40, '🦹 +' + fmt(amount), 'gold');
  sCoin();
  renderPlayers();
}

/* ─────────────── golden cookies ─────────────── */
function spawnGolden() {
  if ($$('#cookieStage .golden-cookie').length >= 3) return;
  if (Math.random() < .12) { spawnSkibidiTreat(); return; }
  const stage = $('#cookieStage');
  const g = document.createElement('img');
  g.src = 'assets/cookie.png';
  g.className = 'golden-cookie';
  const size = rand(58, 84);
  g.style.width = g.style.height = size + 'px';
  g.style.left = rand(6, 78) + '%';
  g.style.top = rand(8, 78) + '%';
  g.onclick = e => {
    e.stopPropagation();
    const roll = Math.random();
    const r = g.getBoundingClientRect();
    if (roll < .2) {
      cmdFrenzy(20);
    } else if (roll < .32) {
      cmdClickStorm();
    } else if (roll < .42) {
      S.bobux += 5;
      floatAt(r.left + 30, r.top, '+5 🪙', 'gold');
      banner('🪙', 'GOLDEN BOBUX!', 'The golden cookie contained 5 Bobux!', 'gold', 3500);
    } else {
      const reward = Math.max(Math.ceil(curCps() * 90), Math.ceil(S.cookies * 0.15), 100);
      addCookies(reward);
      floatAt(r.left + 30, r.top, '+' + fmt(reward), 'gold');
    }
    sCoin();
    g.remove();
  };
  stage.appendChild(g);
  setTimeout(() => g.remove(), 9000);
}
function spawnSkibidiTreat() {
  const stage = $('#cookieStage');
  const t = document.createElement('div');
  t.className = 'golden-cookie';
  t.style.background = 'transparent';
  t.style.fontSize = '60px';
  t.style.display = 'flex'; t.style.alignItems = 'center'; t.style.justifyContent = 'center';
  t.textContent = '🚽';
  t.style.left = rand(10, 75) + '%';
  t.style.top = rand(10, 75) + '%';
  t.onclick = e => {
    e.stopPropagation();
    const reward = Math.max(Math.ceil(curCps() * 200), 5000);
    addCookies(reward);
    const r = t.getBoundingClientRect();
    floatAt(r.left + 30, r.top, '🚽 +' + fmt(reward), 'gold');
    addEffect('skibidi', 15, { cps: 3, label: '🚽 SKIBIDI x3' });
    banner('🚽', 'SKIBIDI COOKIE!', 'dop dop dop yes yes — production x3 for 15s!', 'brainrot', 4000);
    sCoin();
    t.remove();
  };
  stage.appendChild(t);
  setTimeout(() => t.remove(), 9000);
}

/* ─────────────── clicking ─────────────── */
function floatAt(x, y, text, cls = '') {
  const f = document.createElement('div');
  f.className = 'float-num ' + cls;
  f.textContent = text;
  f.style.left = x + 'px';
  f.style.top = y + 'px';
  f.style.position = 'fixed';
  document.body.appendChild(f);
  setTimeout(() => f.remove(), 1200);
}
function crumbs(x, y) {
  for (let i = 0; i < 6; i++) {
    const c = document.createElement('div');
    c.className = 'crumb';
    c.style.left = x + 'px'; c.style.top = y + 'px'; c.style.position = 'fixed';
    const ang = rand(0, Math.PI * 2), d = rand(40, 110);
    c.style.setProperty('--dx', Math.cos(ang) * d + 'px');
    c.style.setProperty('--dy', Math.sin(ang) * d + 'px');
    document.body.appendChild(c);
    setTimeout(() => c.remove(), 700);
  }
}
function doClick(e) {
  const gain = curClick();
  addCookies(gain);
  S.clicks++;
  const x = e ? e.clientX : window.innerWidth / 2;
  const y = e ? e.clientY : window.innerHeight / 2;
  floatAt(x + rand(-15, 15), y - 10, '+' + fmt(gain));
  crumbs(x, y);
  sClick();
  const ck = $('#bigCookie');
  ck.classList.add('squish');
  setTimeout(() => ck.classList.remove('squish'), 80);
}

/* ─────────────── store ─────────────── */
let storeTab = 'buildings';
function renderStore() {
  const list = $('#storeList');
  if (storeTab === 'buildings') {
    list.innerHTML = BUILDINGS.map(b => {
      const n = bldCount(b.id), cost = bldCost(b);
      const locked = BUILDINGS.indexOf(b) > 1 && S.totalEarned < b.cost * 0.35 && n === 0;
      const afford = S.cookies >= cost;
      return `<div class="store-item ${locked ? 'locked' : ''} ${afford ? 'affordable' : ''}" data-bid="${b.id}">
        <div class="si-icon">${locked ? '🔒' : b.icon}</div>
        <div class="si-info">
          <div class="si-name">${b.name}</div>
          <div class="si-desc">${b.desc} · <b style="color:#9be7ff">+${fmt(b.cps)}/s</b></div>
        </div>
        <div style="text-align:right">
          <div class="si-cost ${afford ? '' : 'cant'}">${fmt(cost)} 🍪</div>
        </div>
        <div class="si-count">${n}</div>
      </div>`;
    }).join('');
  } else {
    const avail = UPGRADES.filter(u => !S.upgrades[u.id] && S.totalEarned >= u.req * 0.4);
    if (!avail.length) {
      list.innerHTML = '<div style="color:var(--text-dimmer);text-align:center;padding:30px;font-size:14px">No upgrades available yet.<br>Keep baking! 🍪</div>';
      return;
    }
    list.innerHTML = avail.map(u => {
      const afford = S.cookies >= u.cost;
      return `<div class="store-item upgrade-item ${afford ? 'affordable' : ''}" data-uid="${u.id}">
        <div class="si-icon">${u.icon}</div>
        <div class="si-info">
          <div class="si-name">${u.name}</div>
          <div class="si-desc">${u.desc}</div>
        </div>
        <div class="si-cost ${afford ? '' : 'cant'}">${fmt(u.cost)} 🍪</div>
      </div>`;
    }).join('');
  }
}
$('#storeList').addEventListener('click', e => {
  const bi = e.target.closest('[data-bid]');
  const ui = e.target.closest('[data-uid]');
  if (bi) {
    const b = BUILDINGS.find(x => x.id === bi.dataset.bid);
    const cost = bldCost(b);
    if (S.cookies >= cost) {
      S.cookies -= cost;
      S.buildings[b.id] = bldCount(b.id) + 1;
      sBuy(); renderStore();
    } else sErr();
  } else if (ui) {
    const u = UPGRADES.find(x => x.id === ui.dataset.uid);
    if (S.cookies >= u.cost) {
      S.cookies -= u.cost;
      S.upgrades[u.id] = true;
      sBuy(); renderStore();
      banner(u.icon, 'UPGRADE PURCHASED!', `${u.name} — ${u.desc}`, 'purple', 3500);
    } else sErr();
  }
});
setupStoreTabs();
function setupStoreTabs() {
  $$('.panel-tabs .ptab').forEach(btn => {
    btn.onclick = () => {
      const group = btn.closest('.panel');
      group.querySelectorAll('.ptab').forEach(b => b.classList.remove('active'));
      btn.classList.add('active');
      if (btn.dataset.store) { storeTab = btn.dataset.store; renderStore(); }
      if (btn.dataset.side) {
        const players = group.querySelector('#playerList');
        const chat = group.querySelector('#chatBox');
        if (btn.dataset.side === 'players') { players.classList.remove('hidden'); chat.classList.add('hidden'); }
        else { chat.classList.remove('hidden'); players.classList.add('hidden'); }
      }
    };
  });
}

/* ─────────────── admin: login ─────────────── */
const modal = $('#adminModal');
$('#adminGear').onclick = () => { modal.classList.remove('hidden'); setTimeout(() => $('#adminPass').focus(), 50); };
$('#adminClose').onclick = () => modal.classList.add('hidden');
modal.addEventListener('click', e => { if (e.target === modal) modal.classList.add('hidden'); });
$('#spoiler').textContent = '11111';

function tryLogin() {
  const pass = $('#adminPass');
  if (pass.value === ADMIN_PASSWORD) {
    S.adminUnlocked = true;
    $('#adminLogin').classList.add('hidden');
    $('#adminPanel').classList.remove('hidden');
    cprint('ok', '✔ Access granted. Welcome, moderator.');
    cprint('out', 'Type "help" for the command list. There are 10,000,000,000 things you can do.');
    banner('🛡️', 'ADMIN MODE', 'You are now logged in as a moderator. With great power...', 'red', 5000);
    addChat('🔔 SERVER', 'An admin joined the server. Behave. 👀', 'admin');
    renderPlayers();
    sCoin();
  } else {
    pass.classList.add('wrong');
    $('#adminLoginErr').textContent = '❌ Wrong password. The ban hammer is warming up.';
    sErr();
    setTimeout(() => pass.classList.remove('wrong'), 500);
  }
}
$('#adminLoginBtn').onclick = tryLogin;
$('#adminPass').addEventListener('keydown', e => { if (e.key === 'Enter') tryLogin(); });

/* ─────────────── admin: tabs ─────────────── */
$$('.atab').forEach(t => t.onclick = () => {
  $$('.atab').forEach(x => x.classList.remove('active'));
  $$('.apanel').forEach(x => x.classList.remove('active'));
  t.classList.add('active');
  $('#atab-' + t.dataset.atab).classList.add('active');
  if (t.dataset.atab === 'options') renderOptions();
  if (t.dataset.atab === 'multiplayer') renderPlayers();
});

/* ─────────────── admin: console ─────────────── */
const conLog = $('#consoleLog');
function cprint(type, text) {
  const d = document.createElement('div');
  d.className = 'clog ' + type;
  d.textContent = text;
  conLog.appendChild(d);
  conLog.scrollTop = conLog.scrollHeight;
}
const cmdHistory = [];
let histIdx = -1;

function runCmd(raw) {
  const line = raw.trim();
  if (!line) return;
  cprint('in', '> ' + line);
  cmdHistory.unshift(line); histIdx = -1;
  const parts = line.toLowerCase().split(/\s+/);
  const cmd = parts[0];
  const args = parts.slice(1);
  const argStr = line.slice(cmd.length).trim();

  switch (cmd) {
    case 'help': {
      cprint('gold', '═══ ADMIN COMMANDS ═══');
      cprint('out', 'give <cookies|bobux> <n>  ·  addmultiplayer [n]  ·  players');
      cprint('out', 'kick <name|all>  ·  ban <name|random>  ·  pardon <name>  ·  admin <name>');
      cprint('out', 'steal [name]  ·  rizz [name]  ·  announce <text>  ·  say <text>');
      cprint('out', 'luck <0-100>  ·  boost <click|cps|all> <x>  ·  speed <x>');
      cprint('out', 'EVENTS: frenzy · rain · golden · grandma · luckyday · clickstorm · nuke · freebobux · ohio · party');
      cprint('rot',  'BRAINROT: skibidi · sigma · rizz · gyatt · fanumtax · mewing · tralala · ohio · brainrot · steal');
      cprint('out', 'chatspam · save · wipe · clear · noclip · kill');
      cprint('gold', 'There are also 10,000,000,000 options in the "10B Options" tab.');
      break;
    }
    case 'give': {
      const what = (['bobux', 'robux'].includes(args[0]) ? 'bobux' : 'cookies');
      const n = parseNum(what === 'bobux' ? args[1] : (args[0] === 'cookies' ? args[1] : args[0])) || 1000000;
      if (what === 'bobux') { S.bobux += Math.floor(n); cprint('ok', `Gave ${fmt(n)} Bobux.`); }
      else { addCookies(n); cprint('ok', `Gave ${fmt(n)} cookies.`); }
      sCoin();
      break;
    }
    case 'addmultiplayer': case 'addplayers': case 'players': {
      const n = Math.min(60, Math.max(1, parseInt(args[0]) || randInt(3, 8)));
      const added = addPlayers(n);
      cprint('ok', `addmultiplayer: ${added} player(s) joined. Server pop: ${S.players.length + 1}.`);
      break;
    }
    case 'kick': {
      if (args[0] === 'all') {
        const n = S.players.length;
        [...S.players].forEach(p => kickPlayer(p));
        cprint('ok', `Kicked ${n} players. Server is now a ghost town.`);
      } else if (kickPlayer(findPlayer(argStr))) {
        cprint('ok', `Kicked ${argStr}.`);
      } else { cprint('err', 'Player not found.'); sErr(); }
      break;
    }
    case 'ban': {
      let p = args[0] === 'random' ? pick(S.players) : findPlayer(argStr);
      if (banPlayer(p)) cprint('ok', `🔨 Banned ${p.name}. The ban hammer feasts.`);
      else { cprint('err', 'Player not found.'); sErr(); }
      break;
    }
    case 'pardon': case 'unban':
      cprint('out', `You pardoned ${argStr || 'someone'}. They are overjoyed (they will not be coming back).`);
      break;
    case 'admin': case 'giveadmin': {
      const p = findPlayer(argStr);
      if (p) { p.admin = true; renderPlayers(); cprint('ok', `⭐ ${p.name} is now an admin. May god have mercy.`); addChat('🔔 SERVER', `${p.name} was given admin by You.`, 'admin'); }
      else { cprint('err', 'Player not found.'); sErr(); }
      break;
    }
    case 'steal': cmdSteal(argStr); cprint('rot', `🦹 steal command executed on "${argStr || 'random victim'}".`); break;
    case 'rizz': cmdRizz(findPlayer(argStr)); cprint('rot', '😏 rizz deployed.'); break;
    case 'announce': case 'broadcast': {
      if (!argStr) { cprint('err', 'Usage: announce <text>'); break; }
      banner('📢', 'SERVER ANNOUNCEMENT', argStr, 'gold', 7000);
      addChat('📢 ADMIN', argStr, 'admin');
      cprint('ok', 'Announcement sent.');
      break;
    }
    case 'say': {
      if (!argStr) break;
      addChat('You', argStr, S.adminUnlocked ? 'admin' : 'me');
      break;
    }
    case 'luck': {
      const v = Math.max(0, Math.min(100, parseInt(args[0])));
      if (isNaN(v)) { cprint('err', 'Usage: luck <0-100>'); break; }
      S.luck = v; $('#luckSlider').value = v; $('#luckVal').textContent = v + '%';
      cprint('ok', `Golden cookie luck set to ${v}%.`);
      break;
    }
    case 'boost': {
      const x = parseNum(args[1]) || 2;
      if (args[0] === 'click') { S.clickMult = x; $('#clickMultSlider').value = Math.min(100, x); $('#clickMultVal').textContent = 'x' + x; }
      else if (args[0] === 'cps') { S.cpsMult = x; $('#cpsMultSlider').value = Math.min(100, x); $('#cpsMultVal').textContent = 'x' + x; }
      else if (args[0] === 'all') { S.clickMult = x; S.cpsMult = x; $('#clickMultSlider').value = $('#cpsMultSlider').value = Math.min(100, x); $('#clickMultVal').textContent = $('#cpsMultVal').textContent = 'x' + x; }
      else { cprint('err', 'Usage: boost <click|cps|all> <x>'); break; }
      cprint('ok', `Boost set to x${x}.`);
      break;
    }
    case 'speed': {
      const x = Math.max(1, Math.min(10, parseNum(args[0]) || 1));
      S.speed = x; $('#speedSlider').value = x; $('#speedVal').textContent = 'x' + x;
      cprint('ok', `Game speed x${x}.`);
      break;
    }
    case 'frenzy': cmdFrenzy(parseInt(args[0]) || 30); cprint('ok', 'Frenzy started.'); break;
    case 'rain': cmdRain(parseInt(args[0]) || 12); cprint('ok', 'Cookie rain started.'); break;
    case 'golden': case 'gold': spawnGolden(); cprint('ok', 'Golden cookie spawned.'); break;
    case 'grandma': case 'grandmapocalypse': cmdGrandma(); cprint('ok', 'Grandmapocalypse engaged.'); break;
    case 'luckyday': case 'lucky': cmdLuckyDay(); cprint('ok', 'Lucky day!'); break;
    case 'clickstorm': cmdClickStorm(); cprint('ok', 'Click storm!'); break;
    case 'nuke': cmdNuke(); cprint('err', '...you actually pressed it.'); break;
    case 'freebobux': case 'bobux': cmdFreeBobux(parseInt(args[0]) || 25); cprint('ok', 'Free bobux distributed.'); break;
    case 'ohio': cmdOhio(); cprint('rot', '🌪️ Ohio event.'); break;
    case 'party': cmdParty(); cprint('ok', 'Party started!'); break;
    case 'skibidi': cmdSkibidi(); cprint('rot', '🚽 skibidi toilet invasion. dop dop yes yes.'); break;
    case 'sigma': cmdSigma(); cprint('rot', '🗿 sigma grindset activated.'); break;
    case 'gyatt': cmdGyatt(); cprint('rot', '🌽 gyatt cookie summoned.'); break;
    case 'fanumtax': case 'fanum': cmdFanumTax(); cprint('rot', '🧾 fanum tax collected.'); break;
    case 'mewing': cmdMewing(); cprint('rot', '😤 grandmas are now mewing.'); break;
    case 'tralala': case 'shark': cmdTralala(); cprint('rot', '🦈 tralalero tralala.'); break;
    case 'brainrot': cmdBrainrotMax(); cprint('rot', '🧠 BRAINROT MAXIMUM. god help us all.'); break;
    case 'chatspam': S.chatSpam = !S.chatSpam; cprint('ok', `Chat spam ${S.chatSpam ? 'enabled' : 'disabled'}.`); break;
    case 'save': save(); cprint('ok', 'Game saved.'); break;
    case 'wipe': case 'reset':
      localStorage.removeItem(SAVE_KEY); location.reload(); break;
    case 'clear': conLog.innerHTML = ''; break;
    case 'noclip': cprint('out', 'noclip enabled — you can now walk through walls. (in your dreams.)'); break;
    case 'kill': banner('💀', 'YOU DIED', 'respawning... (classic Roblox moment)', 'red', 3000); cprint('out', 'you died. respawned at spawn.'); break;
    case 'about': cprint('gold', 'Cookie Clicker BUT it\'s Roblox — admin panel edition. Password was 11111. You are welcome.'); break;
    default:
      // maybe it's a number? give cookies
      const n = parseNum(line);
      if (!isNaN(n)) { addCookies(n); cprint('ok', `Gave ${fmt(n)} cookies. (lazy admin detected)`); break; }
      cprint('err', `Unknown command: "${cmd}". Type "help".`); sErr();
  }
}

$('#consoleInput').addEventListener('keydown', e => {
  if (e.key === 'Enter') { runCmd(e.target.value); e.target.value = ''; }
  else if (e.key === 'ArrowUp') { e.preventDefault(); histIdx = Math.min(histIdx + 1, cmdHistory.length - 1); if (histIdx >= 0) e.target.value = cmdHistory[histIdx]; }
  else if (e.key === 'ArrowDown') { e.preventDefault(); histIdx = Math.max(histIdx - 1, -1); e.target.value = histIdx < 0 ? '' : cmdHistory[histIdx]; }
});
$$('.qcmd').forEach(b => b.onclick = () => runCmd(b.dataset.cmd));

/* chat input — "/cmd" runs admin commands */
$('#chatInput').addEventListener('keydown', e => {
  if (e.key !== 'Enter' || !e.target.value.trim()) return;
  const v = e.target.value.trim();
  if (v.startsWith('/') && S.adminUnlocked) {
    runCmd(v.slice(1));
  } else {
    addChat('You', v, S.adminUnlocked ? 'admin' : 'me');
  }
  e.target.value = '';
});

/* ─────────────── admin: events grid ─────────────── */
const EVENT_BUTTONS = [
  ['🔥 Cookie Frenzy', 'Production x7 for 30 seconds', () => cmdFrenzy()],
  ['🌧️ Cookie Rain', 'Cookies fall from the sky (12s)', () => cmdRain()],
  ['🍀 Golden Cookie', 'Spawn one right now', () => spawnGolden()],
  ['👵 Grandmapocalypse', 'Production x5, clicks halved (20s)', () => cmdGrandma()],
  ['🌈 Lucky Day', '+90% golden luck for 60s', () => cmdLuckyDay()],
  ['⚡ Click Storm', 'Click power x20 for 15s', () => cmdClickStorm()],
  ['💀 Nuke Server', 'Explodes. 5s server downtime.', () => cmdNuke()],
  ['🪙 Free Bobux', '+25 premium Bobux', () => cmdFreeBobux()],
  ['🌪️ Ohio Chaos', 'Players get sent to Ohio (8s)', () => cmdOhio()],
  ['🎉 Server Party', 'Frenzy + rain at once', () => cmdParty()],
];
$('#eventGrid').innerHTML = EVENT_BUTTONS.map(([t, d, f], i) =>
  `<button class="adm-btn" data-ev="${i}">${t}<small>${d}</small></button>`).join('');
$('#eventGrid').addEventListener('click', e => {
  const b = e.target.closest('[data-ev]');
  if (b) { EVENT_BUTTONS[+b.dataset.ev][2](); cprint('ok', `Event triggered: ${EVENT_BUTTONS[+b.dataset.ev][0]}`); }
});

/* ─────────────── admin: announcements ─────────────── */
const ANNOUNCE_TEMPLATES = [
  '⚠️ Server maintenance in 5 minutes! (lol no)',
  '🎉 FREE BOBUX for everyone! (this is a lie)',
  '👕 New catalog item: Bacon Hair Supreme is out!',
  '🚽 Skibidi toilet detected in sector 7. Evacuate.',
  '🔨 Ban wave incoming... behave yourselves.',
  '🍪 Double cookies weekend starts RIGHT NOW!',
  '🗿 Sigma rule #42: never stop clicking the cookie.',
  '😤 Everyone start mewing immediately. This is mandatory.',
  '🦈 Shark spotted in the server pool. Do not feed.',
  '💀 If you see 1x1x1x1, do NOT make eye contact.',
];
$('#announceTemplates').innerHTML = ANNOUNCE_TEMPLATES.map((t, i) =>
  `<button class="adm-btn" data-an="${i}">${t.replace(/^(\S+)/, '$1')}<small>Click to broadcast</small></button>`).join('');
$('#announceTemplates').addEventListener('click', e => {
  const b = e.target.closest('[data-an]');
  if (b) { const t = ANNOUNCE_TEMPLATES[+b.dataset.an]; banner('📢', 'SERVER ANNOUNCEMENT', t, 'gold', 7000); addChat('📢 ADMIN', t, 'admin'); cprint('ok', 'Announcement sent.'); }
});
$('#announceSend').onclick = () => {
  const v = $('#announceText').value.trim();
  if (!v) return;
  banner('📢', 'SERVER ANNOUNCEMENT', v, 'gold', 7000);
  addChat('📢 ADMIN', v, 'admin');
  cprint('ok', 'Announcement sent: ' + v);
  $('#announceText').value = '';
};

/* ─────────────── admin: sliders / boosts ─────────────── */
$('#luckSlider').oninput = e => { S.luck = +e.target.value; $('#luckVal').textContent = e.target.value + '%'; };
$('#clickMultSlider').oninput = e => { S.clickMult = +e.target.value; $('#clickMultVal').textContent = 'x' + e.target.value; };
$('#cpsMultSlider').oninput = e => { S.cpsMult = +e.target.value; $('#cpsMultVal').textContent = 'x' + e.target.value; };
$('#speedSlider').oninput = e => { S.speed = +e.target.value; $('#speedVal').textContent = 'x' + e.target.value; };
$$('#atab-boosts [data-act]').forEach(b => b.onclick = () => {
  switch (b.dataset.act) {
    case 'frenzy': cmdFrenzy(); break;
    case 'clickstorm': cmdClickStorm(); break;
    case 'luckyday': cmdLuckyDay(); break;
    case 'resetboosts':
      S.luck = 5; S.clickMult = 1; S.cpsMult = 1; S.speed = 1; S.effects = {};
      $('#luckSlider').value = 5; $('#luckVal').textContent = '5%';
      $('#clickMultSlider').value = 1; $('#clickMultVal').textContent = 'x1';
      $('#cpsMultSlider').value = 1; $('#cpsMultVal').textContent = 'x1';
      $('#speedSlider').value = 1; $('#speedVal').textContent = 'x1';
      document.body.classList.remove('frenzy');
      cprint('ok', 'All boosts reset.');
      break;
  }
});

/* ─────────────── admin: multiplayer tab ─────────────── */
$$('#atab-multiplayer [data-act]').forEach(b => b.onclick = () => {
  switch (b.dataset.act) {
    case 'addmp1': addPlayers(1); cprint('ok', 'addmultiplayer 1'); break;
    case 'addmp5': addPlayers(5); cprint('ok', 'addmultiplayer 5'); break;
    case 'addmp20': addPlayers(20); cprint('ok', 'addmultiplayer 20'); break;
    case 'kickall': { const n = S.players.length; [...S.players].forEach(p => kickPlayer(p)); cprint('ok', `Kicked all ${n} players.`); break; }
    case 'banrandom': { const p = pick(S.players); if (banPlayer(p)) cprint('ok', `Banned ${p.name} (random).`); break; }
    case 'chatspam': S.chatSpam = !S.chatSpam; toast('Chat spam ' + (S.chatSpam ? 'ON' : 'OFF')); cprint('ok', 'chatspam toggled'); break;
  }
});
$('#mpPlayerList').addEventListener('click', e => {
  const b = e.target.closest('[data-mp]');
  if (!b) return;
  const p = findPlayer(b.dataset.name);
  if (!p) return;
  if (b.dataset.mp === 'kick') { kickPlayer(p); cprint('ok', `Kicked ${p.name}.`); }
  else if (b.dataset.mp === 'ban') { banPlayer(p); cprint('ok', `Banned ${p.name}.`); }
  else if (b.dataset.mp === 'admin') { p.admin = true; renderPlayers(); cprint('ok', `Gave admin to ${p.name}.`); addChat('🔔 SERVER', `${p.name} was given admin.`, 'admin'); }
  else if (b.dataset.mp === 'steal') { cmdSteal(p.name); cprint('rot', `Stole from ${p.name}.`); }
});

/* ─────────────── admin: brainrot grid ─────────────── */
const ROT_BUTTONS = [
  ['🚽 skibidi', 'Toilet invasion — production x3', () => cmdSkibidi()],
  ['🗿 sigma', 'Sigma grindset — production x10', () => cmdSigma()],
  ['😏 rizz', 'Rizz a player into giving cookies', () => cmdRizz()],
  ['🌽 gyatt', 'Summon the giant gyatt cookie', () => cmdGyatt()],
  ['🧾 fanum tax', 'Tax 13% cookies — gain x5 production', () => cmdFanumTax()],
  ['😤 mewing', 'Grandmas mew — click power x5', () => cmdMewing()],
  ['🦈 tralala', 'Release the tralalero shark', () => cmdTralala()],
  ['🌪️ ohio', 'Teleport everyone to Ohio', () => cmdOhio()],
  ['🦹 steal', 'Steal cookies from a random player', () => cmdSteal()],
  ['🧠 BRAINROT MAX', 'ALL brainrot events at once', () => cmdBrainrotMax()],
];
$('#brainrotGrid').innerHTML = ROT_BUTTONS.map(([t, d, f], i) =>
  `<button class="adm-btn rot" data-rot="${i}">${t}<small>${d}</small></button>`).join('');
$('#brainrotGrid').addEventListener('click', e => {
  const b = e.target.closest('[data-rot]');
  if (b) { ROT_BUTTONS[+b.dataset.rot][2](); cprint('rot', `Brainrot command: ${ROT_BUTTONS[+b.dataset.rot][0]}`); }
});

/* ═══════════ 10,000,000,000 OPTIONS ═══════════ */
const TOTAL_OPTIONS = 10_000_000_000;
const ROW_H = 46;
const SCROLL_SPACE = 1_200_000;
let optSeed = 0, optQuery = '', optPinned = null;

const OPT_TEMPLATES = [
  { kw:['cookies','give','add','money'], build(r, name) {
      const n = (Math.floor(r() * 9e9) + 100) * 100 + Math.floor(curCps() * 60);
      return { label: `Give ${fmt(n)} cookies to You`, run: () => addCookies(n) };
  }},
  { kw:['golden','cookie','spawn','luck'], build(r) {
      const n = Math.floor(r() * 5) + 1;
      return { label: `Spawn ${n} golden cookie${n > 1 ? 's' : ''} immediately`, run: () => { for (let i = 0; i < n; i++) setTimeout(spawnGolden, i * 400); } };
  }},
  { kw:['luck','lucky','percent'], build(r) {
      const n = Math.floor(r() * 101);
      return { label: `Set golden-cookie luck to ${n}%`, run: () => { S.luck = n; $('#luckSlider').value = n; $('#luckVal').textContent = n + '%'; } };
  }},
  { kw:['ban','moderation','hammer','kick out'], build(r, name) {
      return { label: `Ban player "${name}" from the server`, run: () => {
        let p = findPlayer(name);
        if (!p) { addPlayers(1); p = S.players[S.players.length - 1]; }
        banPlayer(p);
      } };
  }},
  { kw:['kick','moderation','remove'], build(r, name) {
      return { label: `Kick player "${name}" (they will cry)`, run: () => { const p = findPlayer(name); if (p) kickPlayer(p); } };
  }},
  { kw:['admin','mod','rank','star','promote'], build(r, name) {
      return { label: `Give ⭐ ADMIN rank to "${name}"`, run: () => { const p = findPlayer(name); if (p) { p.admin = true; renderPlayers(); } } };
  }},
  { kw:['frenzy','event','fire','production'], build(r) {
      const n = Math.floor(r() * 60) + 10;
      return { label: `Trigger Cookie Frenzy x7 for ${n} seconds`, run: () => cmdFrenzy(n) };
  }},
  { kw:['rain','weather','fall','sky'], build(r) {
      const n = Math.floor(r() * 20) + 5;
      return { label: `Start a cookie rainstorm for ${n} seconds`, run: () => cmdRain(n) };
  }},
  { kw:['announce','broadcast','message','say'], build(r) {
      const phrases = ['skibidi toilet spotted near spawn','the cookie is watching','double cookies all weekend (trust)','everyone walk backwards now','admin is watching. always.','mewing competition starts in 5 minutes','free bobux at the back of the baseplate'];
      const t = phrases[Math.floor(r() * phrases.length)];
      return { label: `Announce: "${t}"`, run: () => { banner('📢', 'SERVER ANNOUNCEMENT', t, 'gold', 7000); addChat('📢 ADMIN', t, 'admin'); } };
  }},
  { kw:['cps','boost','production','multiplier','factory'], build(r) {
      const x = Math.floor(r() * 50) + 2;
      return { label: `Boost cookie production x${x} permanently`, run: () => { S.cpsMult = Math.min(100, S.cpsMult * 1 + x - 1); $('#cpsMultSlider').value = Math.min(100, S.cpsMult); $('#cpsMultVal').textContent = 'x' + S.cpsMult; } };
  }},
  { kw:['click','boost','finger','mouse'], build(r) {
      const x = Math.floor(r() * 50) + 2;
      return { label: `Boost click power x${x} permanently`, run: () => { S.clickMult = Math.min(100, S.clickMult + x - 1); $('#clickMultSlider').value = S.clickMult; $('#clickMultVal').textContent = 'x' + S.clickMult; } };
  }},
  { kw:['multiplayer','players','server','add','join'], build(r) {
      const n = Math.floor(r() * 30) + 1;
      return { label: `Add ${n} multiplayer players to the server`, run: () => addPlayers(n) };
  }},
  { kw:['steal','brainrot','robbery','thief'], build(r, name) {
      const pct = Math.floor(r() * 90) + 10;
      return { label: `🦹 Steal ${pct}% of "${name}"'s cookies`, run: () => {
          const p = findPlayer(name);
          if (!p) return;
          const amt = Math.max(69, Math.floor(p.cookies * pct / 100));
          addCookies(amt); p.cookies = Math.max(0, p.cookies - amt); renderPlayers();
      } };
  }},
  { kw:['skibidi','toilet','brainrot','dop'], build(r) {
      const n = Math.floor(r() * 20) + 1;
      return { label: `Spawn ${n} skibidi toilets in the server`, run: () => { for (let i = 0; i < Math.min(n, 8); i++) setTimeout(cmdSkibidi, i * 1500); } };
  }},
  { kw:['sigma','grind','brainrot','chad'], build(r) {
      const n = Math.floor(r() * 60) + 15;
      return { label: `Activate Sigma Grindset x10 for ${n} seconds`, run: () => { addEffect('sigma', n, { cps: 10, label: '🗿 SIGMA x10' }); } };
  }},
  { kw:['rizz','brainrot','charm','flirt'], build(r, name) {
      return { label: `Use unspoken rizz on "${name}"`, run: () => { const p = findPlayer(name); if (p) cmdRizz(p); } };
  }},
  { kw:['bobux','robux','premium','currency','coin'], build(r) {
      const n = Math.floor(r() * 500) + 5;
      return { label: `Give ${n} Bobux (premium currency)`, run: () => { S.bobux += n; } };
  }},
  { kw:['ohio','chaos','brainrot','tornado'], build(r) {
      const n = Math.floor(r() * 10) + 1;
      return { label: `Ship ${n} random players to Ohio`, run: () => { for (let i = 0; i < n; i++) setTimeout(cmdOhio, i * 4000); } };
  }},
  { kw:['speed','fast','game','time'], build(r) {
      const x = Math.floor(r() * 9) + 2;
      return { label: `Set game speed to x${x}`, run: () => { S.speed = x; $('#speedSlider').value = x; $('#speedVal').textContent = 'x' + x; } };
  }},
  { kw:['gyatt','corn','big','brainrot'], build(r) {
      const n = Math.floor(r() * 10) + 2;
      return { label: `Summon Gyatt Cookie with ${n}x reward`, run: () => cmdGyatt() };
  }},
  { kw:['mewing','grandma','brainrot','jaw'], build(r) {
      const n = Math.floor(r() * 50) + 5;
      return { label: `Force ${n} grandmas to start mewing`, run: () => cmdMewing() };
  }},
  { kw:['tralala','shark','fish','brainrot'], build(r) {
      const n = Math.floor(r() * 5) + 1;
      return { label: `Release ${n} tralalero shark(s) into the server`, run: () => { for (let i = 0; i < n; i++) setTimeout(cmdTralala, i * 2000); } };
  }},
  { kw:['nuke','explosion','bomb','destroy'], build(r) {
      const n = Math.floor(r() * 9999) + 1;
      return { label: `Detonate tactical nuke #${n}`, run: () => cmdNuke() };
  }},
  { kw:['fanum','tax','brainrot','percent'], build(r) {
      const n = Math.floor(r() * 50) + 5;
      return { label: `Fanum-tax ${n}% of your own cookies (grants x5 cps)`, run: () => cmdFanumTax() };
  }},
  { kw:['grandma','apocalypse','angry'], build(r) {
      return { label: 'Trigger the Grandmapocalypse', run: () => cmdGrandma() };
  }},
  { kw:['party','celebrate','fun'], build(r) {
      return { label: 'Start a full server party', run: () => cmdParty() };
  }},
  { kw:['heal','repair','fix'], build(r) {
      return { label: 'Patch every exploit (they will be back)', run: () => banner('🔧', 'PATCH NOTES', 'All exploits patched. New exploits added.', 'purple', 4000) };
  }},
];

function makeOption(idx) {
  const r = mulberry32((idx + optSeed * 7919 + 13) >>> 0);
  let pool = OPT_TEMPLATES;
  if (optQuery) {
    const tokens = optQuery.split(/\s+/).filter(Boolean);
    const filtered = OPT_TEMPLATES.filter(t => tokens.some(tk => t.kw.some(k => k.includes(tk))));
    if (filtered.length) pool = filtered;
  }
  const t = pool[Math.floor(r() * pool.length)];
  const name = (S.players.length && r() < .7) ? pick(S.players).name : makeName();
  return t.build(r, name);
}

const optList = $('#optionsList');
function renderOptions() {
  const ch = optList.clientHeight || 340;
  const vis = Math.ceil(ch / ROW_H) + 2;
  const maxScroll = Math.max(1, SCROLL_SPACE - ch);
  const frac = Math.min(1, Math.max(0, optList.scrollTop / maxScroll));
  const start = Math.floor(frac * (TOTAL_OPTIONS - vis));

  // tall spacer gives the scrollbar; rows are absolutely positioned over the viewport
  const frag = document.createElement('div');
  const spacer = document.createElement('div');
  spacer.style.cssText = `position:absolute;top:0;left:0;right:0;height:${SCROLL_SPACE}px;pointer-events:none`;
  frag.appendChild(spacer);

  const makeRow = (idxText, label, run, pinned) => {
    const row = document.createElement('div');
    row.className = 'opt-row' + (pinned ? ' opt-pinned' : '');
    row.style.top = (optList.scrollTop) + 'px'; // set per row below via index
    const idSpan = document.createElement('span');
    idSpan.className = 'opt-idx';
    idSpan.textContent = idxText;
    const labSpan = document.createElement('span');
    labSpan.className = 'opt-label';
    labSpan.textContent = label;
    const btn = document.createElement('button');
    btn.className = 'opt-go';
    btn.textContent = 'ACTIVATE';
    btn.onclick = () => {
      run();
      bumpOptions();
      row.style.background = '#14331f';
      setTimeout(() => row.style.background = '', 300);
    };
    row.append(idSpan, labSpan, btn);
    return row;
  };

  let y = optList.scrollTop;
  if (optPinned) {
    const row = makeRow('CMD', '▶ ' + optPinned.label, optPinned.run, true);
    row.style.top = y + 'px';
    row.style.background = '#241f3a';
    frag.appendChild(row);
    y += ROW_H;
  }
  for (let i = 0; i < vis; i++) {
    const idx = start + i;
    if (idx < 0 || idx >= TOTAL_OPTIONS) continue;
    const opt = makeOption(idx);
    const row = makeRow('#' + fmt(idx), opt.label, opt.run);
    row.style.top = (y + i * ROW_H) + 'px';
    frag.appendChild(row);
  }
  optList.innerHTML = '';
  optList.appendChild(frag);
}
function bumpOptions() {
  S.optActivated++;
  $('#optionsActivated').textContent = fmt(S.optActivated);
  $('#optionsPct').textContent = '(' + (S.optActivated / TOTAL_OPTIONS * 100).toFixed(8) + '%)';
  toast('Option activated. ' + fmt(TOTAL_OPTIONS - S.optActivated) + ' to go.');
  sCoin();
  save();
}
$('#optionSearch').addEventListener('input', e => {
  optQuery = e.target.value.toLowerCase().trim();
  optSeed = hashStr(optQuery);
  optPinned = null;
  const known = ['give','addmultiplayer','steal','skibidi','sigma','rizz','gyatt','fanumtax','mewing','tralala','ohio','brainrot','frenzy','rain','golden','grandma','nuke','freebobux','announce','luck','boost','speed','ban','kick','admin','party','help'];
  if (optQuery && known.some(k => k.startsWith(optQuery) || optQuery === k)) {
    optPinned = { label: `Run console command: ${e.target.value.trim()}`, run: () => runCmd(e.target.value.trim()) };
  }
  optList.scrollTop = 0;
  renderOptions();
});
optList.addEventListener('scroll', renderOptions);

/* ─────────────── main loop ─────────────── */
let lastTick = Date.now();
let nextChat = Date.now() + 4000;
let nextJoinLeave = Date.now() + 8000;

function tick() {
  const now = Date.now();
  const dt = Math.min(1, (now - lastTick) / 1000);
  lastTick = now;

  // production
  const gain = curCps() * dt * S.speed;
  if (gain > 0) addCookies(gain);

  // players earn & chat
  for (const p of S.players) p.cookies += rand(0, 40) * dt * S.speed;
  if (S.chatSpam && now > nextChat && S.players.length) {
    addChat(pick(S.players).name, pick(CHAT_LINES));
    nextChat = now + rand(4000, 9000);
  }
  if (now > nextJoinLeave) {
    if (S.players.length < 4 || (S.players.length < 9 && Math.random() < .6)) addPlayers(1);
    else if (S.players.length > 3 && Math.random() < .4) kickPlayer(pick(S.players), false);
    nextJoinLeave = now + rand(12000, 28000);
  }

  // golden cookies
  if (now > S.nextGolden) {
    spawnGolden();
    const interval = (95 - luckNow() * 0.82 + rand(-8, 15)) * 1000;
    S.nextGolden = now + Math.max(8000, interval);
  }

  // UI
  $('#cookieCount').textContent = fmt(S.cookies);
  $('#cpsLine').innerHTML = `per second: <b>${fmt(curCps())}</b>`;
  $('#bobuxCount').textContent = fmt(S.bobux);
  $('#statClicks').textContent = fmt(S.clicks);
  $('#statTotal').textContent = fmt(S.totalEarned);
  $('#statClick').textContent = fmt(curClick());
  const labels = activeEffectLabels(now);
  const bl = $('#boostLine');
  bl.textContent = labels.join('   ');
  if (labels.some(l => l.includes('FRENZY'))) $('#bigCookie').classList.add('golden-glow');
  else $('#bigCookie').classList.remove('golden-glow');

  // refresh affordability + players every ~1s
  if (now - (tick._lastStore || 0) > 1000) { tick._lastStore = now; renderStore(); renderPlayers(); }
}

/* ─────────────── boot ─────────────── */
load();
$('#luckSlider').value = S.luck; $('#luckVal').textContent = S.luck + '%';
$('#clickMultSlider').value = S.clickMult; $('#clickMultVal').textContent = 'x' + S.clickMult;
$('#cpsMultSlider').value = S.cpsMult; $('#cpsMultVal').textContent = 'x' + S.cpsMult;
$('#speedSlider').value = S.speed; $('#speedVal').textContent = 'x' + S.speed;
$('#optionsActivated').textContent = fmt(S.optActivated);
$('#optionsPct').textContent = '(' + (S.optActivated / TOTAL_OPTIONS * 100).toFixed(8) + '%)';

addChat('🔔 SERVER', 'Welcome to 🍪 Cookie Clicker Tycoon! Click the big cookie.', 'sys');
addChat('🔔 SERVER', 'Tip: press the ⚙️ gear if you are an admin. The password is definitely not 11111.', 'sys');
addPlayers(4, true);
setTimeout(() => addChat(pick(S.players).name, pick(CHAT_LINES)), 2500);

renderStore();
renderPlayers();
setInterval(tick, 100);
setInterval(save, 5000);
window.addEventListener('beforeunload', save);

$('#bigCookie').addEventListener('click', doClick);
document.addEventListener('keydown', e => {
  if (e.key === 'Escape') modal.classList.add('hidden');
  if (e.code === 'Space' && !['INPUT', 'TEXTAREA'].includes(document.activeElement.tagName)) {
    e.preventDefault();
    doClick();
  }
});
document.addEventListener('pointerdown', () => { try { AC = AC || new (window.AudioContext || window.webkitAudioContext)(); } catch (e) {} }, { once: true });

cprint('gold', 'Cookie Clicker Tycoon — admin console. Log in to begin.');
