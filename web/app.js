'use strict';
/* Phoniebox web app. Plain JS, no libraries. */

const ICONS = {
  play: 'M8 5v14l11-7z',
  pause: 'M6 19h4V5H6v14zm8-14v14h4V5h-4z',
  prev: 'M6 6h2v12H6zm3.5 6l8.5 6V6z',
  next: 'M6 18l8.5-6L6 6v12zM16 6v12h2V6h-2z',
  back: 'M11 18V6l-8.5 6 8.5 6zm.5-6l8.5 6V6l-8.5 6z',
  fwd: 'M4 18l8.5-6L4 6v12zm9-12v12l8.5-6L13 6z',
  repeat: 'M7 7h10v3l4-4-4-4v3H5v6h2V7zm10 10H7v-3l-4 4 4 4v-3h12v-6h-2v4z',
  repeat1: 'M7 7h10v3l4-4-4-4v3H5v6h2V7zm10 10H7v-3l-4 4 4 4v-3h12v-6h-2v4zm-4-2V9h-1l-2 1v1h1.5v4H13z',
  vol: 'M3 9v6h4l5 5V4L7 9H3zm13.5 3A4.5 4.5 0 0 0 14 8v8a4.5 4.5 0 0 0 2.5-4zM14 3.23v2.06c2.89.86 5 3.54 5 6.71s-2.11 5.85-5 6.71v2.06c4.01-.91 7-4.49 7-8.77s-2.99-7.86-7-8.77z',
  mute: 'M16.5 12A4.5 4.5 0 0 0 14 8v2.18l2.45 2.45c.03-.2.05-.41.05-.63zm2.5 0c0 .94-.2 1.82-.54 2.64l1.51 1.51A8.8 8.8 0 0 0 21 12c0-4.28-2.99-7.86-7-8.77v2.06c2.89.86 5 3.54 5 6.71zM4.27 3L3 4.27 7.73 9H3v6h4l5 5v-6.73l4.25 4.25c-.67.52-1.42.93-2.25 1.18v2.06a8.99 8.99 0 0 0 3.69-1.81L19.73 21 21 19.73l-9-9L4.27 3zM12 4L9.91 6.09 12 8.18V4z',
  queue: 'M15 6H3v2h12V6zm0 4H3v2h12v-2zM3 16h8v-2H3v2zM17 6v8.18a3 3 0 1 0 2 2.82V8h3V6h-5z',
  folder: 'M10 4H4c-1.1 0-2 .9-2 2v12c0 1.1.9 2 2 2h16c1.1 0 2-.9 2-2V8c0-1.1-.9-2-2-2h-8l-2-2z',
  card: 'M20 4H4c-1.11 0-1.99.89-1.99 2L2 18c0 1.11.89 2 2 2h16c1.11 0 2-.89 2-2V6c0-1.11-.89-2-2-2zm0 14H4v-6h16v6zm0-10H4V6h16v2z',
  gear: 'M19.14 12.94c.04-.3.06-.61.06-.94 0-.32-.02-.64-.07-.94l2.03-1.58a.49.49 0 0 0 .12-.61l-1.92-3.32a.49.49 0 0 0-.59-.22l-2.39.96c-.5-.38-1.03-.7-1.62-.94l-.36-2.54a.484.484 0 0 0-.48-.41h-3.84c-.24 0-.43.17-.47.41l-.36 2.54c-.59.24-1.13.57-1.62.94l-2.39-.96c-.22-.08-.47 0-.59.22L2.74 8.87c-.12.21-.08.47.12.61l2.03 1.58c-.05.3-.09.63-.09.94s.02.64.07.94l-2.03 1.58a.49.49 0 0 0-.12.61l1.92 3.32c.12.22.37.29.59.22l2.39-.96c.5.38 1.03.7 1.62.94l.36 2.54c.05.24.24.41.48.41h3.84c.24 0 .44-.17.47-.41l.36-2.54c.59-.24 1.13-.56 1.62-.94l2.39.96c.22.08.47 0 .59-.22l1.92-3.32c.12-.22.07-.47-.12-.61l-2.01-1.58zM12 15.6A3.6 3.6 0 1 1 12 8.4a3.6 3.6 0 0 1 0 7.2z',
  upload: 'M9 16h6v-6h4l-7-7-7 7h4v6zm-4 2h14v2H5v-2z',
  plus: 'M19 13h-6v6h-2v-6H5v-2h6V5h2v6h6v2z',
  note: 'M12 3v10.55A4 4 0 1 0 14 17V7h4V3h-6z',
  close: 'M19 6.41L17.59 5 12 10.59 6.41 5 5 6.41 10.59 12 5 17.59 6.41 19 12 13.41 17.59 19 19 17.59 13.41 12z',
  trash: 'M6 19c0 1.1.9 2 2 2h8c1.1 0 2-.9 2-2V7H6v12zM19 4h-3.5l-1-1h-5l-1 1H5v2h14V4z',
  refresh: 'M17.65 6.35A7.96 7.96 0 0 0 12 4a8 8 0 1 0 7.73 10h-2.08A6 6 0 1 1 12 6c1.66 0 3.14.69 4.22 1.78L13 11h7V4l-2.35 2.35z',
};
const icon = n => `<svg viewBox="0 0 24 24" aria-hidden="true"><path d="${ICONS[n]}"/></svg>`;

const $ = (s, el = document) => el.querySelector(s);
const esc = s => String(s == null ? '' : s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const fmt = s => {
  s = Math.max(0, Math.floor(s || 0));
  const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, x = s % 60;
  return (h ? h + ':' + String(m).padStart(2, '0') : m) + ':' + String(x).padStart(2, '0');
};
const ago = s => s < 5 ? 'just now' : s < 60 ? s + ' s ago' : s < 3600 ? Math.floor(s / 60) + ' min ago' : Math.floor(s / 3600) + ' h ago';

async function api(a, data) {
  const opt = data === undefined ? {} : {
    method: 'POST', headers: { 'Content-Type': 'application/json', 'X-Phoniebox': '1' }, body: JSON.stringify(data),
  };
  const r = await fetch('api.php?a=' + a, opt);
  const j = await r.json().catch(() => ({ error: 'Bad answer from box' }));
  if (!r.ok || j.error) throw new Error(j.error || 'Error ' + r.status);
  return j;
}

let toastTimer;
function toast(msg, err) {
  const t = $('#toast');
  t.textContent = msg; t.className = err ? 'err' : '';
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => t.classList.add('hidden'), err ? 4500 : 2200);
}
const guard = fn => async (...a) => { try { await fn(...a); } catch (e) { toast(e.message, true); } };

function openSheet(html) { const s = $('#sheet'); s.innerHTML = `<div class="panel">${html}</div>`; s.classList.remove('hidden'); }
function closeSheet() { $('#sheet').classList.add('hidden'); $('#sheet').innerHTML = ''; }
const sheetOpen = () => !$('#sheet').classList.contains('hidden');

/* ---------- state ---------- */

let S = null;            // player state from the box
let tab = 'player';
let lib = null;          // library cache
let dragging = false, queueOpen = false, coverDir = null;
let pollTimer, tabTimer, btUntil = 0;
const view = $('#view');
const TABS = [['player', 'Player', 'play'], ['library', 'Library', 'folder'], ['cards', 'Cards', 'card'], ['settings', 'Settings', 'gear']];

function renderTabs() {
  $('#tabs').innerHTML = TABS.map(t =>
    `<button data-act="tab" data-tab="${t[0]}" class="${tab === t[0] ? 'on' : ''}">${icon(t[2])}<span>${t[1]}</span></button>`).join('');
}

/* ---------- polling ---------- */

async function poll() {
  clearTimeout(pollTimer);
  try { S = await api('state'); S.t = Date.now(); } catch (e) { S = { online: false }; }
  updateUI();
  if (!document.hidden) pollTimer = setTimeout(poll, S.state === 'play' ? 2000 : 4000);
}
document.addEventListener('visibilitychange', () => { if (!document.hidden) poll(); });
setInterval(() => {                       // move the progress bar between polls
  if (!S || S.state !== 'play' || dragging || !S.duration || tab !== 'player') return;
  const el = Math.min(S.duration, S.elapsed + (Date.now() - S.t) / 1000);
  const seek = $('#seek'); if (!seek) return;
  seek.value = el; $('#el').textContent = fmt(el);
}, 500);

function updateUI() { updatePlayer(); updateMini(); }

function updateMini() {
  const m = $('#mini');
  const show = tab !== 'player' && S && S.online && S.length > 0;
  document.body.classList.toggle('has-mini', !!show);
  m.classList.toggle('hidden', !show);
  if (!show) return;
  m.innerHTML = `<button class="t" data-act="tab" data-tab="player"><b>${esc(S.title || '-')}</b><small>${esc(S.artist || S.album || '')}</small></button>
    <button class="pp" data-act="toggle">${icon(S.state === 'play' ? 'pause' : 'play')}</button>`;
}

/* ---------- player ---------- */

function viewPlayer() {
  coverDir = null;
  view.innerHTML = `
  <div class="cover"><span>${icon('note')}</span><img id="coverimg" alt="" style="display:none"></div>
  <div class="meta"><h2 id="title">&nbsp;</h2><p id="artist">&nbsp;</p><p id="album" class="dim"></p></div>
  <div class="prog"><span id="el">0:00</span><input type="range" id="seek" min="0" max="100" step="1" value="0"><span id="du">0:00</span></div>
  <div class="ctl">
    <button data-act="prev" aria-label="Previous">${icon('prev')}</button>
    <button data-act="back" aria-label="Back 15 seconds">${icon('back')}</button>
    <button class="big" data-act="toggle" id="pp" aria-label="Play or pause">${icon('play')}</button>
    <button data-act="fwd" aria-label="Forward 15 seconds">${icon('fwd')}</button>
    <button data-act="next" aria-label="Next">${icon('next')}</button>
  </div>
  <div class="ctl2">
    <button data-act="repeat" id="rep" aria-label="Repeat">${icon('repeat')}</button>
    <button data-act="mute" id="mut" aria-label="Mute">${icon('vol')}</button>
    <button data-act="queue" id="qbtn" aria-label="Playlist">${icon('queue')}</button>
  </div>
  <div class="vol">${icon('vol')}<input type="range" id="vol" min="0" max="100" step="1" value="0"><span id="volv">0</span></div>
  <div id="queue" class="card queue hidden" style="margin-top:16px"></div>`;
  updatePlayer();
  if (queueOpen) loadQueue();
}

function updatePlayer() {
  if (tab !== 'player' || !$('#title')) return;
  if (!S || !S.online) { $('#title').textContent = S ? 'Box not reachable' : 'Loading...'; return; }
  const empty = S.length === 0;
  $('#title').textContent = empty ? 'Nothing playing' : (S.title || '-');
  $('#artist').textContent = empty ? 'Press play for the last folder, or pick one in Library' : (S.artist || '\u00a0');
  $('#album').textContent = empty ? '' : S.album;
  $('#pp').innerHTML = icon(S.state === 'play' ? 'pause' : 'play');
  if (!dragging) {
    const seek = $('#seek');
    seek.max = S.duration || 1; seek.disabled = !S.duration;
    seek.value = S.elapsed; $('#el').textContent = fmt(S.elapsed);
  }
  $('#du').textContent = S.duration ? fmt(S.duration) : '';
  $('#rep').innerHTML = icon(S.repeat === 'single' ? 'repeat1' : 'repeat');
  $('#rep').classList.toggle('on', S.repeat !== 'off');
  $('#mut').innerHTML = icon(S.muted ? 'mute' : 'vol');
  $('#mut').classList.toggle('on', S.muted);
  const vol = $('#vol');
  if (document.activeElement !== vol) { vol.value = S.muted ? 0 : S.volume; $('#volv').textContent = S.muted ? 0 : S.volume; }
  // cover: reload only when the folder changes
  const dir = S.file ? S.file.replace(/[^/]*$/, '') : '';
  if (dir !== coverDir) {
    coverDir = dir;
    const img = $('#coverimg');
    img.style.display = 'none';
    if (dir && !/^[a-z]+:\/\//i.test(S.file)) {
      img.onload = () => { img.style.display = ''; };
      img.onerror = () => { img.style.display = 'none'; };
      img.src = 'api.php?a=cover&f=' + encodeURIComponent(S.file);
    }
  }
  if (queueOpen) markQueue();
}

async function loadQueue() {
  const q = $('#queue'); q.classList.remove('hidden');
  $('#qbtn').classList.add('on');
  const r = await api('queue');
  q.innerHTML = r.queue.length ? r.queue.map((t, i) =>
    `<button class="row tap" data-act="track" data-pos="${i}"><span class="num">${i + 1}</span>
      <span class="txt"><b>${esc(t.title)}</b><small>${esc(t.artist)}</small></span><span class="dim">${t.time ? fmt(t.time) : ''}</span></button>`).join('')
    : '<div class="empty">Playlist is empty</div>';
  markQueue();
}
function markQueue() {
  document.querySelectorAll('#queue .row').forEach(r => r.classList.toggle('now', S && +r.dataset.pos === S.pos));
}

async function player(cmd, value) {
  try { await api('player', { cmd, value }); } catch (e) { toast(e.message, true); }
  setTimeout(poll, 350);
}

/* ---------- library ---------- */

async function ensureLib(force) {
  if (!lib || force) lib = (await api('library')).folders;
  return lib;
}

function libRow(f) {
  const parent = f.path.includes('/') ? f.path.replace(/\/[^/]*$/, '') : '';
  const bits = [];
  if (parent) bits.push(esc(parent));
  bits.push(f.live ? 'live stream' : f.files + (f.files === 1 ? ' track' : ' tracks'));
  if (f.cards.length) bits.push('card ' + esc(f.cards.join(', ')));
  return `<div class="row">
    <div class="ico">${icon('folder')}</div>
    <button class="txt" data-act="more" data-path="${esc(f.path)}"><b>${esc(f.name)}</b><small>${bits.join(' · ')}</small></button>
    ${f.subs ? `<button class="ibtn" data-act="playr" data-path="${esc(f.path)}" aria-label="Play with subfolders">${icon('queue')}</button>` : ''}
    ${f.files ? `<button class="ibtn" data-act="playf" data-path="${esc(f.path)}" aria-label="Play">${icon('play')}</button>` : ''}
  </div>`;
}

async function viewLibrary() {
  view.innerHTML = `<h1>Library</h1>
    <div style="display:flex;gap:8px;margin-bottom:12px">
      <button class="btn alt" data-act="upload" style="flex:1">Upload</button>
      <button class="btn alt" data-act="newfolder" style="flex:1">New folder</button>
      <button class="ibtn btn alt" data-act="scan" aria-label="Update library" style="width:44px">${icon('refresh')}</button>
    </div>
    <input class="search" id="search" type="text" placeholder="Search folders" autocomplete="off">
    <div id="liblist" class="card"><div class="empty">Loading...</div></div>`;
  await ensureLib(true);
  renderLib();
}
function renderLib() {
  const box = $('#liblist'); if (!box) return;
  const q = ($('#search').value || '').toLowerCase();
  const list = lib.filter(f => f.path.toLowerCase().includes(q));
  box.innerHTML = list.length ? list.map(libRow).join('')
    : `<div class="empty">${lib.length ? 'No match' : 'No audio yet. Use Upload to add some.'}</div>`;
}

function folderByPath(p) { return lib && lib.find(f => f.path === p); }

async function playFolder(path, recursive) {
  await api('play_folder', { folder: path, recursive });
  toast('Playing ' + path.split('/').pop());
  go('player'); setTimeout(poll, 600);
}

async function showFolder(path) {
  await ensureLib();
  const f = folderByPath(path); if (!f) return;
  const last = (await api('cards')).last;
  const opt = (k, label) => `<div class="row"><span class="txt"><b>${label}</b></span>
    <input type="checkbox" class="switch" data-opt="${k}" data-path="${esc(path)}" ${f[k] ? 'checked' : ''}></div>`;
  openSheet(`<h2><span>${esc(f.name)}</span><button class="ibtn" data-act="close">${icon('close')}</button></h2>
    <p class="note" style="margin-top:0">${esc(f.path)}</p>
    <div style="display:flex;gap:8px;margin:12px 0">
      ${f.files ? `<button class="btn" style="flex:1" data-act="playf" data-path="${esc(path)}">Play</button>` : ''}
      ${f.subs ? `<button class="btn alt" style="flex:1" data-act="playr" data-path="${esc(path)}">Play with subfolders</button>` : ''}
    </div>
    <div class="card">${opt('resume', 'Resume where it stopped')}${opt('shuffle', 'Shuffle')}${opt('single', 'Single track mode')}</div>
    <h3>Cards</h3>
    <div class="card">
      ${f.cards.map(c => `<div class="row"><span class="txt"><b>${esc(c)}</b></span>
        <button class="ibtn dangerc" data-act="cardunlink" data-id="${esc(c)}" data-path="${esc(path)}">${icon('trash')}</button></div>`).join('')}
      ${last ? `<div class="row"><span class="txt"><b>Last scanned: ${esc(last)}</b></span>
        <button class="btn alt" data-act="cardlink" data-id="${esc(last)}" data-path="${esc(path)}">Link</button></div>`
        : '<div class="row"><span class="txt dim">Swipe a card to link it here</span></div>'}
    </div>`);
}

function uploadSheet() {
  openSheet(`<h2><span>Upload</span><button class="ibtn" data-act="close">${icon('close')}</button></h2>
    <div class="field"><label>Files (audio, or cover.jpg)</label><input type="file" id="upfiles" multiple accept="audio/*,image/jpeg,image/png"></div>
    <div class="field"><label>Folder</label><select id="upfolder"><option value="">New folder...</option>
      ${lib.map(f => `<option value="${esc(f.path)}">${esc(f.path)}</option>`).join('')}</select></div>
    <div class="field" id="upnewbox"><label>New folder name</label><input type="text" id="upnew" autocomplete="off"></div>
    <div class="progress hidden" id="upprog"><i></i></div>
    <button class="btn wide" style="margin-top:14px" data-act="doupload">Upload</button>`);
}
function doUpload() {
  const files = $('#upfiles').files;
  if (!files.length) return toast('Choose files first', true);
  const fd = new FormData();
  for (const f of files) fd.append('files[]', f);
  fd.append('folder', $('#upfolder').value);
  fd.append('newfolder', $('#upnew').value.trim());
  const x = new XMLHttpRequest();
  x.open('POST', 'api.php?a=upload');
  x.setRequestHeader('X-Phoniebox', '1');
  $('#upprog').classList.remove('hidden');
  x.upload.onprogress = e => { if (e.lengthComputable) $('#upprog i').style.width = (100 * e.loaded / e.total) + '%'; };
  x.onload = () => {
    let j = {}; try { j = JSON.parse(x.responseText); } catch (e) { /* ignore */ }
    if (x.status !== 200 || j.error) return toast(j.error || 'Upload failed', true);
    closeSheet();
    toast(j.uploaded + ' uploaded' + (j.skipped.length ? ', ' + j.skipped.length + ' skipped' : ''), j.uploaded === 0);
    lib = null; if (tab === 'library') viewLibrary();
  };
  x.onerror = () => toast('Upload failed', true);
  x.send(fd);
}

async function newFolderSheet() {
  await ensureLib();
  openSheet(`<h2><span>New folder</span><button class="ibtn" data-act="close">${icon('close')}</button></h2>
    <div class="field"><label>Inside</label><select id="nfparent"><option value="">Top level</option>
      ${lib.map(f => `<option value="${esc(f.path)}">${esc(f.path)}</option>`).join('')}</select></div>
    <div class="field"><label>Name</label><input type="text" id="nfname" autocomplete="off"></div>
    <button class="btn wide" style="margin-top:14px" data-act="donewfolder">Create</button>`);
}

/* ---------- cards ---------- */

let cardsJson = '';
async function viewCards(refresh) {
  const d = await api('cards');
  const j = JSON.stringify(d);
  if (refresh && (j === cardsJson || sheetOpen())) return;
  cardsJson = j; window.cardsData = d;
  const groups = {};
  d.commands.forEach(c => (groups[c.section] = groups[c.section] || []).push(c));
  view.innerHTML = `<h1>Cards</h1>
    <h3 style="margin-top:0">Last scanned</h3>
    <div class="card"><div class="row">
      ${d.last ? `<div class="txt"><b>${esc(d.last)}</b><small>${ago(d.lastAge)}</small></div>
        <button class="btn" data-act="linkpick" data-id="${esc(d.last)}">Link to folder</button>`
        : '<div class="txt dim">Swipe a card on the box to see its ID here.</div>'}
    </div></div>
    <h3>Cards linked to folders</h3>
    <div class="card">${d.cards.length ? d.cards.map(c => `<button class="row tap" data-act="cardedit" data-id="${esc(c.id)}" data-folder="${esc(c.folder)}">
        <div class="ico">${icon('card')}</div>
        <div class="txt"><b>${esc(c.id)}</b><small style="${c.ok ? '' : 'color:var(--danger)'}">${c.ok ? esc(c.folder) : 'no folder: ' + esc(c.folder)}</small></div></button>`).join('')
      : '<div class="empty">No cards yet</div>'}</div>
    <h3>Control cards</h3>` +
    Object.keys(groups).map(g => `<p class="note" style="margin-bottom:4px"><b>${esc(g)}</b></p><div class="card">` +
      groups[g].map(c => `<button class="row tap" data-act="cmdedit" data-key="${esc(c.key)}" data-label="${esc(c.label)}" data-id="${esc(c.id)}">
        <div class="txt"><b>${esc(c.label)}</b></div>${c.id ? `<span class="pill">${esc(c.id)}</span>` : '<span class="dim">not set</span>'}</button>`).join('') + '</div>').join('');
}

async function linkSheet(id, folder) {
  await ensureLib();
  openSheet(`<h2><span>Card ${esc(id)}</span><button class="ibtn" data-act="close">${icon('close')}</button></h2>
    <div class="field"><label>Folder</label><select id="cfolder">
      ${lib.map(f => `<option value="${esc(f.path)}" ${f.path === folder ? 'selected' : ''}>${esc(f.path)}</option>`).join('')}</select></div>
    <button class="btn wide" data-act="cardsave" data-id="${esc(id)}">Save</button>
    ${folder !== undefined ? `<button class="btn alt wide" style="margin-top:8px;color:var(--danger)" data-act="carddel" data-id="${esc(id)}">Remove card</button>` : ''}`);
}

function cmdSheet(key, label, id) {
  const last = (window.cardsData || {}).last || '';
  openSheet(`<h2><span>${esc(label)}</span><button class="ibtn" data-act="close">${icon('close')}</button></h2>
    <div class="field"><label>Card ID</label><input type="text" id="cmdid" value="${esc(id)}" autocomplete="off"></div>
    ${last ? `<button class="btn alt wide" data-act="cmduse" data-id="${esc(last)}">Use last scanned (${esc(last)})</button>` : ''}
    <button class="btn wide" style="margin-top:8px" data-act="cmdsave" data-key="${esc(key)}">Save</button>
    ${id ? `<button class="btn alt wide" style="margin-top:8px;color:var(--danger)" data-act="cmdclear" data-key="${esc(key)}">Clear</button>` : ''}`);
}

/* ---------- settings ---------- */

const VOLS = n => Array.from({ length: n }, (_, i) => (i + 1) * 5);
const TIMES = [0, 2, 5, 10, 15, 20, 30, 45, 60, 120, 180, 240];
const timeLabel = m => m === 0 ? 'Off' : m >= 60 ? m / 60 + ' h' : m + ' min';

function selRow(key, label, opts, value, sub) {
  return `<label class="row"><span class="txt"><b>${label}</b>${sub ? `<small>${sub}</small>` : ''}</span>
    <select class="sel" data-set="${key}">${opts.map(o => `<option value="${o[0]}" ${String(o[0]) === String(value) ? 'selected' : ''}>${o[1]}</option>`).join('')}</select></label>`;
}
function swRow(key, label, on, sub) {
  return `<label class="row"><span class="txt"><b>${label}</b>${sub ? `<small>${sub}</small>` : ''}</span>
    <input type="checkbox" class="switch" data-set="${key}" ${on ? 'checked' : ''}></label>`;
}

function btHtml(b) {
  if (!b) return '<div class="row"><span class="txt dim">Bluetooth not available</span></div>';
  const left = Math.max(0, Math.round((btUntil - Date.now()) / 1000));
  return `<div class="row"><span class="txt"><b>${b.pairing ? 'Pairing on' : 'Pair a new phone'}</b>
      <small>${b.pairing ? 'On the phone, choose "Phoniebox"' + (left ? ' · ' + fmt(left) + ' left' : '') : 'Visible for 3 minutes'}</small></span>
      <button class="btn ${b.pairing ? 'alt' : ''}" data-act="${b.pairing ? 'btstop' : 'btstart'}">${b.pairing ? 'Stop' : 'Start'}</button></div>` +
    b.devices.map(d => `<div class="row"><span class="txt"><b>${esc(d.name)}</b><small>${d.connected ? 'Connected' : 'Not connected'}</small></span>
      <button class="ibtn dangerc" data-act="btforget" data-mac="${esc(d.mac)}" aria-label="Forget">${icon('trash')}</button></div>`).join('');
}

function wifiHtml(w) {
  if (!w) return '<div class="row"><span class="txt dim">WiFi info not available</span></div>';
  return w.networks.map(n => `<div class="row"><span class="txt"><b>${esc(n.ssid)}</b>
      <small>${n.active ? 'Connected · ' : ''}priority ${n.prio}</small></span>
      <button class="ibtn dangerc" data-act="wifirm" data-ssid="${esc(n.ssid)}" aria-label="Remove">${icon('trash')}</button></div>`).join('') +
    `<div class="row" style="display:block">
      <div class="field" style="margin-top:0"><label>Add a network</label><input type="text" id="wssid" placeholder="Name (SSID)" autocomplete="off"></div>
      <div class="field"><input type="password" id="wpass" placeholder="Password (8 to 63 characters)" autocomplete="new-password"></div>
      <div class="field"><label>Priority (0 to 100, higher connects first)</label><input type="number" id="wprio" value="0" min="0" max="100"></div>
      <button class="btn wide" data-act="wifiadd">Add network</button></div>`;
}

const gb = b => (b / 1073741824).toFixed(1) + ' GB';

async function viewSettings() {
  view.innerHTML = '<h1>Settings</h1><div class="empty">Loading...</div>';
  const [s, y, b, w] = (await Promise.allSettled([api('settings'), api('system'), api('bluetooth'), api('wifi')])).map(r => r.value);
  if (!s) throw new Error('Could not load settings');
  const volOpts = (min, max) => { const o = []; for (let v = min; v <= max; v += 5) o.push([v, v === 0 ? 'Off' : v + '%']); return o; };
  const tm = k => s.timers[k] ? `Active: ${s.timers[k]} min left` : '';
  const timerOpts = TIMES.map(m => [m, timeLabel(m)]);
  // a running timer shows its time left, so that "Off" can be picked to cancel it
  const timerRow = (k, label, opts) => s.timers[k]
    ? selRow(k, label, [['', s.timers[k] + ' min left'], ...opts], '', tm(k))
    : selRow(k, label, opts, 0);
  view.innerHTML = `<h1>Settings</h1>
  <h3 style="margin-top:0">Volume</h3><div class="card">
    ${selRow('maxvolume', 'Maximum volume', volOpts(5, 100), s.maxvolume)}
    ${selRow('startupvolume', 'Volume after a card starts', volOpts(0, s.maxvolume), s.startupvolume, 'Reset at every start')}
    ${selRow('bootvolume', 'Volume after boot', volOpts(0, s.maxvolume), s.bootvolume)}
    ${selRow('volstep', 'Step for volume buttons', Array.from({ length: 15 }, (_, i) => [i + 1, i + 1 + '%']), s.volstep)}
  </div>
  <h3>Timers</h3><div class="card">
    ${timerRow('stopafter', 'Stop playing after', timerOpts)}
    ${timerRow('shutdownafter', 'Shut down after', timerOpts)}
    ${timerRow('fadeshutdown', 'Fade and shut down', timerOpts.filter(o => o[0] !== 2 && o[0] !== 5))}
    ${selRow('idletime', 'Shut down when idle', [0, 10, 15, 20, 30, 45, 60].map(m => [m, timeLabel(m)]), s.idletime, s.timers.idle ? `Shutdown in ${s.timers.idle} min` : '')}
  </div>
  <h3>Cards</h3><div class="card">
    ${selRow('swipeplace', 'How cards work', [['SWIPENOTPLACE', 'Swipe'], ['PLACENOTSWIPE', 'Place']], s.swipeplace, 'Place: removing stops')}
    ${selRow('secondswipe', 'Same card again', [['RESTART', 'Restart playlist'], ['PAUSE', 'Pause or play'], ['PLAY', 'Resume playing'], ['SKIPNEXT', 'Next track'], ['NOAUDIOPLAY', 'Do nothing']], s.secondswipe)}
    ${selRow('secondswipepause', 'Ignore same card for', Array.from({ length: 11 }, (_, i) => [i, i ? i + ' s' : 'Off']), s.secondswipepause)}
    ${swRow('secondswipecontrols', 'Control cards work at once', s.secondswipecontrols === 'ON', 'Volume, next, ... ignore the delay')}
  </div>
  <h3>Bluetooth</h3><div class="card" id="bt">${btHtml(b)}</div>
  <p class="note">Pair a phone once. It then reconnects alone and plays through the box.</p>
  <h3>WiFi</h3><div class="card" id="wifi">${wifiHtml(w)}</div>
  <h3>Library</h3><div class="card"><div class="row"><span class="txt"><b>Update library</b><small>Look for new or changed files</small></span>
    <button class="btn alt" data-act="scan">Update</button></div></div>
  <h3>System</h3><div class="card">
    ${y ? `<div class="row"><span class="txt">Temperature</span><span class="dim">${esc(y.temp)}</span></div>
    <div class="row"><span class="txt">Power<br><span class="dim">${esc(y.throttle || '-')}</span></span></div>
    <div class="row"><span class="txt">Storage free</span><span class="dim">${gb(y.diskFree)} of ${gb(y.diskTotal)}</span></div>
    <div class="row"><span class="txt">Version</span><span class="dim">${esc(y.version)}</span></div>` : '<div class="row dim">Not available</div>'}
  </div>
  <h3>Power</h3><div style="display:flex;gap:8px">
    <button class="btn alt" style="flex:1" data-act="power" data-cmd="reboot">Restart</button>
    <button class="btn danger" style="flex:1" data-act="power" data-cmd="shutdown">Shut down</button></div>`;
}

async function refreshBt() {
  const box = $('#bt'); if (!box || tab !== 'settings') return;
  try { const b = await api('bluetooth'); if ($('#bt')) $('#bt').innerHTML = btHtml(b); } catch (e) { /* ignore */ }
}

/* ---------- navigation ---------- */

async function go(t) {
  tab = t;
  clearInterval(tabTimer);
  closeSheet();
  renderTabs();
  window.scrollTo(0, 0);
  try {
    if (t === 'player') viewPlayer();
    else if (t === 'library') await viewLibrary();
    else if (t === 'cards') { await viewCards(); tabTimer = setInterval(guard(() => viewCards(true)), 3000); }
    else { await viewSettings(); tabTimer = setInterval(refreshBt, 4000); }
  } catch (e) { toast(e.message, true); }
  updateMini();
}

/* ---------- events ---------- */

const actions = {
  tab: b => go(b.dataset.tab),
  close: () => closeSheet(),
  toggle: async () => {
    if (!S || !S.online) return;
    if (S.length === 0) await api('play_last', {});
    else {
      await api('player', { cmd: S.state === 'stop' ? 'play' : 'toggle' });
      S.state = S.state === 'play' ? 'pause' : 'play'; S.t = Date.now(); updateUI();
    }
    setTimeout(poll, 400);
  },
  next: () => player('next'),
  prev: () => player('prev'),
  back: () => player('seek', '-15'),
  fwd: () => player('seek', '+15'),
  repeat: () => {
    const next = { off: 'playlist', playlist: 'single', single: 'off' }[S.repeat];
    S.repeat = next; updatePlayer(); player('repeat_' + next);
  },
  mute: () => { S.muted = !S.muted; updatePlayer(); player('mute'); },
  queue: () => { queueOpen = !queueOpen; if (queueOpen) loadQueue(); else { $('#queue').classList.add('hidden'); $('#qbtn').classList.remove('on'); } },
  track: async b => { await api('play_track', { pos: +b.dataset.pos }); setTimeout(poll, 300); },
  playf: b => playFolder(b.dataset.path, false),
  playr: b => playFolder(b.dataset.path, true),
  more: b => showFolder(b.dataset.path),
  scan: async () => { await api('scan', {}); toast('Updating library...'); },
  upload: async () => { await ensureLib(); uploadSheet(); },
  doupload: () => doUpload(),
  newfolder: () => newFolderSheet(),
  donewfolder: async () => {
    const r = await api('folder_create', { parent: $('#nfparent').value, name: $('#nfname').value });
    closeSheet(); toast('Folder created'); lib = null; if (tab === 'library') viewLibrary();
  },
  cardlink: async b => { await api('card_set', { id: b.dataset.id, folder: b.dataset.path }); toast('Card linked'); lib = null; showFolder(b.dataset.path); },
  cardunlink: async b => { await api('card_delete', { id: b.dataset.id }); toast('Card removed'); lib = null; await ensureLib(true); showFolder(b.dataset.path); },
  linkpick: b => linkSheet(b.dataset.id),
  cardedit: b => linkSheet(b.dataset.id, b.dataset.folder),
  cardsave: async b => { await api('card_set', { id: b.dataset.id, folder: $('#cfolder').value }); closeSheet(); toast('Saved'); lib = null; cardsJson = ''; viewCards(); },
  carddel: async b => { await api('card_delete', { id: b.dataset.id }); closeSheet(); toast('Card removed'); lib = null; cardsJson = ''; viewCards(); },
  cmdedit: b => cmdSheet(b.dataset.key, b.dataset.label, b.dataset.id),
  cmduse: b => { $('#cmdid').value = b.dataset.id; },
  cmdsave: async b => { await api('card_cmd', { key: b.dataset.key, id: $('#cmdid').value.trim() }); closeSheet(); toast('Saved'); cardsJson = ''; viewCards(); },
  cmdclear: async b => { await api('card_cmd', { key: b.dataset.key, id: '' }); closeSheet(); toast('Cleared'); cardsJson = ''; viewCards(); },
  btstart: async () => { await api('bt_pair', { mode: 'start' }); btUntil = Date.now() + 180000; toast('Pairing on for 3 minutes'); refreshBt(); },
  btstop: async () => { await api('bt_pair', { mode: 'stop' }); btUntil = 0; refreshBt(); },
  btforget: async b => { await api('bt_forget', { mac: b.dataset.mac }); refreshBt(); },
  wifiadd: async () => {
    await api('wifi_add', { ssid: $('#wssid').value, pass: $('#wpass').value, prio: $('#wprio').value });
    toast('Network added'); $('#wifi').innerHTML = wifiHtml(await api('wifi'));
  },
  wifirm: async b => { await api('wifi_remove', { ssid: b.dataset.ssid }); toast('Removed'); $('#wifi').innerHTML = wifiHtml(await api('wifi')); },
  power: b => {
    const off = b.dataset.cmd === 'shutdown';
    openSheet(`<h2><span>${off ? 'Shut down?' : 'Restart?'}</span></h2>
      <p class="note">${off ? 'The box turns off. Use the power button to start it again.' : 'The box restarts. This takes about a minute.'}</p>
      <div style="display:flex;gap:8px;margin-top:14px"><button class="btn alt" style="flex:1" data-act="close">Cancel</button>
      <button class="btn danger" style="flex:1" data-act="dopower" data-cmd="${b.dataset.cmd}">${off ? 'Shut down' : 'Restart'}</button></div>`);
  },
  dopower: async b => { await api('power', { cmd: b.dataset.cmd }); closeSheet(); toast('Done. The box is going down.'); },
};

document.addEventListener('click', e => {
  if (e.target.id === 'sheet') return closeSheet();
  const b = e.target.closest('[data-act]');
  if (b && actions[b.dataset.act]) guard(actions[b.dataset.act])(b);
});

let volSent = 0;
document.addEventListener('input', e => {
  const t = e.target;
  if (t.id === 'vol') {
    $('#volv').textContent = t.value;
    if (Date.now() - volSent > 200) { volSent = Date.now(); guard(() => api('volume', { value: +t.value }))(); }
  } else if (t.id === 'seek') {
    dragging = true; $('#el').textContent = fmt(t.value);
  } else if (t.id === 'search') renderLib();
});
document.addEventListener('change', e => {
  const t = e.target;
  if (t.id === 'vol') {
    guard(async () => { await api('volume', { value: +t.value }); if (S) S.muted = false; })();
  } else if (t.id === 'seek') {
    guard(async () => { await api('player', { cmd: 'seek', value: String(Math.floor(t.value)) }); dragging = false; setTimeout(poll, 300); })();
    if (S) { S.elapsed = +t.value; S.t = Date.now(); }
  } else if (t.id === 'upfolder') {
    $('#upnewbox').classList.toggle('hidden', t.value !== '');
  } else if (t.dataset.set) {
    const key = t.dataset.set;
    const value = t.type === 'checkbox' ? (t.checked ? 'ON' : 'OFF') : t.value;
    guard(async () => {
      await api('set', { key, value });
      toast('Saved');
      if (['stopafter', 'shutdownafter', 'fadeshutdown', 'idletime', 'maxvolume'].includes(key)) setTimeout(() => { if (tab === 'settings') viewSettings(); }, 400);
    })();
  } else if (t.dataset.opt) {
    guard(async () => {
      await api('folder_opt', { folder: t.dataset.path, key: t.dataset.opt, on: t.checked });
      const f = folderByPath(t.dataset.path); if (f) f[t.dataset.opt] = t.checked;
    })();
  }
});

renderTabs();
go('player');
poll();
