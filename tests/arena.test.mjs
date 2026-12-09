import test from 'node:test';
import assert from 'node:assert/strict';
import {arena,walk,clear} from '../server/arena.mjs';

test('arena tridimensional: salas, posição autorizada, abrigo e alternância',()=>{
 const store=new Map();let now=1000;
 const run=(op,data={})=>arena(op,data,store,now);
 const a=run('create'),id=a.state.id,b=run('join',{id});
 const x=(side,inputs={})=>run('tick',{id,token:[a.token,b.token][side],n:0,...inputs});
 assert.equal(a.state.stage,'wait');
 assert.equal(b.state.stage,'hide');
 assert.equal(x(0,{p:[0,15]}).state.p[1],19);
 assert.equal(x(0,{token:'a'.repeat(48)}).status,403);
 assert.equal(walk(-17,-10),false);
 assert.equal(clear([-7,-4],[1,-4]),false);
 for(let i=0;i<10;i++){now+=250;x(1,{p:[1,-19+i*.7]});}
 now+=4001;
 assert.equal(x(0).state.stage,'hunt');
 assert.deepEqual(x(0,{p:[-18,-1]}).state.p,[-1,19]);
 store.get(id).players[1].p=[-1,13]; // Fixture: target visible in the southern lane.
 const hit=x(0,{fire:true,aim:[0,-1]});
 assert.equal(hit.state.stage,'pause');
 assert.equal(hit.state.note,'ALVO MARCADO');
 assert.ok(hit.state.scores[0]>80);
 now+=3601;
 assert.equal(x(1).state.n,1);
 assert.equal(x(1).state.stage,'hide');
});

test('fim sem pulsos e placar por escapar',()=>{
 const store=new Map();let t=400;
 const a=arena('create',{},store,t);
 const b=arena('join',{id:a.state.id},store,t);
 t+=6501;
 let r;
 for(let i=0;i<7;i++){
  r=arena('tick',{n:0,token:a.token,id:a.state.id,fire:true,aim:[0,1]},store,t);
  t+=500;
 }
 assert.deepEqual(r.state.scores,[0,60]);
 assert.equal(r.state.stage,'pause');
 assert.equal(arena('tick',{id:a.state.id,token:b.token,n:0},store,t).state.note,'O AGENTE ESCAPOU');
});
