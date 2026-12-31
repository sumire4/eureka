// Arama profillerindeki kariyer ve pist geçmişini üretir: assets/data/history.json
// Sezon bitince yılda bir kez çalıştırmak yeterli:  node tool/build_history.mjs
// Kaynaklar: Jolpica (sonuçlar), Wikipedia/Wikimedia Commons (fotoğraf adresleri).
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const API = 'https://api.jolpi.ca/ergast/f1';
const CACHE = path.join(os.tmpdir(), 'eureka-history');
fs.mkdirSync(CACHE, { recursive: true });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

/** Yanıtlar geçici klasörde tutulur; yarıda kalırsa kaldığı yerden sürer. */
async function get(url, gap = 300) {
  const file = path.join(CACHE, url.replace(/[^a-z0-9]+/gi, '_').slice(-150) + '.json');
  if (fs.existsSync(file)) return JSON.parse(fs.readFileSync(file, 'utf8'));
  for (let i = 0; i < 8; i++) {
    await sleep(gap);
    const r = await fetch(url, { headers: { 'User-Agent': 'f1-history-builder/1.0' } }).catch(() => null);
    if (r?.ok) {
      const j = await r.json();
      fs.writeFileSync(file, JSON.stringify(j));
      return j;
    }
    if (r?.status === 404) return null;
    await sleep(r?.status === 429 ? 20000 : 2000);
  }
  throw new Error('Alınamadı: ' + url);
}

async function races(p) {
  const all = [];
  for (let offset = 0; ; offset += 100) {
    const m = (await get(`${API}/${p}.json?limit=100&offset=${offset}`)).MRData;
    all.push(...m.RaceTable.Races);
    if (offset + 100 >= +m.total) return all;
  }
}

const src = fs.readFileSync('lib/data/f1_grid.dart', 'utf8');
const fold = (s) => s.normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/ı/g, 'i').toLowerCase();

// ── Uygulamadaki listeler ───────────────────────────────────────────────
const teamNames = [...src.matchAll(/F1Team(?:\.legacy)?\('([^']+)'/g)].map((m) => m[1]);
const driverNames = [
  ...[...src.matchAll(/F1Team\('[^']+', Color\(\w+\), \[([^\]]+)\]/g)]
    .flatMap((m) => [...m[1].matchAll(/'([^']+)'/g)].map((x) => x[1])),
  ...[...src.matchAll(/F1LegacyDriver\('([^']+)'/g)].map((m) => m[1]),
];
const circuitNames = [...fs.readFileSync('lib/data/f1_circuits.dart', 'utf8')
  .matchAll(/^  F1Circuit\('([^']+)'/gm)].map((m) => m[1]);

const TEAM = {
  'Red Bull Racing': 'red_bull', 'Racing Bulls': 'rb', 'Alfa Romeo': 'alfa', 'HRT': 'hrt',
  'Virgin Racing': 'virgin', 'Brawn GP': 'brawn', 'Spyker': 'spyker spyker_mf1',
  'Team Lotus': 'team_lotus lotus-climax lotus-ford lotus-brm lotus-borgward lotus-maserati lotus-pw',
  'McLaren': 'mclaren mclaren-alfa_romeo mclaren-brm mclaren-ford mclaren-seren',
  'Brabham': 'brabham brabham-alfa_romeo brabham-brm brabham-climax brabham-ford brabham-repco',
  'March': 'march march-alfa_romeo march-ford', 'Shadow': 'shadow shadow-ford shadow-matra',
  'BRM': 'brm brm-ford', 'Matra': 'matra matra-ford',
  'Cooper': 'cooper cooper-alfa_romeo cooper-ats cooper-borgward cooper-brm cooper-castellotti cooper-climax cooper-ferrari cooper-ford cooper-maserati cooper-osca',
};
const teamIds = (n) => (TEAM[n] ?? fold(n).replace(/ /g, '_')).split(' ');

const CIRCUIT = {
  'Albert Park': 'albert_park', 'Şanghay': 'shanghai', 'Bahreyn (Sakhir)': 'bahrain', 'Cidde': 'jeddah',
  'Gilles Villeneuve': 'villeneuve', 'Monako': 'monaco', 'Barcelona-Catalunya': 'catalunya',
  'Algarve (Portimão)': 'portimao', 'Spa-Francorchamps': 'spa', 'Bakü': 'baku', 'İstanbul Park': 'istanbul',
  'Circuit of the Americas': 'americas', 'Hermanos Rodríguez': 'rodriguez', 'Las Vegas': 'vegas',
  'Lusail': 'losail', 'Paul Ricard': 'ricard', 'Soçi': 'sochi', 'Buenos Aires': 'galvez',
  'Jacarepaguá': 'jacarepagua', 'Dijon-Prenois': 'dijon', 'Red Bull Ring': 'red_bull_ring',
};
const circuitId = (n) => CIRCUIT[n] ?? fold(n).replace(/[ -]/g, '_');

// ── Tüm zamanların ilk üçü ve ilk sıradan startlar ──────────────────────
const flat = (list, circuit) => list.flatMap((r) => r.Results.map((x) => ({
  year: +r.season, round: +r.round, gp: r.raceName, circuit: r.Circuit.circuitId,
  driver: x.Driver.driverId, name: `${x.Driver.givenName} ${x.Driver.familyName}`,
  team: x.Constructor.constructorId, teamName: x.Constructor.name,
  pos: x.positionText, status: x.status,
})));
const podium = [];
for (const p of [1, 2, 3]) podium.push(flat(await races(`results/${p}`)));
const grid1 = flat(await races('grid/1/results'));
const wins = podium[0];
const last = wins.at(-1);
console.log('ilk üçler tamam; son yarış', last.year, last.round);

const top = (list, key, n) => {
  const c = new Map();
  for (const x of list) c.set(x[key], (c.get(x[key]) ?? 0) + 1);
  return [...c].sort((a, b) => b[1] - a[1]).slice(0, n);
};
const mark = (x) => (x ? [x.year, x.gp] : null);

// ── Sezon sıralamaları ──────────────────────────────────────────────────
const dSeasons = {}, cSeasons = {}, champions = {};
for (let y = 1950; y <= last.year; y++) {
  const d = (await get(`${API}/${y}/driverstandings.json?limit=100`)).MRData.StandingsTable.StandingsLists[0];
  for (const s of d?.DriverStandings ?? []) {
    (dSeasons[s.Driver.driverId] ??= []).push([y, +s.position || 0, +s.points, +s.wins,
      s.Constructors.map((c) => c.name).join(' / ')]);
    if (s.position === '1') {
      champions[y] = { name: `${s.Driver.givenName} ${s.Driver.familyName}`,
        teams: s.Constructors.map((c) => c.constructorId) };
    }
  }
  if (y < 1958) continue;
  const c = (await get(`${API}/${y}/constructorstandings.json?limit=100`)).MRData.StandingsTable.StandingsLists[0];
  for (const s of c?.ConstructorStandings ?? []) {
    (cSeasons[s.Constructor.constructorId] ??= []).push([y, +s.position || 0, +s.points, +s.wins]);
  }
}
console.log('sıralamalar tamam');

// ── Pilotlar ────────────────────────────────────────────────────────────
const people = [];
for (const o of [0, 100, 200, 300, 400, 500, 600, 700, 800]) {
  people.push(...(await get(`${API}/drivers.json?limit=100&offset=${o}`)).MRData.DriverTable.Drivers);
}
// Baba-oğul aynı adı taşıyabilir; listedeki kişi elle seçilir.
const SAME = { 'Juan Manuel Fangio': 'fangio', 'Zhou Guanyu': 'zhou', 'Carlos Sainz': 'sainz', 'Giuseppe Farina': 'farina' };
const drivers = {};
for (const name of driverNames) {
  const p = people.find((x) => x.driverId === SAME[name]) ??
    people.find((x) => fold(`${x.givenName} ${x.familyName}`) === fold(name));
  if (!p) { console.log('!! pilot yok', name); continue; }
  const id = p.driverId;
  const entries = flat(await races(`drivers/${id}/results`));
  // Sıralamayı geçemeyen veya hiç başlamayanlar yarış sayılmaz.
  const started = entries.filter((e) => !['F', 'W'].includes(e.pos) &&
    !/did not (start|qualify|prequalify)|withdr/i.test(e.status));
  const w = wins.filter((x) => x.driver === id);
  const title = decodeURIComponent(p.url.split('/wiki/')[1]);
  const sum = await get(`https://en.wikipedia.org/api/rest_v1/page/summary/${encodeURIComponent(title)}`, 120);
  const photo = sum?.thumbnail?.source?.split('?')[0];
  drivers[name] = {
    id, born: p.dateOfBirth, nat: p.nationality, number: p.permanentNumber,
    races: new Set(started.map((e) => `${e.year}-${e.round}`)).size,
    wins: w.length, podiums: podium.reduce((a, l) => a + l.filter((x) => x.driver === id).length, 0),
    poles: grid1.filter((x) => x.driver === id).length,
    first: mark(started[0]), last: mark(started.at(-1)),
    firstWin: mark(w[0]), lastWin: mark(w.at(-1)),
    tracks: top(w, 'circuit', 1)[0],
    seasons: dSeasons[id] ?? [],
    photo: photo && /\/commons\//.test(photo) ? photo : undefined,
    wiki: sum?.content_urls?.mobile?.page,
  };
}
console.log('pilotlar tamam', Object.keys(drivers).length);

// ── Takımlar ────────────────────────────────────────────────────────────
const teams = {};
for (const name of teamNames) {
  const ids = teamIds(name);
  const mine = (l) => l.filter((x) => ids.includes(x.team));
  let count;
  if (ids.length === 1) {
    count = +(await get(`${API}/constructors/${ids[0]}/races.json?limit=1`)).MRData.total;
  } else {
    const seen = new Set();
    for (const id of ids) for (const r of await races(`constructors/${id}/races`)) seen.add(`${r.season}-${r.round}`);
    count = seen.size;
  }
  // Aynı yıl birden çok motorla yarışan takımda en iyi derece alınır.
  const by = new Map();
  for (const s of ids.flatMap((i) => cSeasons[i] ?? [])) {
    const o = by.get(s[0]);
    if (!o || s[1] < o[1]) by.set(s[0], s);
  }
  const w = mine(wins);
  teams[name] = {
    ids, races: count, wins: new Set(w.map((x) => `${x.year}-${x.round}`)).size,
    podiums: podium.reduce((a, l) => a + mine(l).length, 0), poles: mine(grid1).length,
    titles: [...by.values()].filter((s) => s[1] === 1).map((s) => s[0]).sort(),
    champions: Object.entries(champions).filter(([, c]) => c.teams.some((t) => ids.includes(t)))
      .map(([y, c]) => [+y, c.name]),
    firstWin: mark(w[0]), lastWin: mark(w.at(-1)), topDrivers: top(w, 'name', 3),
    seasons: [...by.values()].sort((a, b) => a[0] - b[0]),
  };
  if (!count) console.log('!! takım yarışı yok', name, ids);
}

// ── Pistler ─────────────────────────────────────────────────────────────
const circuits = {};
for (const name of circuitNames) {
  const id = circuitId(name);
  const w = wins.filter((x) => x.circuit === id);
  if (!w.length) { console.log('!! pist kazananı yok', name, id); continue; }
  circuits[name] = {
    id, races: new Set(w.map((x) => `${x.year}-${x.round}`)).size, first: w[0].year, last: w.at(-1).year,
    winners: w.slice(-8).reverse().map((x) => [x.year, x.name, x.teamName]),
    topDrivers: top(w, 'name', 3), topTeams: top(w, 'teamName', 3),
  };
}
// Pilotların en çok kazandığı pist, uygulamadaki adıyla yazılır.
const byId = Object.fromEntries(Object.entries(circuits).map(([n, c]) => [c.id, n]));
for (const d of Object.values(drivers)) {
  if (d.tracks) d.tracks = byId[d.tracks[0]] ? [byId[d.tracks[0]], d.tracks[1]] : undefined;
}

fs.mkdirSync('assets/data', { recursive: true });
fs.writeFileSync('assets/data/history.json', JSON.stringify({ until: last.year, drivers, teams, circuits }));
console.log('yazıldı', fs.statSync('assets/data/history.json').size, 'bayt');
