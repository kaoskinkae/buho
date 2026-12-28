import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import vm from 'node:vm';

const html = readFileSync(new URL('../Web/index.html', import.meta.url), 'utf8');
const scripts = [...html.matchAll(/<script>([\s\S]*?)<\/script>/g)];
for (const [, source] of scripts) new vm.Script(source);

const elements = {};
const byId = id => elements[id] ??= {
  append() {}, showModal() { this.open = true }, close() { this.open = false }
};
let response, reloads = 0;
const context = vm.createContext({
  document: { getElementById: byId, documentElement: {}, createElement: () => ({}) },
  navigator: { language: 'es' }, location: { reload() { reloads++ } },
  AbortController, setTimeout: () => {}, clearTimeout() {}, addEventListener() {},
  fetch: async () => response
});
vm.runInContext(scripts[0][1].split('load();setInterval')[0], context);
const load = async data => {
  response = { ok: true, json: async () => data };
  await context.load();
};
await context.load();
assert.match(elements.warns.innerHTML, /Sin conexión/);
assert.equal(elements.grid.innerHTML, '');
await load({ mode: 'demo' });
assert.match(elements.sub.textContent, /EJEMPLO/);
elements.dlg.showModal();
const real = { mode: 'real', updated: Date.now(), rooms: [{ id: 'a', name: 'Cocina' }], sensors: [] };
await load(real);
assert.equal(elements.dlg.open, false);
assert.match(elements.sub.textContent, /En vivo/);
response = { ok: false, status: 500 };
await context.open_('a', 'day');
assert.match(elements.charts.textContent, /Sin conexión/);
await context.load();
assert.match(elements.grid.innerHTML, /Cocina/);
assert.doesNotMatch(elements.sub.textContent, /En vivo/);
await load(real);
assert.equal(elements.warns.innerHTML, '');
response = { status: 401 };
await context.load();
assert.equal(reloads, 1);
await load({ ...real, cached:true, nextPoll:Date.now()+150000 });
assert.match(elements.countdown.textContent, /02:30/);
assert.match(elements.sub.textContent, /Última lectura guardada/);
assert.doesNotMatch(elements.sub.textContent, /En vivo/);
await load({ ...real, nextPoll:Date.now()-1 });
assert.match(elements.countdown.textContent, /Actualizando/);
assert.equal(vm.runInContext('loading',context), false);
