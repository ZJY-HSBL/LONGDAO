import test from 'node:test';
import assert from 'node:assert/strict';
import {TOWNS} from '../src/scenario.js';
import {initial,valid,pathfind,order,tick,buy,recruit,work,halt} from '../src/world.js';
test('initial state and connectivity',()=>{assert.ok(valid(initial()));for(const t of TOWNS)assert.ok(pathfind('bian',t.id));assert.equal(pathfind('bad','bian'),null);});
test('travel and save roundtrip',()=>{const s=initial();assert.ok(order(s,'hang'));assert.equal(buy(s),false);for(let i=0;i<50&&s.route.length;i++)tick(s);assert.equal(s.location,'hang');assert.equal(s.route.length,0);assert.ok(valid(JSON.parse(JSON.stringify(s))));});
test('economy and recruitment',()=>{const s=initial();assert.ok(buy(s));assert.equal(s.grain,55);assert.ok(recruit(s));assert.equal(s.troops,17);assert.ok(work(s));assert.equal(s.day,1);});
test('starvation and invalid saves',()=>{const s=initial();s.grain=0;for(let i=0;i<3;i++)tick(s);assert.equal(s.troops,11);assert.equal(s.morale,68);s.route=['dali'];assert.equal(valid(s),false);});
test('halt returns to last town',()=>{const s=initial();order(s,'hang');tick(s);assert.ok(halt(s));assert.equal(s.location,'bian');assert.ok(valid(s));});
