const alphabet='23456789ABCDEFGHJKLMNPQRSTUVWXYZ',rooms=new Map(),ttl=45*60_000;
const token=()=>Array.from(crypto.getRandomValues(new Uint8Array(24)),n=>n.toString(16).padStart(2,'0')).join('');
const randomInt=(start,end)=>{if(end===undefined){end=start;start=0;}const range=end-start,limit=Math.floor(0x100000000/range)*range,a=new Uint32Array(1);do crypto.getRandomValues(a);while(a[0]>=limit);return start+a[0]%range;};
const side=(i)=>i===0?-1:1;
const spawn=(i)=>[side(i)*5,5];
const station=(i)=>[side(i)*8.6,-4.6];
const lever=(i)=>[side(i)*4,-11];
const exit=(i)=>[side(i)*1.2,-16.1];
const dist=(a,b)=>Math.hypot(a[0]-b[0],a[1]-b[1]);
const path=(x,z,p,phase)=>{
 if(z> -6.8 && z<6.9 && x*side(p)>.45 && Math.abs(x)<9.5) return true;
 if(phase<2 || z> -6.55) return false;
 return (Math.abs(x)<9.5&&z> -15.4)||(phase>=3&&Math.abs(x)<2.55&&z> -17);
};
const eq=(a,b)=>{if(typeof a!=='string'||a.length!==b.length)return false;let mismatch=0;for(let i=0;i<b.length;i++)mismatch|=a.charCodeAt(i)^b.charCodeAt(i);return mismatch===0;};
const fail=(message,status=400)=>({status,message});
const punch=(r)=>{r.t=Date.now();r.rev++};
const add=(r,i,type,text)=>{r.log.push({i,type,text});if(r.log.length>18)r.log.shift();punch(r)};
export function clearExpired(now=Date.now()){for(const [k,v] of rooms) if(now-v.t>ttl)rooms.delete(k);}
const role=(i)=>({token:token(),pos:spawn(i),last:Date.now(),move:Date.now(),lastUse:0,lastSend:0});
function publicState(r,i){
 const now=Date.now(), other=r.players[1-i];
 return {room:r.code,role:i,phase:r.phase,rev:r.rev,peer:!!other&&now-other.last<15_000,peerPos:other?.pos??null,pos:r.players[i].pos,clues:r.phase?r.clues[i]:null,ready:r.ready,lever:r.lever.map(t=>Math.max(0,5500-(now-t))),escaped:r.escaped,log:r.log};
}
export function operate(action, input={}, store=rooms){
 const now=Date.now();if(store===rooms)clearExpired(now);
 if(action==='create'){
  if(store.size>=1500) return fail('Servidor cheio. Tente mais tarde.',503);
  let code;do{code=Array.from({length:7},()=>alphabet[randomInt(alphabet.length)]).join('')}while(store.has(code));
  const r={code,t:now,rev:0,phase:0,players:[role(0),null],clues:[[randomInt(2,10),randomInt(2,10)],[randomInt(2,10),randomInt(2,10)]],ready:[false,false],lever:[0,0],escaped:[false,false],log:[]};store.set(code,r);
  return {token:r.players[0].token,state:publicState(r,0)};
 }
 const code=typeof input.room==='string'?input.room.trim().toUpperCase():'';
 const r=store.get(code);
 if(!r) return fail('Sala não encontrada ou expirada.',404);
 if(action==='join'){
  if(r.players[1])return fail('Esta sala já tem dois agentes.',409);
  r.players[1]=role(1);r.phase=1;add(r,1,'system','Canal aberto. Os dois agentes estão no Arquivo.');
  return {token:r.players[1].token,state:publicState(r,1)};
 }
 const i=r.players.findIndex(p=>p&&eq(input.token,p.token));
 if(i<0)return fail('Sessão inválida.',403);
 const p=r.players[i];p.last=now;r.t=now;
 if(action==='tick'){
  if(Array.isArray(input.pos)&&input.pos.length===2&&input.pos.every(Number.isFinite)){
   const dest=input.pos, dt=Math.min(1500, now-p.move);
   if(r.phase>0&&r.phase<4&&dist(dest,p.pos)<=1.15+dt*.004&&path(dest[0],dest[1],i,r.phase))p.pos=dest;
   p.move=now;
  }
  return {state:publicState(r,i)};
 }
 if(r.phase<1||r.phase>=4)return fail('Ação indisponível nesta etapa.',409);
 if(action==='radio'){
  if(now-p.lastSend<1300)return fail('Aguarde um instante.',429);
  const entry=Number(input.entry);
  const text=['Encontrei os números: '+r.clues[i].join(' e ')+'.','Estou no painel.','Prepare-se para acionar a alavanca!','Estou indo para a saída.'][entry];
  if(!text)return fail('Mensagem inválida.');
  p.lastSend=now;add(r,i,'radio',text);
 }else if(action==='use'){
  if(now-p.lastUse<450)return fail('Aguarde um instante.',429);
  p.lastUse=now;
  if(r.phase===1&&input.target==='terminal'){
   if(dist(p.pos,station(i))>2.1)return fail('Aproxime-se do terminal.');
   const own=r.clues[i], peer=r.clues[1-i];
   const wanted=[own[0],peer[0],own[1],peer[1]].join('');
   if(input.answer!==wanted)return fail('Código incorreto. Intercale o seu par com o da outra sala.');
   if(!r.ready[i]){r.ready[i]=true;add(r,i,'system','Terminal '+(i===0?'A':'B')+' autenticado.');}
   if(r.ready.every(Boolean)){r.phase=2;add(r,i,'system','Portas abertas. Acionem as duas alavancas quase ao mesmo tempo.');}
  }else if(r.phase===2&&input.target==='lever'){
   if(dist(p.pos,lever(i))>2.1)return fail('Aproxime-se da sua alavanca.');
   r.lever[i]=now;add(r,i,'system','Alavanca '+(i===0?'A':'B')+' acionada.');
   if(r.lever.every(t=>now-t<5500)){r.phase=3;add(r,i,'system','Saída destravada. Os dois precisam chegar ao elevador.');}
  }else if(r.phase===3&&input.target==='escape'){
   if(dist(p.pos,exit(i))>2.4)return fail('Entre no elevador.');
   if(!r.escaped[i]){r.escaped[i]=true;add(r,i,'system','Agente '+(i===0?'A':'B')+' embarcou.');}
   if(r.escaped.every(Boolean)){r.phase=4;add(r,i,'system','Missão concluída. Nenhum agente ficou para trás.');}
  }else return fail('Este mecanismo ainda não está disponível.');
 }else return fail('Ação desconhecida.',404);
 return {state:publicState(r,i)};
}
