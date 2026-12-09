import test from 'node:test';
import assert from 'node:assert/strict';
import {operate} from '../server/rooms.mjs';
test('dupla independente: entrada, rádio, salas, relés e fuga',()=>{
 const original=Date.now;
 let clock=original();
 Date.now=()=>clock;
 try{
  const a=operate('create'),c=a.state.room;
  assert.equal(a.state.phase,0);
  const b=operate('join',{room:c});
  assert.equal(b.state.phase,1);
  assert.equal(operate('join',{room:c}).status,409);
  assert.equal(operate('tick',{room:c,token:'a'.repeat(48)}).status,403);
  const act=(p,action,v={})=>operate(action,{room:c,token:p.token,...v});
  const pa=act(a,'tick').state.clues,pb=b.state.clues;
  assert.deepEqual(act(a,'tick',{pos:[5,5]}).state.pos,[-5,5]);
  assert.equal(act(a,'use',{target:'terminal',answer:'0000'}).status,400);
  const send=(p,pos)=>{clock+=1500;return act(p,'tick',{pos}).state;};
  const move=(p,to)=>{
   let cur=act(p,'tick').state.pos;
   while(Math.hypot(cur[0]-to[0],cur[1]-to[1])>3){const d=Math.hypot(cur[0]-to[0],cur[1]-to[1]);const next=cur.map((n,i)=>n+3*(to[i]-n)/d);const updated=send(p,next).pos;assert.notDeepEqual(updated,cur);cur=updated;}
   assert.deepEqual(send(p,to).pos,to);
  };
  act(a,'radio',{entry:0});
  assert.match(act(b,'tick').state.log.at(-1).text,new RegExp(pa.join(' e ')));
  move(a,[-8.6,-4.6]);move(b,[8.6,-4.6]);
  assert.equal(act(a,'use',{target:'terminal',answer:[pa[0],pb[0],pa[1],pb[1]].join('')}).state.phase,1);
  assert.equal(act(b,'use',{target:'terminal',answer:[pb[0],pa[0],pb[1],pa[1]].join('')}).state.phase,2);
  move(a,[-4,-11]);move(b,[4,-11]);
  assert.equal(act(a,'use',{target:'lever'}).state.phase,2);
  clock+=5501;
  assert.equal(act(b,'use',{target:'lever'}).state.phase,2);
  clock+=900;
  assert.equal(act(a,'use',{target:'lever'}).state.phase,3);
  move(a,[-1.2,-16.1]);move(b,[1.2,-16.1]);
  assert.equal(act(a,'use',{target:'escape'}).state.phase,3);
  assert.equal(act(b,'use',{target:'escape'}).state.phase,4);
  assert.equal(act(a,'tick').state.phase,4);
 }finally{Date.now=original;}
});
