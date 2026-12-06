import * as T from '../../vendor/three.module.js';
import {art} from './art.js';
import {createBattle,step,attack,mount,command,settle,purchase,freshProfile,profileValid,alive,clamp} from './sim.js';
const $=id=>document.getElementById(id),key='longdao.battle.profile.v1';
let profile=freshProfile();try{const p=JSON.parse(localStorage.getItem(key));if(profileValid(p))profile=p;}catch{}
function save(){try{localStorage.setItem(key,JSON.stringify(profile));}catch{}}
function refreshMenu(){$('gold').textContent=profile.gold;$('troops').textContent=profile.troops;$('blade').textContent=profile.blade;$('round').textContent=String(profile.round).padStart(2,'0');$('hire').disabled=profile.gold<45||profile.troops>=12;$('forge').disabled=profile.gold<60||profile.blade>=5;}
function shop(type){if(purchase(profile,type)){save();refreshMenu();$('shopMessage').textContent=type==='troop'?'一名乡勇加入部曲。':'兵刃伤害提高。';}}
function boot(){
 const scene=new T.Scene(),camera=new T.PerspectiveCamera(55,1,.1,260),renderer=new T.WebGLRenderer({antialias:true,powerPreference:'high-performance'});
 renderer.setPixelRatio(Math.min(devicePixelRatio,1.5));renderer.shadowMap.enabled=true;renderer.shadowMap.type=T.PCFSoftShadowMap;renderer.outputColorSpace=T.SRGBColorSpace;renderer.toneMapping=T.ACESFilmicToneMapping;renderer.toneMappingExposure=1.03;$('viewport').append(renderer.domElement);
 const A=art(T,scene),models=new Map(),horse=A.horse();let b=createBattle(profile),mode='menu',yaw=0,pitch=.24,last=performance.now(),time=0,msgEnd=0,drag=null;
 const keys=new Set(),touches=new Map(),down=c=>keys.has(c)||[...touches.values()].includes(c);
 function rebuild(){for(const m of models.values())scene.remove(m.root);models.clear();for(const a of [b.p,...b.allies,...b.enemies])models.set(a.id,A.fighter(a.team));horse.root.visible=false;}
 function sync(dt){for(const a of [b.p,...b.allies,...b.enemies]){const m=models.get(a.id);m.root.position.set(a.x,0,a.z);m.root.rotation.y=a.yaw;m.root.visible=alive(a);m.body.position.y=a===b.p&&a.mounted?1.13:0;m.ring.visible=a.team!=='player';const s=mode==='battle'?Math.sin(a.walk*5.5)*.47:0;for(let i=0;i<2;i++){m.legs[i].rotation.x=a===b.p&&a.mounted?-.72:s*(i?1:-1);m.legs[i].rotation.z=a===b.p&&a.mounted?(i?-.27:.27):0;m.arms[i].rotation.x=-s*(i?1:-1)*.7;m.arms[i].rotation.z=0;}
  if(a.swing>0){const u=1-a.swing/(a===b.p?.55:.65);m.arms[1].rotation.x=-.75-Math.sin(u*Math.PI)*1.65;m.arms[1].rotation.z=-.3-Math.sin(u*Math.PI)*1.18;}if(a.guard){m.arms[0].rotation.x=-1.35;m.arms[0].rotation.z=.45;}
  m.body.rotation.z=a.hit>0?.065*Math.sin(a.hit*30):0;
 }
 horse.root.visible=b.p.mounted&&alive(b.p);horse.root.position.set(b.p.x,0,b.p.z);horse.root.rotation.y=b.p.yaw;for(let i=0;i<horse.legs.length;i++)horse.legs[i].rotation.x=Math.sin(b.p.walk*3.5+i*Math.PI/2)*Math.min(.55,Math.abs(b.p.speed)*.075);
 for(const flag of A.flags){const attr=flag.geometry.attributes.position;for(let i=0;i<attr.count;i++)attr.setZ(i,Math.sin(attr.getX(i)*3+attr.getY(i)*.5+time*2.1)*.13*(attr.getX(i)+.78));attr.needsUpdate=true;}
 }
 function start(){b=createBattle(profile);rebuild();mode='battle';yaw=0;pitch=.26;keys.clear();touches.clear();$('menu').hidden=true;$('result').hidden=true;$('hud').hidden=false;$('combatMessage').textContent='';$('start').blur();updateHUD();}
 function finish(){if(mode!=='battle')return;mode='result';const reward=settle(profile,b);save();$('hud').hidden=true;$('result').hidden=false;$('resultTitle').textContent=b.status==='victory'?'凯旋':'败退';$('resultDetail').textContent='斩获 '+b.kills+' 人 · 获得 '+reward+' 钱 · 剩余部曲 '+profile.troops+' 人';}
 function home(){mode='menu';b=createBattle(profile);rebuild();$('result').hidden=true;$('menu').hidden=false;$('shopMessage').textContent='';refreshMenu();}
 function order(c){if(mode==='battle')command(b,c);}
 function slash(){if(mode==='battle')attack(b);}
 function ride(){if(mode==='battle'&&mount(b)){$('combatMessage').textContent=b.p.mounted?'已上马':'已下马';msgEnd=performance.now()+1800;}}
 $('start').onclick=start;$('hire').onclick=()=>shop('troop');$('forge').onclick=()=>shop('blade');$('return').onclick=home;$('retreat').onclick=()=>{if(mode==='battle'&&confirm('撤退将结束战斗，确定？')){b.status='defeat';finish();}};$('slash').onclick=slash;$('ride').onclick=ride;
 for(const el of document.querySelectorAll('[data-order]'))el.onclick=()=>order(el.dataset.order);
 const activeKeys=['KeyW','KeyA','KeyS','KeyD','ArrowUp','ArrowDown','ArrowLeft','ArrowRight','ShiftLeft','ShiftRight','KeyQ','KeyF','KeyE','Digit1','Digit2','Digit3','Space'];
 window.addEventListener('keydown',e=>{if(mode!=='battle'||!activeKeys.includes(e.code))return;e.preventDefault();keys.add(e.code);if(e.repeat)return;if(e.code==='KeyF'||e.code==='Space')slash();if(e.code==='KeyE')ride();if(e.code==='Digit1')order('follow');if(e.code==='Digit2')order('hold');if(e.code==='Digit3')order('charge');});
 window.addEventListener('keyup',e=>keys.delete(e.code));window.addEventListener('blur',()=>{keys.clear();touches.clear();drag=null;});
 document.addEventListener('visibilitychange',()=>{if(document.hidden){keys.clear();touches.clear();drag=null;}});
 const canvas=renderer.domElement;canvas.addEventListener('contextmenu',e=>e.preventDefault());canvas.addEventListener('pointerdown',e=>{if(mode!=='battle')return;if(e.pointerType==='mouse'&&e.button===0){slash();return;}if(drag)return;drag={id:e.pointerId,x:e.clientX,y:e.clientY,mouse:e.pointerType==='mouse'};if(drag.mouse)keys.add('MouseGuard');canvas.setPointerCapture(e.pointerId);});canvas.addEventListener('pointermove',e=>{if(drag?.id!==e.pointerId)return;yaw-=(e.clientX-drag.x)*.006;pitch=clamp(pitch+(e.clientY-drag.y)*.004,.12,.65);drag.x=e.clientX;drag.y=e.clientY;});for(const ev of ['pointerup','pointercancel','lostpointercapture'])canvas.addEventListener(ev,e=>{if(drag?.id===e.pointerId){drag=null;keys.delete('MouseGuard');}});
 for(const el of document.querySelectorAll('[data-key]')){el.addEventListener('pointerdown',e=>{e.preventDefault();touches.set(e.pointerId,el.dataset.key);el.setPointerCapture(e.pointerId);});for(const ev of ['pointerup','pointercancel','lostpointercapture'])el.addEventListener(ev,e=>touches.delete(e.pointerId));}
 function resize(){const w=$('viewport').clientWidth,h=$('viewport').clientHeight;camera.aspect=w/Math.max(1,h);camera.updateProjectionMatrix();renderer.setSize(w,h,false);}window.addEventListener('resize',resize);resize();
 function updateHUD(){const a=b.allies.filter(alive).length,e=b.enemies.filter(alive).length;$('allies').textContent=a;$('enemies').textContent=e;$('balance').style.width=(100*(a+1)/(a+e+1))+'%';$('hp').style.width=b.p.hp+'%';$('stamina').style.width=b.p.stamina+'%';$('hpNum').textContent=Math.ceil(b.p.hp);$('stNum').textContent=Math.ceil(b.p.stamina);$('mounted').textContent=b.p.mounted?'骑战':'步战';$('kills').textContent='斩获 '+b.kills;for(const el of document.querySelectorAll('[data-order]'))el.classList.toggle('active',el.dataset.order===b.command);}
 function frame(now){const dt=Math.min(.05,Math.max(.001,(now-last)/1000));last=now;time+=dt;
 if(mode==='battle'){const f=Number(down('KeyW')||down('ArrowUp'))-Number(down('KeyS')||down('ArrowDown')),r=Number(down('KeyD')||down('ArrowRight'))-Number(down('KeyA')||down('ArrowLeft'));if(b.p.mounted&&r)yaw-=r*dt*1.55;step(b,{forward:f,right:b.p.mounted?0:r,yaw:yaw+Math.PI,sprint:down('ShiftLeft')||down('ShiftRight'),guard:down('KeyQ')||down('MouseGuard')},dt);if(b.events.length){const event=b.events.find(e=>e.target==='player')||b.events.find(e=>e.target.startsWith('e'));if(event){$('combatMessage').textContent=(event.target==='player'?'受击 ':event.type==='block'?'格挡 ':'命中 ')+event.damage;msgEnd=now+700;}}if(now>msgEnd)$('combatMessage').textContent='';updateHUD();if(b.status!=='fighting')finish();}
 sync(dt);
 if(mode==='menu'){camera.position.set(15+Math.sin(time*.08)*3,5.6,32);camera.lookAt(1,1.45,2);}else{const radius=b.p.mounted?7.9:5.8,targetY=b.p.mounted?2.55:1.55;camera.position.set(b.p.x+Math.sin(yaw)*radius*Math.cos(pitch),targetY+Math.sin(pitch)*radius,b.p.z+Math.cos(yaw)*radius*Math.cos(pitch));camera.lookAt(b.p.x,targetY,b.p.z);}
 renderer.render(scene,camera);requestAnimationFrame(frame);}
 canvas.addEventListener('webglcontextlost',e=>{e.preventDefault();$('loading').hidden=false;$('loadText').textContent='图形上下文丢失，请刷新页面。';});
 rebuild();refreshMenu();sync(0);camera.position.set(15,5.6,32);camera.lookAt(1,1.45,2);renderer.render(scene,camera);$('loading').hidden=true;document.documentElement.dataset.ready='true';requestAnimationFrame(frame);
}
try{boot();}catch(e){console.error(e);$('loadText').textContent='场景载入失败：请检查 WebGL 支持。';}
