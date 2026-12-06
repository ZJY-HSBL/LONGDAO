import {BUILDINGS,PLACES} from './village.js';
export function buildScene(T,scene){
  scene.background=new T.Color(0xb8c6c3);scene.fog=new T.FogExp2(0xb8c6c3,.012);
  scene.add(new T.HemisphereLight(0xe9f0e5,0x68604a,2.0));
  const sun=new T.DirectionalLight(0xffe6bf,2.3);sun.position.set(-25,35,20);sun.castShadow=true;sun.shadow.mapSize.set(1024,1024);Object.assign(sun.shadow.camera,{left:-45,right:45,top:45,bottom:-45,near:.5,far:105});sun.shadow.bias=-.0005;scene.add(sun);
  const mats={};const mat=(c)=>mats[c]??=new T.MeshStandardMaterial({color:c,roughness:.92});
  const solids=[];
  function box(parent,w,h,d,x,y,z,c,shadow=true){const o=new T.Mesh(new T.BoxGeometry(w,h,d),mat(c));o.position.set(x,y,z);o.castShadow=shadow;o.receiveShadow=true;parent.add(o);return o;}
  function mesh(parent,geo,c,x,y,z){const o=new T.Mesh(geo,mat(c));o.position.set(x,y,z);o.castShadow=true;o.receiveShadow=true;parent.add(o);return o;}
  box(scene,170,.3,170,0,-.15,0,0x697750,false);
  box(scene,7,.025,85,0,.018,0,0xb5a17d,false);box(scene,61,.026,6,0,.02,10,0xb3a083,false);box(scene,61,.026,6,0,.02,-5,0xb3a083,false);box(scene,19,.028,12,0,.024,-33,0xa99979,false);
  function roof(parent,w,d,h){
    // Stepped curved eaves, ridge runs along x; each strip is an extruded sloping surface.
    const half=d/2+.8,extent=w/2+.65;
    const cross=[[-half,h+.08],[-half*.72,h+.26],[-half*.34,h+.98],[0,h+1.55],[half*.34,h+.98],[half*.72,h+.26],[half,h+.08]];
    const v=[],idx=[];for(let i=0;i<cross.length;i++){const [z,y]=cross[i];v.push(-extent,y,z,extent,y,z);if(i){const a=(i-1)*2,b=i*2;idx.push(a,a+1,b,a+1,b+1,b);}}
    const geo=new T.BufferGeometry();geo.setAttribute('position',new T.Float32BufferAttribute(v,3));geo.setIndex(idx);geo.computeVertexNormals();
    const m=new T.Mesh(geo,new T.MeshStandardMaterial({color:0x34474a,roughness:.9,side:T.DoubleSide}));m.castShadow=true;m.receiveShadow=true;parent.add(m);
    box(parent,w+1.5,.16,.26,0,h+1.57,0,0x253638);
    for(let i=0;i<cross.length;i++){const [z,y]=cross[i];box(parent,w+1.38,.065,.09,0,y+.03,z,0x46575a);}
    for(const side of [-1,1]){const x=side*(extent-.02);for(let i=1;i<cross.length;i++){const [z0,y0]=cross[i-1],[z1,y1]=cross[i];const r=box(parent,.13,.13,Math.hypot(z1-z0,y1-y0),x,(y0+y1)/2,(z0+z1)/2,0x293d3d);r.rotation.x=-Math.atan2(y1-y0,z1-z0);}}
  }
  function building(b){const g=new T.Group();g.position.set(b.x,0,b.z);scene.add(g);solids.push(g);const {w,d,h}=b;
    box(g,w+.45,.25,d+.45,0,.125,0,0x79756b);
    box(g,w,h-.25,d,0,(h+.25)/2,0,0xd0bd99);
    const timber=0x644331;for(const x of [-w/2+.1,w/2-.1])for(const z of [-d/2-.06,d/2+.06])box(g,.22,h,.24,x,h/2,z,timber);
    for(const z of [-d/2-.07,d/2+.07]){box(g,w,.23,.24,0,h-.3,z,timber);box(g,w,.13,.19,0,.65,z,timber);}
    const z=d/2+.09;box(g,1.28,2.05,.15,0,1.17,z,0x584535);box(g,.07,2.04,.19,0,1.17,z+.1,0xb49a6b);
    for(const x of [-w*.28,w*.28]){box(g,1.25,1.05,.14,x,1.9,z,0x4f5147);for(let i=-2;i<=2;i++)box(g,.045,.94,.19,x+i*.21,1.9,z+.04,timber);box(g,1.29,.08,.2,x,1.9,z+.06,timber);}
    if(b.style!=='house'&&b.style!=='gate'){
      const label=document.createElement('canvas');label.width=256;label.height=80;const ctx=label.getContext('2d');ctx.fillStyle='#3c3024';ctx.fillRect(0,0,256,80);ctx.strokeStyle='#bca274';ctx.lineWidth=5;ctx.strokeRect(5,5,246,70);ctx.fillStyle='#ecd5a0';ctx.font='38px serif';ctx.textAlign='center';ctx.textBaseline='middle';ctx.fillText(b.name,128,42);const tex=new T.CanvasTexture(label);tex.colorSpace=T.SRGBColorSpace;const sign=new T.Mesh(new T.PlaneGeometry(2.6,.8),new T.MeshBasicMaterial({map:tex}));sign.position.set(0,h-.28,z+.23);g.add(sign);
      for(const x of [-w*.38,w*.38]){box(g,.06,.55,.06,x,h-.53,z+.18,0x392d26);mesh(g,new T.SphereGeometry(.22,10,8),0x9b422c,x,h-.87,z+.18);}
    }roof(g,w,d,h);return g;
  }
  BUILDINGS.forEach(building);
  // Freestanding gate lintel is visual only, with a clear walking opening.
  box(scene,5.1,.45,.55,0,4.15,-23,0x624532);
  let seed=1709;const rand=()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296;};
  for(let i=0;i<38;i++){const side=i%2?1:-1,x=side*(32+rand()*30),z=rand()*130-65,h=2+rand()*2;mesh(scene,new T.CylinderGeometry(.15,.27,h,7),0x68513b,x,h/2,z);for(let j=0;j<3;j++)mesh(scene,new T.ConeGeometry(1.8-j*.34,2.1,7),j%2?0x4f6b4c:0x526d51,x,h+.25+j*.8,z);}
  for(let i=0;i<15;i++){const a=i/15*Math.PI*2,r=72+rand()*13,h=10+rand()*17;const o=mesh(scene,new T.ConeGeometry(12+rand()*9,h,5),0x7a8e85,Math.sin(a)*r,h/2-1,Math.cos(a)*r);o.rotation.y=rand()*3;}
  // Training targets and interaction markers are non-blocking decorative geometry.
  for(let i=0;i<3;i++){const x=-5+i*5;box(scene,.16,2,.16,x,1,-37,0x715238);const target=mesh(scene,new T.CylinderGeometry(.58,.58,.12,24),0xc0a574,x,1.5,-37);target.rotation.x=Math.PI/2;const center=mesh(scene,new T.CylinderGeometry(.19,.19,.14,20),0x9c523c,x,1.5,-36.97);center.rotation.x=Math.PI/2;}
  const markers=PLACES.map(p=>{const m=new T.Mesh(new T.RingGeometry(.68,.82,32),new T.MeshBasicMaterial({color:0xe4cc85,side:T.DoubleSide,transparent:true,opacity:.65,depthWrite:false}));m.rotation.x=-Math.PI/2;m.position.set(p.x,.04,p.z);scene.add(m);return {mesh:m,place:p};});
  return {solids,markers,box,mesh,mat};
}
export function makePlayer(T,scene,helpers){
 const {box,mesh}=helpers;const root=new T.Group();scene.add(root);const coat=0x435e5e,armor=0x39454a,skin=0xc49c76,boot=0x3a332a;
 box(root,.72,.76,.39,0,1.16,0,coat);box(root,.77,.48,.44,0,1.24,.03,armor);box(root,.75,.15,.48,0,.92,0,0x96734a);box(root,.58,.17,.42,0,.78,0,coat);
 mesh(root,new T.SphereGeometry(.24,14,12),skin,0,1.72,0);mesh(root,new T.SphereGeometry(.25,14,10,0,Math.PI*2,0,Math.PI*.55),0x4a5554,0,1.76,0);box(root,.31,.06,.08,0,1.74,.22,0x57564a);
 // Hinged limbs animate with distance walked; original primitive art.
 const limbs=[];for(const side of [-1,1]){const leg=new T.Group();leg.position.set(side*.19,.78,0);root.add(leg);box(leg,.23,.55,.25,0,-.28,0,coat);box(leg,.25,.22,.36,0,-.66,.055,boot);const arm=new T.Group();arm.position.set(side*.48,1.44,0);root.add(arm);box(arm,.22,.5,.26,0,-.23,0,coat);box(arm,.2,.17,.2,0,-.55,0,skin);limbs.push({leg,arm,side});}
 const sword=box(root,.11,.8,.11,-.46,.72,-.22,0x76563c);sword.rotation.z=-.28;root.rotation.y=Math.PI;return {root,limbs};
}
