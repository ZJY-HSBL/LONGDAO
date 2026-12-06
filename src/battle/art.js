// Original procedural art: lamellar armour, conical helmet, sabre, horse and ink-toned landscape.
export function art(T,scene){
 const materials=new Map(),geos=new Map();
 function material(c){if(!materials.has(c))materials.set(c,new T.MeshStandardMaterial({color:c,roughness:.84,metalness:0}));return materials.get(c);}
 function obj(parent,geo,c,x,y,z,shadow=true){const m=new T.Mesh(geo,material(c));m.position.set(x,y,z);m.castShadow=shadow;m.receiveShadow=true;parent.add(m);return m;}
 function box(parent,w,h,d,x,y,z,c,shadow=true){const k='b'+[w,h,d];if(!geos.has(k))geos.set(k,new T.BoxGeometry(w,h,d));return obj(parent,geos.get(k),c,x,y,z,shadow);}
 function oval(parent,w,h,d,x,y,z,c){const k='sphere';if(!geos.has(k))geos.set(k,new T.SphereGeometry(1,10,7));const m=obj(parent,geos.get(k),c,x,y,z);m.scale.set(w,h,d);return m;}
 function tube(parent,r1,r2,h,x,y,z,c,n=8){const k='t'+[r1,r2,h,n];if(!geos.has(k))geos.set(k,new T.CylinderGeometry(r1,r2,h,n));return obj(parent,geos.get(k),c,x,y,z);}
 function group(p,x=0,y=0,z=0){const g=new T.Group();g.position.set(x,y,z);p.add(g);return g;}
 scene.background=new T.Color(0xa8b5ab);scene.fog=new T.FogExp2(0xa8b5ab,.011);
 const hemi=new T.HemisphereLight(0xe5e8d9,0x544e3d,2.05);scene.add(hemi);
 const sun=new T.DirectionalLight(0xffd7a0,2.7);sun.position.set(-36,42,15);sun.castShadow=true;sun.shadow.mapSize.set(1536,1536);Object.assign(sun.shadow.camera,{left:-52,right:52,top:52,bottom:-52,near:1,far:150});sun.shadow.bias=-.00035;sun.shadow.normalBias=.03;scene.add(sun);
 let seed=914;const rnd=()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296;};
 const canvas=document.createElement('canvas');canvas.width=canvas.height=256;const ctx=canvas.getContext('2d');ctx.fillStyle='#8b8763';ctx.fillRect(0,0,256,256);for(let i=0;i<24000;i++){ctx.fillStyle=['#656c4b33','#c9b68a44','#4c594033','#b4ad7b55'][i%4];ctx.fillRect(rnd()*256,rnd()*256,1+rnd()*4,1+rnd()*2);}
 const tex=new T.CanvasTexture(canvas);tex.colorSpace=T.SRGBColorSpace;tex.wrapS=tex.wrapT=T.RepeatWrapping;tex.repeat.set(23,23);tex.anisotropy=4;
 const ground=new T.Mesh(new T.PlaneGeometry(210,210),new T.MeshStandardMaterial({map:tex,roughness:1}));ground.rotation.x=-Math.PI/2;ground.receiveShadow=true;scene.add(ground);
 // Worn road and dark grass clumps, instanced for performance.
 box(scene,9,.025,96,0,.012,0,0x9e9272,false);
 const grassGeo=new T.ConeGeometry(.12,.55,3),grassMat=material(0x626b47),grass=new T.InstancedMesh(grassGeo,grassMat,2400),dummy=new T.Object3D();
 for(let i=0;i<2400;i++){let x=(rnd()-.5)*115,z=(rnd()-.5)*115;if(Math.abs(x)<5)x+=x<0?-6:6;dummy.position.set(x,.18,z);dummy.rotation.set(0,rnd()*6.28,(rnd()-.5)*.4);dummy.scale.set(.7+rnd(),.45+rnd(),.7+rnd());dummy.updateMatrix();grass.setMatrixAt(i,dummy.matrix);}grass.receiveShadow=true;scene.add(grass);
 for(let i=0;i<30;i++){const a=i/30*Math.PI*2,r=86+rnd()*60,h=17+rnd()*38;const m=oval(scene,20+rnd()*22,h,19+rnd()*18,Math.sin(a)*r,h*.12-7,Math.cos(a)*r,[0x778d84,0x667c73,0x8b9a8d][i%3]);m.castShadow=false;}
 // Trees at the outskirts, layered broadleaf crowns rather than cone forests.
 for(let i=0;i<42;i++){const side=i%2?1:-1,x=side*(51+rnd()*27),z=(rnd()-.5)*135,h=3+rnd()*3;tube(scene,.16,.33,h,x,h/2,z,0x65543d);for(let j=0;j<4;j++)oval(scene,1.6+rnd(),1.3+rnd(),1.5+rnd(),x+(rnd()-.5)*2,h+(rnd()-.1)*2,z+(rnd()-.5)*2,[0x54664d,0x697850,0x7a8258][j%3]);}
 function banner(x,z,color){const g=group(scene,x,0,z);tube(g,.055,.09,4.4,0,2.2,0,0x574534);box(g,1.8,.08,.09,.55,4.05,0,0xb09b70);const flag=new T.Mesh(new T.PlaneGeometry(1.55,2.35,8,10),new T.MeshStandardMaterial({color,side:T.DoubleSide,roughness:1}));flag.position.set(.72,2.83,0);g.add(flag);box(g,.06,2.15,.06,.05,2.8,0,0xc5ae78);return flag;}
 const flags=[banner(-8,28,0x8b342d),banner(8,28,0x8b342d),banner(-12,-35,0x403d35),banner(12,-35,0x403d35)];
 for(const side of [-1,1]){for(let i=0;i<6;i++){const x=side*(19+i*4.5),z=-48;const g=group(scene,x,0,z);box(g,4,.8,1.1,0,.4,0,0x8a8471);for(let j=0;j<7;j++)tube(g,.08,.12,2.1,-1.8+j*.6,1.35,0,0x715d43);box(g,4,.12,.18,0,1.65,0,0x554936);}}
 function tower(x,z){const g=group(scene,x,0,z);for(const dx of [-1.6,1.6])for(const dz of [-1.6,1.6])box(g,.26,5.6,.26,dx,2.8,dz,0x5e4934);box(g,3.8,.25,3.8,0,3.4,0,0x8a7551);box(g,3.8,.85,3.8,0,4,0,0x9a8662);const roof=tube(g,0,3.25,1.5,0,5.5,0,0x374c49,4);roof.rotation.y=Math.PI/4;box(g,4.8,.16,4.8,0,4.82,0,0x394b47);}
 tower(-13,-48);tower(13,-48);
 function fighter(team){const root=group(scene),body=group(root),cloth=team==='enemy'?0x74604b:team==='player'?0x702c28:0x46645b,iron=team==='enemy'?0x59534a:0x3e4b48,skin=0xb8916c,leather=0x47392e;
 oval(body,.31,.44,.23,0,1.21,0,cloth);oval(body,.35,.33,.255,0,1.3,0,iron);
 for(let row=0;row<5;row++)for(let col=0;col<6;col++){const x=(col-2.5)*.108;box(body,.094,.095,.045,x,1.12+row*.095,.225-Math.abs(x)*.24,iron);}
 box(body,.63,.11,.46,0,.91,0,0xa68b54);for(const side of [-1,1]){const plate=box(body,.27,.38,.3,side*.22,.73,0,iron);plate.rotation.z=side*.16;oval(body,.22,.13,.25,side*.36,1.51,0,iron);}
 oval(body,.19,.24,.18,0,1.76,0,skin);tube(body,.035,.25,.28,0,1.95,0,iron,12);tube(body,.23,.24,.05,0,1.81,0,0x716d56,12);oval(body,.09,.055,.038,0,1.72,.171,skin);for(const side of [-1,1]){const flap=box(body,.06,.21,.18,side*.19,1.72,-.02,iron);flap.rotation.z=side*.12;}
 const legs=[],arms=[];for(const side of [-1,1]){const l=group(body,side*.17,.83,0);tube(l,.11,.13,.43,0,-.23,0,cloth);tube(l,.09,.105,.34,0,-.57,0,leather);oval(l,.115,.09,.2,0,-.73,.07,leather);legs.push(l);const arm=group(body,side*.37,1.47,0);tube(arm,.11,.14,.35,0,-.17,0,cloth);tube(arm,.085,.1,.31,0,-.47,0,iron);oval(arm,.09,.10,.09,0,-.66,0,skin);arms.push(arm);}
 const weapon=group(arms[1],0,-.64,.03);weapon.rotation.x=-Math.PI*.48;tube(weapon,.045,.045,.24,0,.04,0,leather);box(weapon,.23,.065,.07,0,.18,0,0xc1a36c);const blade=box(weapon,.078,.83,.035,0,.63,0,0xb9c0b6);blade.rotation.z=-.08;const tip=tube(weapon,0,.047,.14,.034,1.08,0,0xdce0d3,4);
 const shield=group(arms[0],0,-.34,.19);const disk=tube(shield,.28,.31,.10,0,0,0,team==='enemy'?0x806b4e:0x754335,12);disk.rotation.x=Math.PI/2;const boss=oval(shield,.10,.10,.075,0,0,.07,0xa4936c);
 const ring=new T.Mesh(new T.RingGeometry(.45,.50,28),new T.MeshBasicMaterial({color:team==='enemy'?0xb94b39:team==='player'?0xe4c781:0x75a69a,side:T.DoubleSide,transparent:true,opacity:.65}));ring.rotation.x=-Math.PI/2;ring.position.y=.026;root.add(ring);
 return {root,body,legs,arms,ring,shield,weapon};
 }
 function horse(){const root=group(scene),body=group(root),coat=0x65513b,mane=0x302a24;oval(body,.44,.55,1.03,0,1.25,0,coat);oval(body,.42,.58,.53,0,1.24,-.57,coat);const neck=oval(body,.29,.66,.35,0,1.79,.66,coat);neck.rotation.x=.43;const head=oval(body,.24,.27,.49,0,2.12,1.0,coat);head.rotation.x=-.28;oval(body,.22,.17,.26,0,1.99,1.32,0x493b32);for(const s of [-1,1]){const e=tube(body,0,.09,.29,s*.13,2.41,.85,coat);e.rotation.z=-s*.18;oval(body,.028,.035,.035,s*.21,2.18,1.12,0x211b17);}oval(body,.15,.46,.37,0,1.94,.37,mane);oval(body,.51,.15,.61,0,1.72,-.05,0x7b3028);oval(body,.39,.10,.43,0,1.83,-.03,0x47362a);const tail=oval(body,.12,.50,.14,0,.99,-1.05,mane);tail.rotation.x=-.5;
 const legs=[];for(const s of [-1,1])for(const z of [-.63,.62]){const l=group(body,s*.28,1.14,z);tube(l,.13,.09,.53,0,-.25,0,coat);tube(l,.08,.065,.50,0,-.70,0,0x4b3c32);box(l,.16,.17,.23,0,-.99,.03,0x302a24);legs.push(l);}return {root,body,legs,tail};}
 return {fighter,horse,flags};
}
