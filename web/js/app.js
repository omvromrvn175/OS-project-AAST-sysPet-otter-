(function () {
  'use strict';

  const MOODS = [
    { id: 'happy', name: 'Happy', face: '~(^w^)~', sentence: 'All paws are dry and my little river is flowing smoothly!' },
    { id: 'tired', name: 'Tired', face: '~(-w-)~ z', sentence: 'Whew, that processor is paddling hard. I’m taking a tiny breather.' },
    { id: 'hungry', name: 'Hungry', face: '~(oWo)~', sentence: 'My snack shelf is getting small. Could we make a little room?' },
    { id: 'feverish', name: 'Feverish', face: '~(>w<)~', sentence: 'Oof, things feel warm or extra busy in my burrow!' },
    { id: 'scared', name: 'Scared', face: '~(OwO)~ !', sentence: 'I spotted a change I don’t recognize. Let’s have a closer look.' },
    { id: 'worried', name: 'Worried', face: '~(;w;)~', sentence: 'I see a little trouble building downstream. Let’s keep an eye on it.' },
    { id: 'sleeping', name: 'Sleeping', face: '~(u_u)~ zZ', sentence: 'The river is calm and my paws can have a tiny nap.' }
  ];
  const defaults = {
    sample_interval_seconds: 10, stale_after_seconds: 30, security_recent_seconds: 300,
    thresholds: { cpu_warning_percent: 60, memory_warning_percent: 80, disk_free_warning_percent: 10, temperature_warning_c: 85, fever_use_activity_proxy: true, fever_extra_metric_name: 'cpu_processor_queue_length', fever_extra_warning: 15, low_activity_cpu_percent: 20, sleep_after_minutes: 2 }
  };
  const el = (id) => document.getElementById(id);
  const demoCase = new URLSearchParams(window.location.search).get('case');
  function dataUrl(path) {
    if (!demoCase) return path;
    const separator = path.includes('?') ? '&' : '?';
    return `${path}${separator}case=${encodeURIComponent(demoCase)}`;
  }
  let settings = defaults;
  let latestRows = [];
  let lastLiveRows = [];
  let lastReportRows = [];
  let latestMood = 'happy';
  let previewMood = 'live';
  let soundPlayer = null;
  let soundValid = false;
  let refreshSequence = 0;
  function initializeSounds() {
    if (!window.NubiiSounds || !el('sound-toggle')) return;
    const Audio = window.AudioContext || window.webkitAudioContext;
    const toggle=el('sound-toggle'), replay=el('sound-replay'), status=el('sound-status'), volume=el('sound-volume');
    if (!Audio) { toggle.disabled=true; status.textContent='Audio is not supported in this browser.'; return; }
    soundPlayer=window.NubiiSounds.createSoundPlayer(()=>new Audio());
    volume.addEventListener('input',()=>soundPlayer.setVolume(Number(volume.value)/100));
    toggle.addEventListener('click',async()=>{
      toggle.disabled=true;
      if(soundPlayer.enabled) soundPlayer.disable(); else await soundPlayer.enable();
      const on=soundPlayer.enabled;toggle.setAttribute('aria-pressed',String(on));toggle.textContent=on?'Mute sounds':'Enable sounds';
      replay.disabled=!on||!soundValid;status.textContent=on?'Sound plays once when the mood changes.':'Sounds off. Click to enable.';toggle.disabled=false;
      if(on&&soundValid)soundPlayer.replay(latestMood);
    });
    replay.addEventListener('click',()=>{if(soundValid)soundPlayer.replay(latestMood);});
  }

  function parseCsvLine(line) {
    const fields = []; let field = ''; let quoted = false;
    for (let i = 0; i < line.length; i++) {
      const char = line[i];
      if (char === '"' && quoted && line[i + 1] === '"') { field += '"'; i++; }
      else if (char === '"') quoted = !quoted;
      else if (char === ',' && !quoted) { fields.push(field); field = ''; }
      else field += char;
    }
    fields.push(field);
    return fields;
  }
  function parseHistory(text) {
    const lines = text.trim().split(/\r?\n/);
    if (lines.length < 2) return [];
    const names = parseCsvLine(lines[0]);
    return lines.slice(1).filter(Boolean).map((line) => {
      const values = parseCsvLine(line); const row = {};
      names.forEach((name, index) => { row[name] = values[index] ?? ''; });
      return row;
    }).filter((row) => row.timestamp);
  }
  async function fetchData(path) {
    let response;
    for (let attempt = 0; attempt < 4; attempt++) {
      response = await fetch(dataUrl(path), { cache: 'no-store' });
      if (response.status !== 403 && response.status < 500) return response;
      await new Promise(resolve => window.setTimeout(resolve, 150 * (attempt + 1)));
    }
    return response;
  }
  async function getText(path) {
    try { const response = await fetchData(path); return response.ok ? await response.text() : ''; }
    catch (_) { return ''; }
  }
  async function getJson(path, fallback) {
    try { const response = await fetchData(path); return response.ok ? await response.json() : fallback; }
    catch (_) { return fallback; }
  }
  function parseJsonLines(text) {
    return text.split(/\r?\n/).filter(Boolean).flatMap((line) => {
      try { return [JSON.parse(line)]; } catch (_) { return []; }
    });
  }
  function numberOrNull(value) {
    if (value === undefined || value === null || value === '') return null;
    const number = Number(value); return Number.isFinite(number) ? number : null;
  }
  function percent(value) { const number = numberOrNull(value); return number === null ? 'N/A' : `${number.toFixed(1)}%`; }
  function latestFirst(items) { return items.slice().sort((a, b) => Date.parse(b.timestamp || b.generated_at) - Date.parse(a.timestamp || a.generated_at)); }
  function ageSeconds(timestamp) { const time = Date.parse(timestamp || ''); return Number.isFinite(time) ? Math.max(0, (Date.now() - time) / 1000) : Infinity; }

  function addOtter(parent, mood, main) {
    const template = el('otter-template');
    if (!template || !parent) return;
    if (main) {
      parent.dataset.mood = mood;
      parent.setAttribute('role', 'img');
      parent.setAttribute('aria-label', `${mood} 3D animated otter`);
      return;
    }
    const node = template.content.firstElementChild.cloneNode(true);
    node.dataset.mood = mood;
    node.setAttribute('aria-label', `${mood} otter expression`);
    if (!main) node.setAttribute('aria-hidden', 'true');
    parent.replaceChildren(node);
  }
  function buildGallery() {
    const gallery = el('mood-gallery');
    if (!gallery) return;
    MOODS.forEach((mood) => {
      const tile = document.createElement('div'); tile.className = 'mood-tile'; tile.dataset.moodTile = mood.id;
      const art = document.createElement('div'); addOtter(art, mood.id, false);
      const label = document.createElement('span'); label.textContent = `${mood.name}  ${mood.face}`;
      tile.append(art, label); gallery.append(tile);
    });
  }
  function faceFor(id) { return (MOODS.find((mood) => mood.id === id) || MOODS[0]).face; }
  function sentenceFor(id) { return (MOODS.find((mood) => mood.id === id) || MOODS[0]).sentence; }

  function initializeTheme() {
    const toggle = el('theme-toggle');
    if (!toggle) return;
    let theme = window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
    try { theme = localStorage.getItem('nubii-theme') || theme; } catch (_) { /* Storage can be unavailable in private contexts. */ }
    const apply = (nextTheme, persist) => {
      const dark = nextTheme === 'dark';
      document.documentElement.dataset.theme = dark ? 'dark' : 'light';
      toggle.setAttribute('aria-pressed', String(dark));
      toggle.setAttribute('aria-label', `Switch to ${dark ? 'light' : 'dark'} mode`);
      const icon = toggle.querySelector('.theme-toggle-icon');
      const label = toggle.querySelector('.theme-toggle-label');
      if (icon) icon.textContent = dark ? '☼' : '☾';
      if (label) label.textContent = dark ? 'Light mode' : 'Dark mode';
      if (persist) { try { localStorage.setItem('nubii-theme', dark ? 'dark' : 'light'); } catch (_) { /* Theme still works for this page. */ } }
    };
    apply(theme, false);
    toggle.addEventListener('click', () => apply(document.documentElement.dataset.theme === 'dark' ? 'light' : 'dark', true));
  }

  function chooseMood(row, alerts, events, prediction) {
    if (!row) return 'happy';
    const t = settings.thresholds || defaults.thresholds;
    const recentSecurity = events.some((event) => ageSeconds(event.timestamp) <= (settings.security_recent_seconds ?? 300));
    const temp = numberOrNull(row.temp_c);
    const extra = numberOrNull(row.extra_metric_value);
    const fever = (temp !== null && temp >= t.temperature_warning_c) ||
      (temp === null && t.fever_use_activity_proxy !== false && row.extra_metric_name === t.fever_extra_metric_name && extra !== null && extra >= t.fever_extra_warning);
    const disk = numberOrNull(row.disk_free_percent);
    const cpu = numberOrNull(row.cpu_percent);
    const memory = numberOrNull(row.mem_used_percent);
    const duration = t.sleep_after_minutes * 60 * 1000;
    const lastTime = Date.parse(row.timestamp);
    const maxGap = settings.sample_interval_seconds * 2000 + 2000;
    let sleeping = false, previousTime = lastTime;
    for (let i = latestRows.length - 1; i >= 0; i--) {
      const sample = latestRows[i], time = Date.parse(sample.timestamp), value = numberOrNull(sample.cpu_percent);
      if (sample.scope !== row.scope || !Number.isFinite(time) || previousTime - time > maxGap || time > previousTime || value === null || value >= t.low_activity_cpu_percent) break;
      if (lastTime - time >= duration) { sleeping = true; break; }
      previousTime = time;
    }
    const conditions = {
      scared: recentSecurity, feverish: fever,
      hungry: disk !== null && disk <= t.disk_free_warning_percent,
      tired: cpu !== null && cpu >= t.cpu_warning_percent,
      worried: memory !== null && memory >= t.memory_warning_percent,
      sleeping,
      forecast: ['tired', 'hungry', 'worried'].includes(prediction.predicted_mood) && ageSeconds(prediction.generated_at) <= settings.stale_after_seconds
    };
    const priority = settings.mood_priority || ['scared', 'feverish', 'hungry', 'tired', 'worried', 'forecast', 'sleeping'];
    for (const mood of priority) if (conditions[mood]) return mood === 'forecast' ? 'worried' : mood;
    return 'happy';
  }

  function activeTestMode(mode) {
    const cases = ['CPU', 'Memory', 'Disk', 'Temperature', 'Scared', 'Sleeping', 'Happy', 'Network'];
    return mode && mode.enabled === true && cases.includes(mode.case) && Date.parse(mode.expires_at) > Date.now() ? mode.case : null;
  }

  function makeTestView(testCase, liveRow, mode, history = []) {
    const t = settings.thresholds;
    const now = Date.now();
    const below = (limit, normal) => Math.max(0, Math.min(normal, Number(limit) - 1));
    const row = { ...liveRow, timestamp: new Date(now).toISOString(), scope: 'test-overlay',
      cpu_percent: below(t.cpu_warning_percent, 20), mem_used_percent: below(t.memory_warning_percent, 45),
      disk_free_percent: Math.min(100, Math.max(80, Number(t.disk_free_warning_percent) + 1)),
      net_rx_bytes_per_sec: 0, net_tx_bytes_per_sec: 0, load_1m: '', temp_c: '', extra_metric_name: '', extra_metric_value: '' };
    let events = [];
    if (testCase === 'CPU') {
      const started = Date.parse(mode?.started_at || '');
      const samples = history.filter(sample => Date.parse(sample.timestamp) >= started && numberOrNull(sample.cpu_percent) !== null);
      const peak = samples.reduce((best, sample) => !best || Number(sample.cpu_percent) > Number(best.cpu_percent) ? sample : best, null);
      row.cpu_percent = peak?.cpu_percent ?? '';
      row.timestamp = peak?.timestamp || liveRow?.timestamp || row.timestamp;
    }
    if (testCase === 'Memory') row.mem_used_percent = Math.min(100, Number(t.memory_warning_percent) + 1);
    if (testCase === 'Disk') row.disk_free_percent = Math.max(0, Number(t.disk_free_warning_percent) - 1);
    if (testCase === 'Temperature') row.temp_c = Number(t.temperature_warning_c) + 1;
    if (testCase === 'Network') { row.net_rx_bytes_per_sec = 2097152; row.net_tx_bytes_per_sec = 524288; }
    if (testCase === 'Scared') events = [{ timestamp: row.timestamp, source: 'test', check: 'test', event_type: 'synthetic_demo', message: 'Simulated security event for the mood test.' }];
    let rows = [row];
    if (testCase === 'Sleeping') {
      const count = Math.max(1, Math.ceil(Number(t.sleep_after_minutes) * 60 / settings.sample_interval_seconds) + 1);
      rows = Array.from({ length: count }, (_, index) => ({ ...row,
        timestamp: new Date(now - (count - 1 - index) * settings.sample_interval_seconds * 1000).toISOString(),
        cpu_percent: below(t.low_activity_cpu_percent, 2) }));
    }
    return { rows, events };
  }

  function setMeter(id, value, inverse) {
    const meter = el(id); if (!meter) return;
    const number = numberOrNull(value);
    meter.style.width = number === null ? '0%' : `${Math.max(0, Math.min(100, inverse ? 100 - number : number))}%`;
  }
  function formatRate(value) {
    const rate = numberOrNull(value); if (rate === null) return 'N/A';
    const units = ['B/s', 'KB/s', 'MB/s', 'GB/s']; let amount = rate; let index = 0;
    while (amount >= 1024 && index < units.length - 1) { amount /= 1024; index++; }
    return `${amount.toFixed(index ? 1 : 0)} ${units[index]}`;
  }
  function timeLabel(value) {
    const date = new Date(value); return Number.isNaN(date.getTime()) ? 'time unavailable' : date.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });
  }
  function setMood(mood, row, isStale) {
    latestMood = mood;
    const previewing = previewMood !== 'live';
    soundValid = previewing || (!!row && !isStale);
    if (soundPlayer) { soundPlayer.transition(mood,soundValid,previewing?'preview':row?.scope||'live'); el('sound-replay').disabled=!soundPlayer.enabled||!soundValid; }
    const stage = el('pet-stage'); stage.dataset.mood = mood;
    el('pet-card')?.setAttribute('data-mood', mood);
    addOtter(el('main-otter'), mood, true);
    el('mood-title').textContent = previewing ? `${mood[0].toUpperCase()}${mood.slice(1)} · preview` : isStale ? `${mood[0].toUpperCase()}${mood.slice(1)} · data is stale` : mood[0].toUpperCase() + mood.slice(1);
    el('mood-pill').textContent = previewing ? 'Preview only' : isStale ? 'Needs a fresh check-in' : (mood === 'happy' ? 'All paws on deck' : 'Otter status');
    el('mood-sentence').textContent = sentenceFor(mood);
    const ascii = el('ascii-face'); if (ascii) ascii.textContent = faceFor(mood);
    el('stage-caption').textContent = previewing ? 'Mood preview · live readings stay unchanged' : mood === 'sleeping' ? 'A calm little river.' : mood === 'scared' ? 'Something new caught my eye.' : 'Paddling along with your system.';
    document.querySelectorAll('[data-mood-tile]').forEach((tile) => tile.classList.toggle('current', tile.dataset.moodTile === mood));
  }
  function renderAlerts(alerts, events) {
    const all = latestFirst([
      ...alerts.map((item) => ({ ...item, kind: 'alert' })),
      ...events.map((item) => ({ ...item, kind: 'security' }))
    ]).slice(0, 5);
    el('alert-count').textContent = String(all.length);
    const list = el('alerts-list'); list.replaceChildren();
    if (!all.length) { const empty = document.createElement('li'); empty.className = 'empty-state'; empty.textContent = 'No alerts yet. Your otter is keeping an eye out.'; list.append(empty); return; }
    all.forEach((item) => {
      const li = document.createElement('li'); const dot = document.createElement('i'); dot.className = `alert-dot${item.kind === 'security' ? ' security' : ''}`;
      const body = document.createElement('div'); const text = document.createElement('span');
      text.textContent = item.message || `${item.metric || item.event_type || 'System'} warning`;
      const time = document.createElement('small'); time.className = 'alert-time'; time.textContent = `${item.source || item.check || 'system'} · ${timeLabel(item.timestamp)}`;
      body.append(text, time); li.append(dot, body); list.append(li);
    });
  }
  async function refreshDashboard() {
    const sequence=++refreshSequence;
    const [historyText, alertsText, eventsText, prediction, loadedSettings, mode, hostStatus] = await Promise.all([
      getText('/data/history.csv'), getText('/data/alerts.log'), getText('/data/security_events.jsonl'),
      getJson('/data/prediction.json', {}), getJson('/config/settings.json', defaults), getJson('/data/test-mode.json', {}), getJson('/data/host-status.json', {})
    ]);
    if(sequence!==refreshSequence)return;
    settings = { ...defaults, ...loadedSettings, thresholds: { ...defaults.thresholds, ...(loadedSettings.thresholds || {}) } };
    const profileNotice = el('threshold-profile-note');
    if (profileNotice) profileNotice.hidden = settings.threshold_profile !== 'test';
    const parsedRows = parseHistory(historyText);
    if (parsedRows.length) lastLiveRows = parsedRows;
    latestRows = lastLiveRows.slice();
    let alerts = parseJsonLines(alertsText); let events = parseJsonLines(eventsText); let currentPrediction = prediction;
    const testCase = activeTestMode(mode);
    const liveRow = latestRows.at(-1);
    const banner = el('test-mode-banner');
    if (banner) {
      banner.hidden = !testCase;
      banner.textContent = testCase ? `TEST MODE · ${testCase} · ${testCase === 'CPU' ? 'Highest CPU sample since this test began. Other values are simulated.' : 'Values and events are simulated.'} Simulated values are excluded from live history.` : '';
    }
    if (testCase && (liveRow || testCase !== 'CPU')) {
      const view = makeTestView(testCase, liveRow, mode, latestRows);
      latestRows = view.rows; alerts = []; events = view.events; currentPrediction = {};
      previewMood = 'live';
      if (el('mood-preview')) el('mood-preview').value = 'live';
    }
    const row = latestRows.at(-1);
    const predictionText = el('prediction-reason');
    if (predictionText) predictionText.textContent = currentPrediction.reason && ageSeconds(currentPrediction.generated_at) <= settings.stale_after_seconds ? `${currentPrediction.predicted_mood}: ${currentPrediction.reason}` : 'Waiting for a fresh forecast.';
    if (!row) {
      el('connection-label').textContent = 'Waiting for the collector';
      el('updated-at').textContent = 'Waiting for the first real measurement…';
      el('scope-tag').textContent = 'Scope: waiting';
      el('data-note').textContent = 'No measurements are available yet. Start the collector to wake your otter.';
      setMood(previewMood === 'live' ? 'happy' : previewMood, null, false);
      if (previewMood === 'live') {
        el('mood-title').textContent = 'Waiting for data';
        el('mood-pill').textContent = 'Getting comfy';
        el('mood-sentence').textContent = 'I’m getting my paws ready to explore your system!';
        el('stage-caption').textContent = 'Your new little buddy is waking up.';
      }
      renderAlerts(alerts, events); return;
    }
    const stale = ageSeconds(testCase === 'CPU' ? liveRow?.timestamp : row.timestamp) > settings.stale_after_seconds;
    const mood = previewMood === 'live' ? chooseMood(row, alerts, events, currentPrediction) : previewMood;
    el('connection-label').textContent = testCase ? 'Test mode active' : stale ? 'Data has gone quiet' : 'nubii is connected';
    el('connection-label').parentElement.classList.toggle('connected', !stale);
    el('connection-label').parentElement.classList.toggle('stale', stale);
    el('updated-at').textContent = `${testCase === 'CPU' ? 'Peak sample' : 'Last sample'} ${timeLabel(row.timestamp)} · ${new Date(row.timestamp).toLocaleDateString()}`;
    el('scope-tag').textContent = `Scope: ${row.scope || 'unspecified'}${row.scope === 'windows-host' && hostStatus.drive ? ' · Disk: ' + hostStatus.drive : ''}`;
    const guardNote = el('guard-status');
    if (guardNote) guardNote.textContent = hostStatus.guard ? `Guard: ports ${hostStatus.guard.listening_ports}; integrity ${hostStatus.guard.file_integrity}` : '';
    const diskLabel = el('disk-label');
    if (diskLabel) diskLabel.textContent = hostStatus.drive && row.scope === 'windows-host' ? `Free disk (${hostStatus.drive})` : 'Free disk';
    el('data-note').textContent = row.scope === 'test-overlay' ? 'TEST MODE · simulated values are excluded from live history.' : row.scope === 'synthetic-test' ? 'SYNTHETIC TEST DATA · no device resources were changed.' : stale ? `The last sample is older than ${settings.stale_after_seconds} seconds. Values are shown as the last observation, not live readings.` : `Real ${row.scope === 'windows-host' ? 'Windows host' : 'system'} measurements · sample every ${settings.sample_interval_seconds} seconds.`;
    el('cpu-value').textContent = percent(row.cpu_percent); setMeter('cpu-meter', row.cpu_percent, false);
    el('memory-value').textContent = percent(row.mem_used_percent); setMeter('memory-meter', row.mem_used_percent, false);
    el('disk-value').textContent = percent(row.disk_free_percent); setMeter('disk-meter', row.disk_free_percent, false);
    const temp = numberOrNull(row.temp_c);
    el('temp-value').textContent = temp === null ? 'N/A' : `${temp.toFixed(1)}°C`;
    el('temp-note').textContent = temp === null ? `${row.extra_metric_name === 'cpu_processor_queue_length' ? 'Windows CPU queue (activity proxy)' : row.extra_metric_name || 'Temperature sensor'}: ${row.extra_metric_value === '' || row.extra_metric_value == null ? 'unavailable' : row.extra_metric_value}` : 'Measured from an exposed thermal sensor';
    el('network-value').textContent = `↓ ${formatRate(row.net_rx_bytes_per_sec)}  ↑ ${formatRate(row.net_tx_bytes_per_sec)}`;
    el('load-value').textContent = row.scope === 'windows-host' ? `Processor queue: ${numberOrNull(row.extra_metric_value) ?? 'N/A'}` : `Load average: ${numberOrNull(row.load_1m) === null ? 'N/A' : Number(row.load_1m).toFixed(2)}`;
    setMood(mood, row, stale); renderAlerts(alerts, events);
  }

  function escapeHtml(value) {
    return String(value ?? '').replace(/[&<>"']/g, (char) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[char]));
  }
  function renderReport() {
    const tbody = el('report-rows'); if (!tbody) return;
    const cutoff = Date.now() - 60 * 60 * 1000;
    lastReportRows = latestRows.filter((row) => Date.parse(row.timestamp) >= cutoff && Date.parse(row.timestamp) <= Date.now() && !['test-overlay','synthetic-test'].includes(row.scope));
    el('report-generated').textContent = `Generated ${new Date().toLocaleString()} · ${lastReportRows.length} samples in the last hour`;
    tbody.replaceChildren();
    if (!lastReportRows.length) {
      const tr = document.createElement('tr'); const td = document.createElement('td'); td.colSpan = 10; td.className = 'empty-state'; td.textContent = 'No recorded samples from the last hour yet.'; tr.append(td); tbody.append(tr); return;
    }
    lastReportRows.slice().reverse().forEach((row) => {
      const tr = document.createElement('tr');
      const values = [new Date(row.timestamp).toISOString().replace('T', ' ').replace('.000Z', ' UTC'), row.scope || 'unspecified', percent(row.cpu_percent), percent(row.mem_used_percent), percent(row.disk_free_percent), formatRate(row.net_rx_bytes_per_sec), formatRate(row.net_tx_bytes_per_sec), numberOrNull(row.load_1m) === null ? 'N/A' : Number(row.load_1m).toFixed(2), numberOrNull(row.temp_c) === null ? 'N/A' : `${Number(row.temp_c).toFixed(1)}°C`, numberOrNull(row.extra_metric_value)===null?'N/A':`${row.extra_metric_name}: ${row.extra_metric_value}`];
      values.forEach((value) => { const td = document.createElement('td'); td.textContent = value; tr.append(td); }); tbody.append(tr);
    });
  }
  async function downloadReport() {
    const button = el('download-report'); if (!button) return;
    const clone = document.documentElement.cloneNode(true);
    clone.querySelectorAll('script, #download-report').forEach((node) => node.remove());
    const cssFiles = ['css/styles.css', 'css/river-themes.css'];
    const css = await Promise.all(cssFiles.map(getText));
    clone.querySelectorAll('link[rel="stylesheet"]').forEach((link, index) => {
      const style = document.createElement('style'); style.textContent = css[index] || ''; link.replaceWith(style);
    });
    const blob = new Blob(['<!doctype html>\n', clone.outerHTML], { type: 'text/html;charset=utf-8' });
    const url = URL.createObjectURL(blob); const anchor = document.createElement('a');
    anchor.href = url; anchor.download = `nubii-last-hour-${new Date().toISOString().slice(0, 10)}.html`;
    anchor.click(); URL.revokeObjectURL(url);
  }

  initializeTheme();
  if (el('mood-gallery')) {
    el('mood-preview').addEventListener('change', (event) => {
      previewMood = event.target.value;
      if(previewMood!=='live')setMood(previewMood,latestRows.at(-1),false);
      refreshDashboard().catch(() => {});
    });
    initializeSounds(); buildGallery(); refreshDashboard().catch(() => {}); window.setInterval(() => refreshDashboard().catch(() => {}), 5000);
  }
  if (el('report-rows')) {
    Promise.all([getText('/data/history.csv'), getJson('/config/settings.json', defaults)]).then(([history, loadedSettings]) => {
      settings = { ...defaults, ...loadedSettings, thresholds: { ...defaults.thresholds, ...(loadedSettings.thresholds || {}) } };
      latestRows = parseHistory(history); renderReport();
    });
    window.setInterval(async () => { latestRows = parseHistory(await getText('/data/history.csv')); renderReport(); }, 10000);
    el('download-report').addEventListener('click', downloadReport);
  }
})();
