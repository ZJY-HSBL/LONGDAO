function clamp(n,a,b){return Math.max(a,Math.min(b,n));}

function direction(forward,right,yaw){const len=Math.hypot(forward,right);if(!len)return {x:0,z:0};const f=forward/Math.max(len,1),r=right/Math.max(len,1);return {x:-Math.sin(yaw)*f+Math.cos(yaw)*r,z:-Math.cos(yaw)*f-Math.sin(yaw)*r};}

function blocked(x,z,boxes,r=.42,limit=43){if(Math.abs(x)>limit-r||Math.abs(z)>limit-r)return true;return boxes.some(b=>{const px=clamp(x,b.minX,b.maxX),pz=clamp(z,b.minZ,b.maxZ);return (x-px)**2+(z-pz)**2<r*r;});}

function move(pos,dir,speed,dt,boxes,r=.42,limit=43){let x=pos.x,z=pos.z;const delta=clamp(dt,0,.1),steps=Math.max(1,Math.ceil(Math.hypot(dir.x,dir.z)*speed*delta/.15)),dx=dir.x*speed*delta/steps,dz=dir.z*speed*delta/steps;for(let i=0;i<steps;i++){if(!blocked(x+dx,z,boxes,r,limit))x+=dx;if(!blocked(x,z+dz,boxes,r,limit))z+=dz;}return {x,z};}

function nearest(pos,places){let best=null,dist=Infinity;for(const p of places){const d=Math.hypot(pos.x-p.x,pos.z-p.z);if(d<=p.r&&d<dist){best=p;dist=d;}}return best;}

function turn(current,target,dt){const diff=Math.atan2(Math.sin(target-current),Math.cos(target-current));return current+diff*(1-Math.exp(-12*clamp(dt,0,.1)));}
export {clamp,direction,blocked,move,nearest,turn};
