// Fictional Song-inspired village. Coordinates in metres; not a historical reconstruction.
export const LIMIT=43;
export const SPAWN={x:0,z:18};
export const BUILDINGS=[
 {id:'inn',name:'青溪客栈',x:-11,z:2,w:9,d:6,h:3.5,style:'inn'},
 {id:'smith',name:'铁匠铺',x:11,z:2,w:7,d:6,h:3.1,style:'smith'},
 {id:'tea',name:'茶肆',x:-11,z:-10,w:8,d:6,h:3.1,style:'tea'},
 {id:'store',name:'粮铺',x:11,z:-10,w:8,d:6,h:3.1,style:'store'},
 {id:'houseA',name:'民居',x:-23,z:4,w:7,d:6,h:3,style:'house'},
 {id:'houseB',name:'民居',x:23,z:-10,w:7,d:6,h:3,style:'house'},
 {id:'houseC',name:'民居',x:-23,z:-10,w:7,d:6,h:3,style:'house'},
 {id:'houseD',name:'民居',x:23,z:4,w:7,d:6,h:3,style:'house'},
 {id:'gateL',name:'寨门左楼',x:-5,z:-23,w:5,d:4,h:4.4,style:'gate'},
 {id:'gateR',name:'寨门右楼',x:5,z:-23,w:5,d:4,h:4.4,style:'gate'}
];
export const BOXES=BUILDINGS.map(b=>({minX:b.x-b.w/2-.35,maxX:b.x+b.w/2+.35,minZ:b.z-b.d/2-.35,maxZ:b.z+b.d/2+.35}));
export const PLACES=[
 {id:'inn',name:'客栈',x:-11,z:6.5,r:2.3,text:'客栈：可在此歇脚。住宿、队伍管理将在后续版本开放。'},
 {id:'smith',name:'铁匠铺',x:11,z:6.5,r:2.3,text:'铁匠铺：炉火正旺。装备交易与锻造尚未开放。'},
 {id:'tea',name:'茶肆',x:-11,z:-5.5,r:2.3,text:'茶肆：行旅聚集之处。传闻与委托将在后续版本开放。'},
 {id:'store',name:'粮铺',x:11,z:-5.5,r:2.3,text:'粮铺：货物堆满门前。三维场景的交易机制尚未开放。'},
 {id:'training',name:'演武场',x:0,z:-33,r:3,text:'演武场：目前可自由走动，骑乘与实战将在后续版本加入。'}
];
