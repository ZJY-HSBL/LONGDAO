import {TOWNS,ROADS} from './scenario.js';
function pathfind(start,end){if(!TOWNS.some(t=>t.id===start)||!TOWNS.some(t=>t.id===end))return null;const d=new Map(TOWNS.map(t=>[t.id,Infinity])),prev=new Map(),open=new Set(d.keys());d.set(start,0);while(open.size){const u=[...open].sort((a,b)=>d.get(a)-d.get(b))[0];if(!Number.isFinite(d.get(u)))return null;if(u===end){const p=[u];while(prev.has(p[0]))p.unshift(prev.get(p[0]));return p;}open.delete(u);for(const [a,b] of ROADS){const v=a===u?b:b===u?a:null;if(v&&open.has(v)){const cost=d.get(u)+distance(u,v);if(cost<d.get(v)){d.set(v,cost);prev.set(v,u);}}}}return null;}

function distance(a,b){const x=TOWNS.find(t=>t.id===a),y=TOWNS.find(t=>t.id===b);return Math.hypot(x.x-y.x,x.y-y.y);}

function initial(){return {version:1,day:0,location:"bian",route:[],progress:0,silver:120,grain:45,troops:12,morale:80,renown:0,markets:Object.fromEntries(TOWNS.map((t,i)=>[t.id,3+i%4])),log:["建隆元年 · 新朝初立，你率部驻于东京开封。"],seed:960};}

function log(s,message){s.log.unshift(message);s.log=s.log.slice(0,30);}

function order(s,end){if(s.route.length||s.location===end)return false;const route=pathfind(s.location,end);if(!route||route.length<2)return false;s.route=route.slice(1);s.progress=0;log(s,"启程前往"+TOWNS.find(t=>t.id===end).name);return true;}

function tick(s){s.day++;s.grain=Math.max(0,s.grain-Math.max(1,Math.ceil(s.troops/12)));if(!s.grain){s.morale=Math.max(0,s.morale-4);if(s.day%3===0&&s.troops>0){s.troops--;log(s,"缺粮：一名士卒离队。");}}if(s.route.length&&s.grain>0){s.progress+=28;const target=s.route[0];if(s.progress>=distance(s.location,target)){s.location=s.route.shift();s.progress=0;log(s,"抵达"+TOWNS.find(t=>t.id===s.location).name);if(!s.route.length){s.renown++;}}}if(s.day%5===0){s.seed=(Math.imul(s.seed,1664525)+1013904223)>>>0;const t=TOWNS[s.seed%TOWNS.length];s.markets[t.id]=Math.max(2,Math.min(9,s.markets[t.id]+(s.seed&1?1:-1)));log(s,t.name+"粮价变动。");}}

function buy(s){if(s.route.length)return false;const cost=s.markets[s.location]*5;if(s.silver<cost)return false;s.silver-=cost;s.grain+=10;log(s,"购入十份军粮。");return true;}

function recruit(s){if(s.route.length||s.silver<20)return false;s.silver-=20;s.troops+=5;log(s,"募得五名士卒。");return true;}

function work(s){if(s.route.length)return false;s.silver+=12;s.renown++;tick(s);log(s,"完成一日城镇差事，获十二钱。");return true;}

function halt(s){if(!s.route.length)return false;s.route=[];s.progress=0;log(s,"取消行军，返回上一城镇（原型简化）。");return true;}

function valid(s){return !!s&&s.version===1&&["day","silver","grain","troops","morale","renown","seed"].every(k=>Number.isSafeInteger(s[k])&&s[k]>=0)&&s.morale<=100&&TOWNS.some(t=>t.id===s.location)&&Array.isArray(s.route)&&s.route.length<TOWNS.length&&new Set([s.location,...s.route]).size===s.route.length+1&&[s.location,...s.route].every((id,i,a)=>i===0||ROADS.some(([x,y])=>(x===id&&y===a[i-1])||(y===id&&x===a[i-1])))&&Number.isFinite(s.progress)&&s.progress>=0&&(s.route.length?s.progress<distance(s.location,s.route[0]):s.progress===0)&&s.markets&&TOWNS.every(t=>Number.isInteger(s.markets[t.id])&&s.markets[t.id]>=2&&s.markets[t.id]<=9)&&Array.isArray(s.log)&&s.log.length<=30&&s.log.every(x=>typeof x==="string"&&x.length<=500);}
export {pathfind,distance,initial,log,order,tick,buy,recruit,work,halt,valid};
