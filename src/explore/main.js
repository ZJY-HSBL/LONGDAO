import {LIMIT,SPAWN,BOXES,PLACES} from './village.js';
import {direction,move,nearest,turn,clamp} from './controller.js';
import {buildScene,makePlayer} from './scene.js';
const $=id=>document.getElementById(id);
async function boot(){
 const local=new URLSearchParams(location.search).has('local');
 const T=await import(local?'../../node_modules/three/build/three.module.js':'https://cdn.jsdelivr.net/npm/three@0.160.1/build/three.module.js');
 const scene=new T.Scene(),camera=new T.PerspectiveCamera(60,1,.1,180);
 const renderer=new T.WebGLRenderer({antialias:true,powerPreference:'high-performance'});renderer.setPixelRatio(Math.min(devicePixelRatio,1.75));renderer.shadowMap.enabled=true;renderer.shadowMap.type=T.PCFSoftShadowMap;renderer.outputColorSpace=T.SRGBColorSpace;renderer.toneMapping=T.ACESFilmicToneMapping;renderer.toneMappingExposure=1.05;$('viewport').append(renderer.domElement);
 const helpers=buildScene(T,scene),player=makePlayer(T,scene,helpers);let pos={...SPAWN},yaw=0,pitch=.32,phase=0,active=null,messageUntil=0;
 const pressed=new Set(),touch=new Map();let dragging=null;const keys=['KeyW','KeyA','KeyS','KeyD','ArrowUp','ArrowLeft','ArrowDown','ArrowRight','ShiftLeft','ShiftRight'];
 const down=(...codes)=>codes.some(c=>pressed.has(c)||[...touch.values()].includes(c));
 const interact=()=>{const p=nearest(pos,PLACES);$('message').textContent=p?p.text:'靠近金色标记后交互。';messageUntil=performance.now()+4200;};
 function reset(){pos={...SPAWN};yaw=0;pitch=.32;phase=0;player.root.rotation.y=Math.PI;pressed.clear();touch.clear();$('message').textContent='';}
 window.addEventListener('keydown',e=>{if(e.target instanceof HTMLButtonElement||e.target instanceof HTMLAnchorElement)return;if(keys.includes(e.code)){e.preventDefault();pressed.add(e.code);}if(e.code==='KeyE'&&!e.repeat)interact();});
 window.addEventListener('keyup',e=>pressed.delete(e.code));const clear=()=>{pressed.clear();touch.clear();dragging=null;};window.addEventListener('blur',clear);document.addEventListener('visibilitychange',()=>{if(document.hidden)clear();});
 const canvas=renderer.domElement;canvas.addEventListener('pointerdown',e=>{if(e.button!==0||dragging)return;document.activeElement?.blur();dragging={id:e.pointerId,x:e.clientX,y:e.clientY};canvas.setPointerCapture(e.pointerId);});canvas.addEventListener('pointermove',e=>{if(dragging?.id!==e.pointerId)return;yaw-= (e.clientX-dragging.x)*.006;pitch=clamp(pitch+(e.clientY-dragging.y)*.004,.12,.85);dragging.x=e.clientX;dragging.y=e.clientY;});for(const ev of ['pointerup','pointercancel','lostpointercapture'])canvas.addEventListener(ev,e=>{if(dragging?.id===e.pointerId)dragging=null;});
 for(const b of document.querySelectorAll('[data-move]')){b.addEventListener('pointerdown',e=>{e.preventDefault();touch.set(e.pointerId,b.dataset.move);b.setPointerCapture(e.pointerId);});for(const ev of ['pointerup','pointercancel','lostpointercapture'])b.addEventListener(ev,e=>touch.delete(e.pointerId));}
 $('interact').onclick=interact;$('reset').onclick=()=>{reset();$('reset').blur();};
 function resize(){const w=$('viewport').clientWidth,h=$('viewport').clientHeight;camera.aspect=w/Math.max(h,1);camera.updateProjectionMatrix();renderer.setSize(w,h,false);}window.addEventListener('resize',resize);resize();
 const target=new T.Vector3(),offset=new T.Vector3(),ray=new T.Raycaster();
 function updateCamera(){target.set(pos.x,1.45,pos.z);const radius=5.8;offset.set(Math.sin(yaw)*Math.cos(pitch)*radius,Math.sin(pitch)*radius,Math.cos(yaw)*Math.cos(pitch)*radius);ray.set(target,offset.clone().normalize());ray.far=radius;const hits=ray.intersectObjects(helpers.solids,true);const length=hits.length?Math.max(.4,hits[0].distance-.27):radius;camera.position.copy(target).addScaledVector(offset.normalize(),length);camera.lookAt(target);}
 let last=performance.now();function frame(now){const dt=Math.min(Math.max((now-last)/1000,0),.05);last=now;
 const f=Number(down('KeyW','ArrowUp'))-Number(down('KeyS','ArrowDown')),r=Number(down('KeyD','ArrowRight'))-Number(down('KeyA','ArrowLeft'));const d=direction(f,r,yaw),speed=down('ShiftLeft','ShiftRight')?6.6:3.5,next=move(pos,d,speed,dt,BOXES,.42,LIMIT);const walked=Math.hypot(next.x-pos.x,next.z-pos.z);pos=next;
 player.root.position.set(pos.x,0,pos.z);if(walked>.00001){player.root.rotation.y=turn(player.root.rotation.y,Math.atan2(d.x,d.z),dt);phase+=walked*5.5;}for(const l of player.limbs){const swing=walked>.00001?Math.sin(phase)*.65*l.side:0;l.leg.rotation.x=swing;l.arm.rotation.x=-swing*.75;}
 active=nearest(pos,PLACES);$('prompt').textContent=active?'[E / 交互] '+active.name:'';for(const m of helpers.markers)m.mesh.material.opacity=m.place===active?1:.55;
 if(messageUntil&&now>=messageUntil){$('message').textContent='';messageUntil=0;}$('coordinates').textContent='位置 '+pos.x.toFixed(1)+' / '+pos.z.toFixed(1);
 updateCamera();renderer.render(scene,camera);requestAnimationFrame(frame);}
 canvas.addEventListener('webglcontextlost',e=>{e.preventDefault();$('loading').hidden=false;$('loadText').textContent='图形上下文丢失，请刷新页面。';});
 player.root.position.set(pos.x,0,pos.z);updateCamera();renderer.render(scene,camera);$('loading').hidden=true;document.documentElement.dataset.ready='true';requestAnimationFrame(frame);
}
boot().catch(e=>{console.error(e);$('loadText').textContent='三维场景载入失败。请检查 WebGL、网络，或按 README 使用本地 Three.js。';});
