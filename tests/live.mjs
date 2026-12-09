import {execFile} from 'node:child_process';
import {promisify} from 'node:util';
import assert from 'node:assert/strict';
const run=promisify(execFile), url=process.env.ARQUIVO_NULO_SERVER;
const sleep=t=>new Promise(r=>setTimeout(r,t));
async function call(action, data={}, code=200){
 const {stdout}=await run('curl',['-sS','--retry','2','--retry-delay','0','--connect-timeout','12','--max-time','20','-H','Content-Type: application/json','--data',JSON.stringify(data),'-w','\n%{http_code}',url+'/v1/'+action]);
 let cut=stdout.lastIndexOf('\n');
 assert.equal(Number(stdout.slice(cut+1)),code,action+': '+stdout.slice(0,cut).slice(0,100));
 return JSON.parse(stdout.slice(0,cut));
}
const a=await call('create'),room=a.state.room,b=await call('join',{room}),q=(p,action,data={})=>call(action,{room,token:p.token,...data});
assert.equal(b.state.phase,1);
await call('join',{room},409);
const x=(await q(a,'tick')).state.clues,y=b.state.clues;
await q(a,'radio',{entry:0});
assert.match((await q(b,'tick')).state.log.at(-1).text,new RegExp(x.join(' e ')));
console.log('Servidor ao vivo: sala e rádio confirmados.');
const act=(p,target,answer='')=>q(p,'use',{target,answer});
async function move(p,pos){
 let from=(await q(p,'tick')).state.pos;let loops=0;
 while(Math.hypot(pos[0]-from[0],pos[1]-from[1])>.02){
  assert(loops++<25);
  const d=Math.hypot(pos[0]-from[0],pos[1]-from[1]), f=Math.min(1,2.7/d),next=from.map((v,i)=>v+(pos[i]-v)*f);
  await sleep(480);
  from=(await q(p,'tick',{pos:next})).state.pos;
 }
}
await Promise.all([move(a,[-8.6,-4.6]),move(b,[8.6,-4.6])]);
await act(a,'terminal',[x[0],y[0],x[1],y[1]].join(''));assert.equal((await act(b,'terminal',[y[0],x[0],y[1],x[1]].join(''))).state.phase,2);
await Promise.all([move(a,[-4,-11]),move(b,[4,-11])]);
await act(a,'lever');assert.equal((await act(b,'lever')).state.phase,3);
await Promise.all([move(a,[-1.2,-16.1]),move(b,[1.2,-16.1])]);
await act(a,'escape');assert.equal((await act(b,'escape')).state.phase,4);
assert.equal((await q(a,'tick')).state.phase,4);
console.log('Servidor ao vivo: terminais, relés e fuga validados com dois clientes.');
