import {randomBytes,randomInt,timingSafeEqual} from 'node:crypto';

const rooms=new Map(), alphabet='23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
export const rules=Object.freeze({pads:12,rounds:4,hide:6000,hunt:22000,break:4500,charges:4});
const CUES=['SETOR ESQUERDO','SETOR DIREITO'];
const err=(message,status=400)=>({message,status});
const player=now=>({token:randomBytes(24).toString('hex'),seen:now});
const auth=(token,p)=>typeof token==='string'&&/^[0-9a-f]{48}$/.test(token)&&p&&timingSafeEqual(Buffer.from(token,'hex'),Buffer.from(p.token,'hex'));
const start=(r,now)=>{
 Object.assign(r,{stage:'hide',end:now+rules.hide,pad:randomInt(rules.pads),moveAt:0,shotAt:0,charges:rules.charges,shots:[],last:null});
};
function result(r,found,at){
 const hunter=r.round%2,hider=1-hunter,points=found?75+Math.min(25,Math.ceil((r.end-at)/1000)):60;
 r.scores[found?hunter:hider]+=points;
 r.last={found,pad:r.pad,points,scorer:found?hunter:hider};
 r.stage='break';r.end=at+rules.break;
}
function advance(r,now){
 while(r.end&&r.end<=now){
  if(r.stage==='hide'){ r.stage='hunt';r.end+=rules.hunt; }
  else if(r.stage==='hunt')result(r,false,r.end);
  else if(r.stage==='break'){
   if(r.round+1===rules.rounds){r.stage='done';r.end=0;}
   else {const t=r.end;r.round++;start(r,t);}
  }
 }
}
function show(r,i,now){
 const hunter=r.round%2,isHunter=i===hunter,ms=Math.max(0,r.end-now), revealed=r.stage==='break'||r.stage==='done';
 const quadrant=r.pad%4>=2?1:0;
 return {room:r.code,you:i,stage:r.stage,round:r.round+1,rounds:rules.rounds,hunter,ms,charges:r.charges,scores:r.scores,
  pad:!isHunter||revealed?r.pad:null,shots:r.shots,last:r.last,rematch:r.rematch,peer:!!r.players[1-i]&&now-r.players[1-i].seen<12000,
  moveMs:Math.max(0,r.moveAt-now),cue:isHunter&&r.stage==='hunt'&&ms<=10000?CUES[quadrant]:null};
}
export function duel(action,input={}, store=rooms, now=Date.now()){
 if(store===rooms)for(const [k,v] of rooms)if(now-v.seen>30*60_000)rooms.delete(k);
 if(action==='create'){
  if(store.size>=1000)return err('Arena lotada. Tente em instantes.',503);
  let code;do{code=Array.from({length:7},()=>alphabet[randomInt(alphabet.length)]).join('');}while(store.has(code));
  const r={code,seen:now,players:[player(now),null],round:0,stage:'waiting',end:0,pad:null,charges:rules.charges,scores:[0,0],rematch:[false,false],shots:[],last:null,moveAt:0};
  store.set(code,r);
  return {token:r.players[0].token,state:show(r,0,now)};
 }
 const r=store.get(typeof input.room==='string'?input.room.trim().toUpperCase():'');
 if(!r)return err('Arena não encontrada ou expirada.',404);
 if(action==='join'){
  if(r.players[1])return err('Esta arena já tem dois jogadores.',409);
  r.seen=now;r.players[1]=player(now);start(r,now);
  return {token:r.players[1].token,state:show(r,1,now)};
 }
 const i=r.players.findIndex(p=>auth(input.token,p));
 if(i===-1)return err('Sessão inválida.',403);
 r.players[i].seen=now;r.seen=now;advance(r,now);
 if(action==='tick')return {state:show(r,i,now)};
 if(action==='rematch'){
  if(r.stage!=='done')return err('A partida ainda não acabou.',409);
  r.rematch[i]=true;
  if(r.rematch.every(Boolean)){r.round=0;r.scores=[0,0];r.rematch=[false,false];start(r,now);}
  return {state:show(r,i,now)};
 }
 if(input.round!==r.round+1)return err('A rodada mudou.',409);
 const n=input.pad;
 if(!Number.isInteger(n)||n<0||n>=rules.pads)return err('Abrigo inválido.');
 if(action==='move'){
  if(i===r.round%2||!['hide','hunt'].includes(r.stage))return err('Você não pode se mover agora.',409);
  if(now<r.moveAt)return err('Aguarde para mudar de abrigo.',409);
  if(r.stage==='hunt'&&Math.abs(n%4-r.pad%4)+Math.abs(Math.floor(n/4)-Math.floor(r.pad/4))!==1)return err('Escolha um abrigo vizinho.');
  r.pad=n;r.moveAt=now+(r.stage==='hide'?240:2100);
 }else if(action==='shoot'){
  if(i!==r.round%2||r.stage!=='hunt'||r.charges<=0||now<r.shotAt)return err('Pulso indisponível agora.',409);
  r.shotAt=now+650;r.charges--;r.shots.push(n);
  if(n===r.pad)result(r,true,now);
  else if(r.charges===0)result(r,false,now);
 }else return err('Ação desconhecida.',404);
 return {state:show(r,i,now)};
}
