// Deterministic skirmish simulation; rendering and input are separate.
export const BOUNDS=46;
export const clamp=(n,a,b)=>Math.max(a,Math.min(b,n));
export const dist=(a,b)=>Math.hypot(a.x-b.x,a.z-b.z);
export const angle=(a,b)=>Math.atan2(b.x-a.x,b.z-a.z);
export const wrap=a=>Math.atan2(Math.sin(a),Math.cos(a));
export const alive=a=>a.hp>0;
const make=(id,team,x,z)=>({id,team,x,z,yaw:team==='enemy'?0:Math.PI,hp:team==='player'?100:team==='ally'?64:52,maxHp:team==='player'?100:team==='ally'?64:52,stamina:100,cool:0,wind:0,swing:0,hit:0,guard:false,target:null,walk:0});
export function createBattle(profile={round:1,troops:4,blade:0}){
 const level=clamp(profile.round,1,20),p=make('player','player',0,17);
 p.mounted=false;p.speed=0;p.blade=profile.blade||0;
 const allies=Array.from({length:clamp(profile.troops,1,12)},(_,i)=>make('a'+i,'ally',(i%6-2.5)*2.5,22+Math.floor(i/6)*3));
 const enemies=Array.from({length:Math.min(22,6+level*2)},(_,i)=>make('e'+i,'enemy',(i%8-3.5)*3.1,-17-Math.floor(i/8)*4));
 return {p,allies,enemies,command:'follow',status:'fighting',time:0,kills:0,events:[],level};
}
export function profileValid(p){return !!p&&Number.isInteger(p.round)&&p.round>=1&&p.round<=20&&Number.isInteger(p.troops)&&p.troops>=1&&p.troops<=12&&Number.isInteger(p.blade)&&p.blade>=0&&p.blade<=5&&Number.isInteger(p.gold)&&p.gold>=0&&p.gold<=100000;}
export const freshProfile=()=>({round:1,troops:4,blade:0,gold:80});
export function purchase(p,type){if(type==='troop'&&p.gold>=45&&p.troops<12){p.gold-=45;p.troops++;return true;}if(type==='blade'&&p.gold>=60&&p.blade<5){p.gold-=60;p.blade++;return true;}return false;}
export function settle(p,b){if(b.status==='fighting'||b.settled)return null;b.settled=true;const won=b.status==='victory',reward=won?70+b.level*18+b.kills*5:15+b.kills*3;p.gold=Math.min(100000,p.gold+reward);p.troops=Math.max(1,b.allies.filter(alive).length);if(won)p.round=Math.min(20,p.round+1);return reward;}
export function attack(b){const p=b.p;if(b.status!=='fighting'||p.cool>0||p.stamina<14||p.guard)return false;p.stamina-=14;p.cool=.67;p.wind=.16;p.swing=.55;return true;}
export function mount(b){if(b.status!=='fighting'||!alive(b.p)||b.p.cool>0)return false;b.p.mounted=!b.p.mounted;b.p.speed=0;return true;}
export function command(b,c){if(['follow','hold','charge'].includes(c)){b.command=c;return true;}return false;}
function hurt(b,from,to,damage){if(!alive(to))return;const facing=Math.abs(wrap(angle(to,from)-to.yaw))<1.1;const blocked=to.guard&&facing&&to.stamina>=9;if(blocked){to.stamina-=9;damage=Math.ceil(damage*.18);}to.hp=Math.max(0,to.hp-damage);to.hit=.2;b.events.push({type:blocked?'block':'hit',target:to.id,damage,x:to.x,z:to.z});if(!alive(to)&&from===b.p)b.kills++;}
function strike(b,a,targets){const range=a===b.p?(a.mounted?3.2:2.35):1.85,arc=a===b.p?1.1:.82;
 const candidates=targets.filter(t=>alive(t)&&dist(a,t)<=range&&Math.abs(wrap(angle(a,t)-a.yaw))<=arc).sort((x,y)=>dist(a,x)-dist(a,y));
 const damage=a===b.p?24+a.blade*5+(a.mounted?Math.round(Math.abs(a.speed)*1.8):0):a.team==='ally'?17:13;
 for(const t of candidates.slice(0,a===b.p?2:1))hurt(b,a,t,damage);
}
function advance(a,dx,dz,speed,dt){a.x=clamp(a.x+dx*speed*dt,-BOUNDS,BOUNDS);a.z=clamp(a.z+dz*speed*dt,-BOUNDS,BOUNDS);a.walk+=Math.hypot(dx,dz)*speed*dt;}
function closest(a,targets){return targets.filter(alive).sort((x,y)=>dist(a,x)-dist(a,y))[0];}
function steer(a,target,speed,dt,stop=1.4){const d=dist(a,target);if(d<.001)return;a.yaw=angle(a,target);if(d>stop)advance(a,(target.x-a.x)/d,(target.z-a.z)/d,Math.min(speed,(d-stop)/dt),dt);}
export function step(b,input={},dt=1/60){
 if(b.status!=='fighting')return;b.events=[];dt=clamp(dt,.001,.05);b.time+=dt;
 const p=b.p,all=[p,...b.allies,...b.enemies];
 for(const a of all){a.cool=Math.max(0,a.cool-dt);a.swing=Math.max(0,a.swing-dt);a.hit=Math.max(0,a.hit-dt);a.stamina=Math.min(100,a.stamina+dt*(a.guard?5:19));}
 p.guard=!!input.guard&&p.wind<=0&&p.swing<.18&&p.stamina>0;
 if(Number.isFinite(input.yaw))p.yaw=input.yaw;
 const f=clamp(input.forward||0,-1,1),r=clamp(input.right||0,-1,1),yaw=p.yaw;
 if(p.mounted){const desired=f*(f<0?3:input.sprint?11:7);p.speed+=(desired-p.speed)*Math.min(1,dt*2.7);advance(p,Math.sin(yaw),Math.cos(yaw),p.speed,dt);if(r)advance(p,-Math.cos(yaw)*r,Math.sin(yaw)*r,1.5,dt);}
 else {const len=Math.max(1,Math.hypot(f,r)),speed=p.guard?2.2:input.sprint&&p.stamina>3?6:3.8;p.speed=speed*Math.hypot(f,r);if(input.sprint&&f)p.stamina=Math.max(0,p.stamina-dt*15);advance(p,(Math.sin(yaw)*f-Math.cos(yaw)*r)/len,(Math.cos(yaw)*f+Math.sin(yaw)*r)/len,speed,dt);}
 if(p.wind>0){p.wind-=dt;if(p.wind<=0)strike(b,p,b.enemies);}
 for(const a of [...b.allies,...b.enemies]){
  if(!alive(a))continue;
  const hostile=a.team==='enemy',targets=hostile?[p,...b.allies]:b.enemies,t=closest(a,targets);
  if(a.wind>0){a.wind-=dt;if(a.wind<=0)strike(b,a,targets);continue;}
  if(!t)continue;
  const d=dist(a,t),idx=b.allies.indexOf(a);
  if(!hostile&&b.command==='follow'&&d>2.8){const off=(idx%6-2.5)*1.8,behind=4+Math.floor(idx/6)*2;steer(a,{x:p.x-Math.sin(p.yaw)*behind+Math.cos(p.yaw)*off,z:p.z-Math.cos(p.yaw)*behind-Math.sin(p.yaw)*off},4.2,dt,1.3);}
  else if(!hostile&&b.command==='hold'&&d>2.6){}
  else {steer(a,t,hostile?2.45:3.2,dt,1.45);if(d<1.95&&a.cool<=0){a.cool=hostile?1.18:1.02;a.wind=.34;a.swing=.65;}}
 }
 // Soft separation prevents units occupying the same point.
 const active=all.filter(alive);for(let i=0;i<active.length;i++)for(let j=i+1;j<active.length;j++){const a=active[i],c=active[j],dx=c.x-a.x,dz=c.z-a.z,d=Math.hypot(dx,dz);if(d<.88){const nx=d>.0001?dx/d:1,nz=d>.0001?dz/d:0,push=(.88-d)*.5;advance(a,-nx,-nz,push,1);advance(c,nx,nz,push,1);}}
 if(!alive(p))b.status='defeat';else if(!b.enemies.some(alive))b.status='victory';
}
