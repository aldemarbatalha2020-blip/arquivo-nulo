import {randomBytes,randomInt,timingSafeEqual} from 'node:crypto';
import {readFileSync} from 'node:fs';
const boxes=JSON.parse(readFileSync(new URL('../client/yard.json',import.meta.url)));
const rooms=new Map(), letters='ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const failure=(message,status=400)=>({message,status});
const fresh=now=>({token:randomBytes(24).toString('hex'),p:[0,0],yaw:0,seen:now,move:now});
const auth=(s,p)=>p&&typeof s==='string'&&/^[a-f0-9]{48}$/.test(s)&&timingSafeEqual(Buffer.from(s,'hex'),Buffer.from(p.token,'hex'));
const spawn=(i)=>i?[1,-19]:[-1,19];
export function walk(x,z,pad=.4){return Math.abs(x)<23.8&&Math.abs(z)<23.8&&!boxes.some(([a,b,w,d])=>Math.abs(x-a)<w/2+pad&&Math.abs(z-b)<d/2+pad);}
export function clear(a,b,pad=.1){
 const d=Math.hypot(b[0]-a[0],b[1]-a[1]),n=Math.ceil(d/.17);
 for(let k=1;k<n;k++)if(!walk(a[0]+(b[0]-a[0])*k/n,a[1]+(b[1]-a[1])*k/n,pad))return false;
 return true;
}
const chargeMax=7;
function round(r,at){
 r.stage='hide';r.end=at+6500;r.charges=chargeMax;r.cool=0;r.note='';r.pulse=0;
 r.players.forEach((p,i)=>{p.p=spawn(i);p.yaw=i?Math.PI:0;p.move=at;});
}
function outcome(r,hit,at){
 const i=(r.n%2)^(hit?0:1), pts=hit?80+Math.min(20,Math.ceil((r.end-at)/2000)):60;
 r.scores[i]+=pts;r.stage='pause';r.end=at+3600;r.note=hit?'ALVO MARCADO':'O AGENTE ESCAPOU';
}
function advance(r,now){
 while(r.end&&r.end<=now){
  if(r.stage==='hide'){r.stage='hunt';r.end+=35000;}
  else if(r.stage==='hunt')outcome(r,false,r.end);
  else if(r.stage==='pause'){
   if(r.n===3){r.stage='done';r.end=0;}
   else {r.n++;round(r,r.end);}
  }
 }
}
function view(r,i,now){
 const own=r.players[i],other=r.players[i^1];
 return {id:r.code,i,n:r.n,stage:r.stage,ms:Math.max(0,r.end-now),p:own.p,
 other:other&&now-other.seen<15000&&clear(own.p,other.p)?[...other.p,other.yaw]:null,
 scores:r.scores,charges:r.charges,pulse:r.pulse,note:r.note};
}
export function arena(op,input={},store=rooms,now=Date.now()){
 if(store===rooms)for(const [id,r] of rooms)if(now-r.last>30*60_000)rooms.delete(id);
 if(op==='create'){
  if(store.size>=750)return failure('Arena lotada.',503);
  let code;do{code=Array.from({length:7},()=>letters[randomInt(letters.length)]).join('');}while(store.has(code));
  const r={code,last:now,players:[fresh(now),null],n:0,stage:'wait',end:0,scores:[0,0],charges:chargeMax,pulse:0,note:''};r.players[0].p=spawn(0);store.set(code,r);
  return {token:r.players[0].token,state:view(r,0,now)};
 }
 const r=store.get(typeof input.id==='string'?input.id.trim().toUpperCase():'');
 if(!r)return failure('Sala 3D não encontrada.',404);
 if(op==='join'){
  if(r.players[1])return failure('A arena já está cheia.',409);
  r.players[1]=fresh(now);r.last=now;round(r,now);
  return {token:r.players[1].token,state:view(r,1,now)};
 }
 const i=r.players.findIndex(p=>auth(input.token,p));
 if(i<0)return failure('A sessão expirou.',403);
 const p=r.players[i];r.last=p.seen=now;advance(r,now);
 const hunter=r.n%2;
 if(input.n===r.n&&(r.stage==='hunt'||(r.stage==='hide'&&i!==hunter))){
  if(Array.isArray(input.p)&&input.p.length===2&&input.p.every(Number.isFinite)){
   const d= Math.hypot(input.p[0]-p.p[0],input.p[1]-p.p[1]);
   const budget=.33+Math.min(800,Math.max(0,now-p.move))*.0099;
   if(d<=budget&&walk(...input.p)&&clear(p.p,input.p,.33)){p.p=input.p;p.move=now;}
  }
  if(Number.isFinite(input.yaw))p.yaw=input.yaw;
  const aim=input.aim;
  if(input.fire===true&&r.stage==='hunt'&&i===hunter&&now>=r.cool&&r.charges>0&&Array.isArray(aim)&&aim.length===2&&aim.every(Number.isFinite)){
   r.cool=now+480;r.charges--;r.pulse++;
   const q=r.players[i^1].p,dx=q[0]-p.p[0],dz=q[1]-p.p[1],d=Math.hypot(dx,dz),norm=Math.hypot(...aim);
   const hit=d<38&&norm>.2&&(d<1.1||(dx*aim[0]+dz*aim[1])/(d*norm)>1-Math.min(.13,.0007+1.1/(d*d)))&&clear(p.p,q,.08);
   if(hit)outcome(r,true,now);
   else if(!r.charges)outcome(r,false,now);
  }
 }
 return {state:view(r,i,now)};
}
