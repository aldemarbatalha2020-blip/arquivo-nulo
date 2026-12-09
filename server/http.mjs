import {createServer} from 'node:http';
import {operate} from './rooms.mjs';
import {duel} from './duel.mjs';
import {arena as arena3d} from './arena.mjs';
const MAX=4096, limits=new Map();
const json=(res,status,data)=>{res.writeHead(status,{'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store','X-Content-Type-Options':'nosniff'});res.end(JSON.stringify(data));};
const server=createServer(async (req,res)=>{
 const path=(req.url||'/').split('?')[0];
 if(req.method==='GET'&&path==='/health')return json(res,200,{ok:true,protocol:1});
 if(req.method==='GET'&&path==='/duel/health')return json(res,200,{ok:true,protocol:1});
 if(req.method==='GET'&&path==='/arena3d/health')return json(res,200,{ok:true,protocol:1});
 const field=/^\/arena3d\/(create|join|tick)$/.exec(path);
 const arena=/^\/duel\/(create|join|tick|move|shoot|rematch)$/.exec(path);
 if(req.method!=='POST'||(!field&&!arena&&!/^\/v1\/(create|join|tick|radio|use)$/.test(path)))return json(res,404,{message:'Rota não encontrada.'});
 const key=req.socket.remoteAddress, now=Date.now(), create=/\/(create|join)$/.test(path);
 const window=Math.floor(now/60_000);
 if(limits.size>4000) for(const [k,x] of limits)if(x.window!==window)limits.delete(k);
 let row=limits.get(key);if(!row||row.window!==window){row={window,count:0,create:0};limits.set(key,row);}
 if(++row.count>650||(create&&++row.create>30))return json(res,429,{message:'Limite temporário. Tente novamente em instantes.'});
 try{
  let size=0;const parts=[];
  for await(const chunk of req){size+=chunk.length;if(size>MAX)return json(res,413,{message:'Pedido muito grande.'});parts.push(chunk);}
  const x=JSON.parse(Buffer.concat(parts).toString('utf8'));if(!x||Array.isArray(x)||typeof x!=='object')return json(res,400,{message:'Pedido inválido.'});
  const result=field?arena3d(field[1],x):arena?duel(arena[1],x):operate(path.slice(4),x);return json(res,result.status??200,result);
 }catch{return json(res,400,{message:'Pedido inválido.'});}
});
server.requestTimeout=5000;server.headersTimeout=5000;
server.listen(process.env.PORT||8787,'0.0.0.0',()=>console.log('Arquivo Nulo: servidor pronto'));
