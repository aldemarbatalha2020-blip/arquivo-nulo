import test from 'node:test';
import assert from 'node:assert/strict';
import {duel,rules} from '../server/duel.mjs';

function session(){
 const store=new Map();
 let now=10_000;
 const call=(a,d={})=>duel(a,d,store,now);
 const a=call('create'), room=a.state.room;
 assert.equal(a.state.stage,'waiting');
 const b=call('join',{room});
 const play=(who,action,body={})=>call(action,{room,token:[a.token,b.token][who],...body});
 return {play,step(ms){now+=ms;},room,call};
}

test('private position, role separation, movement and scan charges',()=>{
 const {play,step,room,call}=session();
 assert.equal(call('tick',{room,token:'0'.repeat(48)}).status,403);
 assert.equal(call('join',{room}).status,409);
 assert.equal(play(0,'tick').state.pad,null);
 assert.equal(play(0,'move',{pad:0,round:1}).status,409);
 assert.equal(play(1,'move',{pad:0,round:1}).state.pad,0);
 assert.equal(play(0,'shoot',{pad:0,round:1}).status,409);
 step(rules.hide);
 assert.equal(play(1,'move',{pad:11,round:1}).status,400);
 assert.equal(play(1,'move',{pad:1,round:1}).state.pad,1);
 assert.equal(play(1,'move',{pad:2,round:1}).status,409);
 assert.equal(play(0,'shoot',{pad:0,round:1}).state.charges,3);
 assert.equal(play(0,'shoot',{pad:1,round:1}).status,409);
 step(700);
 const hit=play(0,'shoot',{pad:1,round:1}).state;
 assert.equal(hit.stage,'break');
 assert.equal(hit.last.found,true);
 assert.ok(hit.scores[0]>75);
 step(rules.break);
 assert.equal(play(0,'tick').state.hunter,1);
 assert.equal(play(1,'shoot',{pad:1,round:1}).status,409);
});
test('four rounds, survival points, and two-player rematch',()=>{
 const {play,step}=session();
 for(let round=1;round<=rules.rounds;round++){
  const hunter=(round-1)%2;
  const hide=play(1-hunter,'move',{pad:11,round}).state;
  assert.equal(hide.hunter,hunter);
  step(rules.hide);
  if(round===1){
   for(let i=0;i<rules.charges;i++){assert.equal(play(hunter,'shoot',{pad:i,round}).state.charges,3-i);step(700);}
   step(rules.break-700);
  }else{
   step(rules.hunt-9000);
   assert.equal(play(hunter,'tick').state.cue,'SETOR DIREITO');
   assert.equal(play(hunter,'tick').state.pad,null);
   step(9000);
   assert.equal(play(1-hunter,'tick').state.last.points,60);
   step(rules.break);
  }
 }
 const end=play(0,'tick').state;
 assert.equal(end.stage,'done');
 assert.deepEqual(end.scores,[120,120]);
 assert.equal(play(0,'rematch').state.stage,'done');
 const next=play(1,'rematch').state;
 assert.equal(next.stage,'hide');
 assert.equal(next.round,1);
 assert.deepEqual(next.scores,[0,0]);
});
