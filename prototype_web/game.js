'use strict';
/* نگهبانان زمان — فصل ۱ مرحلهٔ ۱ (بخش جدید). نمونهٔ قابل‌بازی وب با هنر واقعی پروژه.
   هنر ریگ‌شده نهایی نیست: قهرمان با ژست‌های کلیدی + حرکت رویه‌ای (نمونه). */
const W=1280,H=720,Q=new URLSearchParams(location.search);
const cv=document.getElementById('c'),ctx=cv.getContext('2d');
const $=id=>document.getElementById(id);
const ASSETS=['hero_idle','hero_run','hero_jump','hero_fall','hero_glide','hero_vine','hero_slide','murk_idle','murk_warn','murk_free','tikkit',
 'item_coin_dew','item_coin','item_heart','item_key','item_egg','item_flag','item_spring_a','item_spring_b','item_spring_c','item_spring_up','item_bridge_ok','item_bridge_bend','item_plank1','item_plank2','item_thorn','item_stone','item_gate_closed','item_gate_open','item_pouch',
 'kit_n_flat','kit_o_flat','kit_n_plat','kit_o_plat'];
const WEBP=[];['envA_new','envB','envD'].forEach(e=>['L0','L1','L3','L6'].forEach(l=>WEBP.push(e+'_'+l)));
const IMG={};
function load(){return Promise.all([...ASSETS.map(n=>[n,n+'.png']),...WEBP.map(n=>[n,n+'.webp'])].map(([n,f])=>new Promise(r=>{const i=new Image();i.onload=()=>{IMG[n]=i;r()};i.onerror=()=>{console.warn('missing',f);r()};i.src='assets/'+f})))}
// ---------- ابزار ----------
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v)),lerp=(a,b,t)=>a+(b-a)*t,sstep=(a,b,x)=>{const t=clamp((x-a)/(b-a),0,1);return t*t*(3-2*t)};
let seed=+Q.get('seed')||(Math.random()*1e9|0);function rnd(){seed=(seed*1664525+1013904223)>>>0;return seed/4294967296}
// ---------- زمین ----------
const SEG=[];let cx=0,cy=560;
function flat(l){SEG.push([cx,cy,cx+l,cy]);cx+=l}
function slope(l,dy){SEG.push([cx,cy,cx+l,cy+dy]);cx+=l;cy+=dy}
function gap(l){cx+=l}
flat(700);slope(320,-90);flat(260);slope(300,90);flat(200);gap(230);flat(660);      // محیط ۱: دشت خاکستری
slope(500,160);flat(950);gap(240);flat(300);slope(300,-120);flat(460);                 // محیط ۲: تونل ریشه
flat(600);slope(400,-100);flat(500);slope(300,100);flat(900);                           // محیط ۳: دره‌ی رنگ‌گرفته
const LEN=cx;
function G(x){let lo=0,hi=SEG.length-1;while(lo<=hi){const m=(lo+hi)>>1,s=SEG[m];if(x<s[0])hi=m-1;else if(x>s[2])lo=m+1;else return s[1]+(s[3]-s[1])*((x-s[0])/(s[2]-s[0]||1))}return Infinity}
const Z1=2700,Z2=5420; // مرز محیط‌ها
// ---------- بوم زمین (پیش‌رندر) ----------
const TS={n:{img:'kit_n_flat',x0:22,x1:168,b0:108,b1:152,r0:152,r1:196,surf:118},o:{img:'kit_o_flat',x0:14,x1:168,b0:44,b1:102,r0:102,r1:140,surf:56}};
const SC=1.5,CW=6,CHK=1024,CY0=300,CH=900;let chunks=[];
const STR={};
function mkStrip(ts,y0,y1){const im=IMG[ts.img],per=(ts.x1-ts.x0),w=per*SC,h=(y1-y0)*SC,c=document.createElement('canvas');c.width=2*w;c.height=Math.ceil(h);const g=c.getContext('2d');
 g.drawImage(im,ts.x0,y0,per,y1-y0,0,0,w,h);g.save();g.translate(2*w,0);g.scale(-1,1);g.drawImage(im,ts.x0,y0,per,y1-y0,0,0,w,h);g.restore();return c}
function buildTerrain(){chunks=[];for(const k in TS){if(!IMG[TS[k].img])continue;STR[k]={band:mkStrip(TS[k],TS[k].b0,TS[k].b1),rock:mkStrip(TS[k],TS[k].r0,TS[k].r1)}}
 for(let k=0;k*CHK<LEN+200;k++){const c=document.createElement('canvas');c.width=CHK;c.height=CH;const g=c.getContext('2d');
 for(let x=k*CHK;x<(k+1)*CHK;x+=CW){const y=G(x+CW/2);if(y===Infinity)continue;const key=x>=Z2-120?'o':'n',ts=TS[key],st=STR[key];if(!st)continue;
  const tw=st.band.width,sxp=Math.floor(x%tw/CW)*CW,dx=x-k*CHK,top=Math.round(y-(ts.surf-ts.b0)*SC-CY0),bh=st.band.height;
  g.drawImage(st.band,sxp,0,CW,bh,dx,top,CW,bh);
  const rh=st.rock.height,bb=top+bh,endY=y-CY0+400;let ry=Math.floor(bb/rh)*rh;
  for(;ry<endY;ry+=rh){let d0=ry,sy0=0,sh=rh;if(d0<bb-1){sy0=bb-1-d0;sh=rh-sy0;d0=bb-1}if(sh<=0)continue;g.drawImage(st.rock,sxp,sy0,CW,sh,dx,d0,CW,sh)}
  const gr=g.createLinearGradient(0,y-CY0+20,0,y-CY0+360);gr.addColorStop(0,'rgba(10,18,22,0)');gr.addColorStop(1,'rgba(10,18,22,1)');g.fillStyle=gr;g.fillRect(dx,y-CY0+20,CW,CH-(y-CY0+20));}
 chunks.push(c)}}
// ---------- اشیا ----------
const dews=[],coins=[],springs=[],thorns=[],plats=[],enemies=[],stones=[],flags=[],parts=[],fire=[];let key,gate,egg,subs=[];
function dewLine(x0,x1,h,step=70,arc=0){for(let x=x0;x<=x1;x+=step){const t=(x-x0)/(x1-x0||1),g=G(x);const y=(g===Infinity?G(x0):g)-h-arc*Math.sin(t*Math.PI);dews.push({x,y,got:0,ph:Math.random()*6})}}
function build(){
 egg={x:330,y:G(330),t:0,st:0};
 dewLine(520,900,70);dewLine(1000,1260,90,60,40);dewLine(1700,2010,110,52,100);dewLine(2780,3150,70,70);dewLine(3500,3800,80);dewLine(4150,4380,140,50,70);dewLine(4700,4900,80);dewLine(5500,5800,80);dewLine(6200,6800,90,60,30);dewLine(7300,7700,80);
 [[1560,.0],[3100,0],[5600,0],[7000,0]].forEach(([x])=>coins.push({x,y:G(x)-90,got:0,ph:0}));
 flags.push({x:2500,y:G(2500),on:0},{x:5460,y:G(5460),on:0});
 springs.push({x:1150,y:G(1150),t:0},{x:5780,y:G(5780),t:0},{x:3700,y:G(3700),t:0});
 thorns.push({x:2250,y:G(2250),w:130},{x:5140,y:G(5140),w:120},{x:6890,y:G(6890),w:120});
 // پل فروریزنده روی شکاف ۱
 plats.push({x:1770,y:560,w:260,kind:'bridge',st:0,t:0,drop:0});
 // سکوی متحرک روی شکاف ۲
 const gx=4140; plats.push({x:gx,y:G(4115),w:150,kind:'move',ox:gx+70,ax:0,sp:1.1,amp:60,t:0,vx:0,py:G(4115)});
 // سکوهای ایستا (مسیر بالا)
 [[1230,340],[1400,290],[3900,520],[4000,470],[5900,440],[6150,350],[6400,270]].forEach(([x,y])=>plats.push({x,y,w:150,kind:'stat'}));
 // کلید: ۳ جای ممکن (seed)
 const spots=[[1475,250],[4060,420],[6470,215]];key={...(spots[Math.floor(rnd()*3)] .reduce((o,v,i)=>(o[i?'y':'x']=v,o),{})),got:0};
 // دشمن‌ها
 enemies.push({x:3900,y:G(3900),a:3650,b:4080,dir:1,st:0,t:0,ph:0},{x:6600,y:G(6600),a:6420,b:6800,dir:1,st:0,t:0,ph:0},{x:4560,y:G(4560),a:4450,b:4640,dir:-1,st:0,t:0,ph:0});
 // سنگ غلتان (ریشه‌ی تونل)
 stones.push({x:2780,y:0,vx:0,rot:0,alive:0,timer:0});
 gate={x:LEN-420,y:G(LEN-420),open:0};
 subs=[{x:150,t:'b.1',s:'همه‌جا بی‌رنگ شده…'}];
}
// ---------- قهرمان ----------
const hero={x:180,y:0,vx:0,vy:0,on:false,face:1,coy:0,buf:0,jumps:0,glide:false,inv:0,t:0,land:0,sq:1,dead:0,cp:{x:180},had:false,jumpHeld:false,hasTik:false};
const cam={x:0,y:0};const S={dew:0,coin:0,key:0,done:0,t0:0,sub:null,subT:0,state:'menu'};
const I={l:0,r:0,j:0,jp:0};
function showSub(t,d=2.6){S.sub=t;S.subT=d;const e=$('subt');e.textContent=t;e.className='on'}
function spawn(x){hero.x=x;hero.y=G(x);hero.vx=hero.vy=0;hero.on=true;hero.inv=1.2;hero.dead=0}
function emit(x,y,n,col,sp=120,life=.6,g=300){for(let i=0;i<n;i++){const a=Math.random()*6.28,s=Math.random()*sp;parts.push({x,y,vx:Math.cos(a)*s,vy:Math.sin(a)*s-sp*.4,l:life*(.5+Math.random()*.7),m:life,c:col,g,r:2+Math.random()*3})}}
function hit(w){if(hero.inv>0||hero.dead>0)return;(window.__hits=window.__hits||[]).push([Math.round(hero.x),Math.round(hero.y),w||"?"]);hero.dead=.7;emit(hero.x,hero.y-50,18,'#f5c85b',200)}
// ---------- به‌روزرسانی ----------
const GR=2300,JV=-840,DJ=-740,SPD=430,ACC=2600;
function upd(dt){
 hero.t+=dt;hero.inv=Math.max(0,hero.inv-dt);S.subT-=dt;if(S.subT<0)$('subt').className='';
 // رخدادهای مقدمه
 if(egg.st===0&&hero.t>1.6){egg.st=1;egg.t=0}
 if(egg.st===1){egg.t+=dt;if(egg.t>1.3){egg.st=2;hero.hasTik=true;tk.x=egg.x;tk.y=egg.y-60;emit(egg.x,egg.y-50,30,'#ffe08a',220,.9,-60);showSub('تیک! تیک-تیک!',2.2)}}
 if(egg.st===2&&hero.t>6&&!egg.said){egg.said=1;showSub('بدو! راه روشنایی را پیدا کن.',2.8)}
 if(hero.dead>0){hero.dead-=dt;if(hero.dead<=0)spawn(hero.cp.x);return}
 const mv=(I.r?1:0)-(I.l?1:0),tgt=mv*SPD;
 hero.vx+=clamp(tgt-hero.vx,-ACC*dt*(hero.on?1:.7),ACC*dt*(hero.on?1:.7));if(mv)hero.face=mv;
 // پرش
 hero.buf-=dt;hero.coy-=dt;if(I.jp){hero.buf=.13;I.jp=0}
 if(hero.on)hero.coy=.1,hero.jumps=0;
 if(hero.buf>0&&(hero.coy>0)){hero.vy=JV;hero.on=false;hero.coy=0;hero.buf=0;hero.jumps=1;hero.sq=1.25;emit(hero.x,hero.y,8,'#d9d3c0',90,.4)}
 else if(hero.buf>0&&hero.jumps===1){hero.vy=DJ;hero.jumps=2;hero.buf=0;hero.sq=1.2;emit(hero.x,hero.y-40,10,'#fff2b0',130,.5,0)}
 if(!I.j&&hero.vy<-280&&!hero.on)hero.vy+=GR*1.6*dt*0.6; // پرش متغیر
 hero.glide=!hero.on&&I.j&&hero.vy>40&&hero.jumps>=1;
 const px=hero.x,py=hero.y;
 hero.vy+=GR*dt;if(hero.glide)hero.vy=Math.min(hero.vy,150);hero.vy=Math.min(hero.vy,1300);
 // حرکت افقی با بررسی شیب تند
 let nx=hero.x+hero.vx*dt;const gn=G(nx),gc=G(hero.x);
 if(hero.on&&gn!==Infinity&&gc!==Infinity&&gn<hero.y-26){nx=hero.x;hero.vx=0}
 hero.x=clamp(nx,40,LEN-60);
 hero.y+=hero.vy*dt;
 // زمین
 const g=G(hero.x);hero.land=Math.max(0,hero.land-dt);const was=hero.on;hero.on=false;
 if(g!==Infinity){if(was&&hero.vy>=0&&g-hero.y<26||(hero.y>=g&&py<=g+30&&hero.vy>=0)){hero.y=g;hero.on=true}}
 if(hero.vy>=0)for(const p of plats){if(p.kind==='bridge'&&p.st===3)continue;const top=p.kind==='move'?p.py:p.y;
  if(hero.x>p.x+14&&hero.x<p.x+p.w-14&&py<=top+8&&hero.y>=top-2){hero.y=top;hero.on=true;if(p.kind==='bridge'&&p.st===0)p.st=1;if(p.kind==='move')hero.x+=p.vx*dt}}
 if(hero.on){if(!was&&hero.vy>200){hero.sq=.72;emit(hero.x,hero.y,10,'#cfc8b4',110,.45)}hero.vy=0}
 else if(was&&hero.vy>=0){/*لبه*/}
 if(hero.sq!==1)hero.sq+= (1-hero.sq)*Math.min(1,dt*10);
 if(hero.y>1250)hit('fall');
 // اشیا
 for(const d of dews)if(!d.got&&Math.hypot(d.x-hero.x,d.y-(hero.y-50))<46){d.got=1;S.dew++;emit(d.x,d.y,6,'#bfe9ff',90,.4,0);$('nDew').textContent=S.dew}
 for(const c of coins)if(!c.got&&Math.hypot(c.x-hero.x,c.y-(hero.y-50))<50){c.got=1;S.coin++;emit(c.x,c.y,14,'#ffd34d',150,.6,0);$('nCoin').textContent=S.coin}
 if(!key.got&&Math.hypot(key.x-hero.x,key.y-(hero.y-50))<56){key.got=1;S.key=1;$('keyPill').style.opacity=1;emit(key.x,key.y,30,'#ffe08a',220,.9,-30);showSub('کلید زمان! حالا دروازه را پیدا کن.',3)}
 for(const f of flags)if(!f.on&&Math.abs(f.x-hero.x)<60){f.on=1;hero.cp.x=f.x;emit(f.x,f.y-80,20,'#ffcf5a',160,.8,0);showSub('نقطهٔ ذخیره',1.4)}
 for(const s of springs){s.t=Math.max(0,s.t-dt);if(Math.abs(s.x-hero.x)<46&&hero.y>=s.y-14&&hero.y<=s.y+20&&hero.vy>=0&&hero.y-py>=-1){hero.vy=-1180;hero.on=false;hero.jumps=1;s.t=.5;hero.sq=1.3;emit(s.x,s.y-30,14,'#ff8a4d',160,.5)}}
 for(const t of thorns)if(hero.x>t.x-t.w/2+14&&hero.x<t.x+t.w/2-14&&hero.y>t.y-60&&hero.y<t.y+10)hit('thorn');
 // پل
 for(const p of plats){if(p.kind==='bridge'){if(p.st===1){p.t+=dt;if(p.t>.55){p.st=2;p.t=0}}else if(p.st===2){p.t+=dt;if(p.t>.35){p.st=3;p.t=0;emit(p.x+p.w/2,p.y,26,'#b88a4a',180,.9)}}else if(p.st===3){p.t+=dt;if(p.t>3.5){p.st=0;p.t=0}}}
  if(p.kind==='move'){const ox=p.x;p.t+=dt;const nx2=p.ox+Math.sin(p.t*p.sp)*p.amp;p.vx=(nx2-p.x)/dt;p.x=nx2}}
 // دشمن
 for(const e of enemies){e.t+=dt;e.ph+=dt;if(e.st===0){e.x+=e.dir*70*dt;if(e.x<e.a||e.x>e.b)e.dir*=-1;e.y=G(e.x);e.warn=Math.abs(e.x-hero.x)<330&&Math.abs(e.y-hero.y)<160;
   const dx=Math.abs(e.x-hero.x),dy=hero.y-e.y;
   if(dx<46&&dy>-110&&dy<8){if(hero.vy>0&&hero.y-py>-1&&dy<-40){e.st=1;e.t=0;hero.vy=-720;hero.jumps=1;hero.on=false;emit(e.x,e.y-70,26,'#e8f6ff',210,.9,-60);S.coin++;$('nCoin').textContent=S.coin;if(!e.said){e.said=1;showSub('آزادش کردی! 🕊',1.6)}}else hit('enemy')}}
  else{e.t+=0;e.y-=60*dt;e.x+=e.dir*30*dt}}
 // سنگ غلتان
 const st=stones[0];if(!st.alive){st.timer-=dt;if(hero.x>2650&&hero.x<3300&&st.timer<=0){st.alive=1;st.x=2760;st.vx=170}}else{st.vx=Math.min(st.vx+(G(st.x+30)-G(st.x-30))*dt*5.5,520);st.x+=st.vx*dt;st.rot+=st.vx*dt/55;st.y=G(st.x)-55;if(Math.abs(st.x-hero.x)<60&&hero.y>st.y+20-50)hit('stone');if(st.x>3600){st.alive=0;st.timer=4}}
 // دروازه
 if(S.key&&!gate.open&&Math.abs(gate.x-hero.x)<260){gate.open=1;emit(gate.x,gate.y-80,40,'#ffe08a',260,1,-30)}
 if(gate.open&&Math.abs(gate.x-hero.x)<70&&!S.done){S.done=1;S.t1=hero.t;showSub('مرحله تمام شد! قلب جنگل نزدیک است…',9);setTimeout(()=>{$('msg').style.display='flex';$('msg').firstElementChild.innerHTML='<b>مرحله تمام شد ✦</b>شبنم: '+S.dew+' · سکه: '+S.coin+'<br>(نمونه: بخش جدید مرحلهٔ ۱ فصل ۱)<div id="go2" onclick="location.reload()">دوباره</div>'},2200)}
 // دوربین
 const look=hero.face*90+hero.vx*.18;cam.x+=((hero.x-W*.34+look)-cam.x)*Math.min(1,dt*4);cam.x=clamp(cam.x,0,LEN-W+60);
 const ty=hero.y-460;cam.y+=(ty-cam.y)*Math.min(1,dt*3.2);
 tkUpd(dt);
 for(const p of parts){p.l-=dt;p.vy+=p.g*dt;p.x+=p.vx*dt;p.y+=p.vy*dt}for(let i=parts.length-1;i>=0;i--)if(parts[i].l<=0)parts.splice(i,1);
 // گرد دویدن
 if(hero.on&&Math.abs(hero.vx)>260&&Math.random()<dt*14)emit(hero.x-hero.face*18,hero.y-4,1,'#cfc8b4',40,.35,-20);
}
// ---------- همراه ----------
const tk={x:0,y:0,t:0,vy:0};
function tkUpd(dt){if(!hero.hasTik)return;tk.t+=dt;const tx=hero.x-hero.face*70,ty=hero.y-130+Math.sin(tk.t*3.1)*10;tk.x+=(tx-tk.x)*Math.min(1,dt*3.6);tk.y+=(ty-tk.y)*Math.min(1,dt*3.6)}
// ---------- رندر ----------
function zoneA(x){const a0=1-sstep(Z1-250,Z1+250,x),a2=sstep(Z2-250,Z2+250,x),a1=(1-a0)*(1-a2);return{A:a0,B:a1,D:a2}}
function layer(im,px,yb,sc,alpha){if(!im||alpha<=0)return;const w=im.width*sc,h=im.height*sc;let off=-((cam.x*px)%(2*w));ctx.globalAlpha=alpha;for(let x=off-2*w;x<W+w;x+=w){const idx=Math.round((x-off)/w);ctx.save();if(idx&1){ctx.translate(x+w,yb-h);ctx.scale(-1,1);ctx.drawImage(im,0,0,w,h)}else ctx.drawImage(im,x,yb-h,w,h);ctx.restore()}ctx.globalAlpha=1}
function drawBG(){const z=zoneA(cam.x+W/2),E={A:'envA_new',B:'envB',D:'envD'};
 ctx.fillStyle='#10202a';ctx.fillRect(0,0,W,H);
 for(const k of['A','B','D']){const a=z[k];if(a<=.01)continue;const e=E[k],sk=IMG[e+'_L0'];if(sk){ctx.globalAlpha=a;ctx.drawImage(sk,-((cam.x*.02)%40),0,W+40,H);ctx.globalAlpha=1}}
 for(const k of['A','B','D']){const a=z[k];if(a<=.01)continue;const e=E[k];
  layer(IMG[e+'_L1'],.18,H*.80-cam.y*.12,.78,a*(k==='B'?.9:.95));layer(IMG[e+'_L3'],.42,H*.98-cam.y*.28,.9,a)}}
const FGC=document.createElement('canvas');FGC.width=W;FGC.height=H;const FGX=FGC.getContext('2d');
function drawFG(){const z=zoneA(cam.x+W/2),E={A:'envA_new',B:'envB',D:'envD'};FGX.clearRect(0,0,W,H);let any=0;
 for(const k of['A','B','D']){const a=z[k];if(a<=.01)continue;const im=IMG[E[k]+'_L6'];if(im){any=1;FGX.globalAlpha=a;FGX.drawImage(im,-((cam.x*.03)%30)-20,-10,W+60,H+20)}}FGX.globalAlpha=1;
 if(any){FGX.globalCompositeOperation='destination-in';const m=FGX.createLinearGradient(0,0,0,H);m.addColorStop(0,'#000');m.addColorStop(.2,'#000');m.addColorStop(.3,'rgba(0,0,0,0)');m.addColorStop(.88,'rgba(0,0,0,0)');m.addColorStop(.93,'#000');m.addColorStop(1,'#000');FGX.fillStyle=m;FGX.fillRect(0,0,W,H);FGX.globalCompositeOperation='source-over';ctx.globalAlpha=.96;ctx.drawImage(FGC,0,0);ctx.globalAlpha=1}
 // نور زیرزمینی
 const zb=z.B;if(zb>0){const g=ctx.createRadialGradient(W*.4,H*.55,150,W*.4,H*.55,760);g.addColorStop(0,'rgba(0,0,0,0)');g.addColorStop(1,'rgba(2,8,14,'+(.55*zb)+')');ctx.fillStyle=g;ctx.fillRect(0,0,W,H)}}
function spr(n,x,y,sc,ax=.5,ay=1,rot=0,fx=1,fy=1,al=1){const im=IMG[n];if(!im)return;ctx.save();ctx.globalAlpha=al;ctx.translate(x,y);if(rot)ctx.rotate(rot);ctx.scale(sc*fx,sc*fy);ctx.drawImage(im,-im.width*ax,-im.height*ay);ctx.restore()}
function drawHero(){if(hero.dead>0)ctx.globalAlpha=Math.max(0,hero.dead/.7);
 const h=hero,sp=Math.abs(h.vx);let n,sc,ay=1,rot=0,yo=0,cy=0;
 if(!h.on){cy=-62;if(h.glide){n='hero_glide';sc=.33;rot=0}else if(h.vy<-40){n='hero_jump';sc=.32;rot=h.face*-.05}else{n='hero_fall';sc=.315;rot=h.face*.06}}
 else if(sp>60){n='hero_run';sc=.31;const ph=h.t*(8+sp/60);yo=-Math.abs(Math.sin(ph))*7;rot=h.face*(.07+Math.sin(ph)*.035)}
 else{n='hero_idle';sc=.158;yo=Math.sin(h.t*2.2)*1.6}
 let sx=1,sy=1;if(h.sq>1){sy=h.sq;sx=1/h.sq}else if(h.sq<1){sy=h.sq;sx=1/Math.max(.6,h.sq)}
 if(h.inv>0&&((h.t*18)|0)%2===0&&!h.dead)ctx.globalAlpha=.45;
 const im=IMG[n];if(!im)return;ctx.save();ctx.translate(h.x,h.y+yo);ctx.rotate(rot);ctx.scale(h.face*sx,sy);const w=im.width*sc,hh=im.height*sc;
 if(h.on)ctx.drawImage(im,-w*.5,-hh,w,hh);else ctx.drawImage(im,-w*.5,cy-hh*.5,w,hh);ctx.restore();ctx.globalAlpha=1}
function drawWorld(){
 ctx.save();ctx.translate(-Math.round(cam.x),-Math.round(cam.y));
 // زمین
 for(let k=Math.floor(cam.x/CHK);k<=Math.floor((cam.x+W)/CHK);k++){const c=chunks[k];if(c)ctx.drawImage(c,k*CHK,CY0)}
 // پرتگاه‌ها
 for(let i=0;i<SEG.length-1;i++){const a=SEG[i],b=SEG[i+1];if(b[0]>a[2]+1){const x0=a[2],x1=b[0],y0=Math.min(a[3],b[1]);const g=ctx.createLinearGradient(0,y0-40,0,y0+420);g.addColorStop(0,'rgba(8,14,20,.0)');g.addColorStop(.25,'rgba(8,14,20,.75)');g.addColorStop(1,'rgba(4,8,12,1)');ctx.fillStyle=g;ctx.fillRect(x0-2,y0-40,x1-x0+4,480)}}
 // دروازه، تخم، پرچم
 spr(gate.open?'item_gate_open':'item_gate_closed',gate.x,gate.y+8,.95);
 if(egg.st<2)spr('item_egg',egg.x,egg.y+2,.55,.5,1,egg.st===1?Math.sin(egg.t*30)*.18:0);
 for(const f of flags)spr('item_flag',f.x,f.y+4,.5,.5,1,0,1,1,f.on?1:.75);
 for(const t of thorns)spr('item_thorn',t.x,t.y+6,.8);
 for(const s of springs){const n=s.t>.3?'item_spring_up':s.t>.15?'item_spring_c':s.t>0?'item_spring_b':'item_spring_a';spr(n,s.x,s.y+6,.7)}
 // سکوها
 for(const p of plats){if(p.kind==='bridge'){if(p.st===3)continue;const n=p.st>=2?'item_bridge_bend':'item_bridge_ok';const im=IMG[n];if(im){const sw=p.w/im.width;ctx.save();ctx.translate(p.x+p.w/2,p.y+(p.st===2?Math.random()*2:0)+8);ctx.scale(sw*1.0,sw*1.0);ctx.drawImage(im,-im.width/2,-im.height*.58);ctx.restore()}}
  else{const t=p.x>=Z2-120?'kit_o_plat':'kit_n_plat',im=IMG[t];if(im){const y=p.kind==='move'?p.py:p.y;const sc=p.w/im.width*1.1;ctx.drawImage(im,p.x-p.w*.05,y-(t==='kit_n_plat'?im.height*sc*.52:im.height*sc*.55),im.width*sc,im.height*sc)}}}
 // اشیا جمع‌شدنی
 for(const d of dews)if(!d.got)spr('item_coin_dew',d.x,d.y+Math.sin(hero.t*3+d.ph)*4+12,.2,.5,.9);
 for(const c of coins)if(!c.got)spr('item_coin',c.x,c.y+Math.sin(hero.t*3+c.x)*4+14,.28,.5,.9);
 if(!key.got)spr('item_key',key.x,key.y+Math.sin(hero.t*2.5)*6+20,.34,.5,.9,Math.sin(hero.t*2)*.1);
 // هاله‌ی کلید
 if(!key.got){const g=ctx.createRadialGradient(key.x,key.y,5,key.x,key.y,70);g.addColorStop(0,'rgba(255,224,138,.55)');g.addColorStop(1,'rgba(255,224,138,0)');ctx.fillStyle=g;ctx.fillRect(key.x-70,key.y-70,140,140)}
 // سنگ
 const st=stones[0];if(st.alive)spr('item_stone',st.x,st.y+55,.55,.5,.5,st.rot);
 // دشمن
 for(const e of enemies){if(e.st===0){const n=e.warn?'murk_warn':'murk_idle',bob=Math.sin(e.ph*5)*3,sq=e.warn?1+Math.sin(e.ph*14)*.04:1;spr(n,e.x,e.y+2+bob*0,e.warn?.27:.3,.5,1,Math.sin(e.ph*5)*.05,e.dir>0?1:-1,sq)}
  else{spr('murk_free',e.x,e.y-60,.3,.5,.5,Math.sin(e.t*8)*.12,1,1,clamp(1.2-e.t*.5,0,1))}}
 // همراه
 if(hero.hasTik){const g=ctx.createRadialGradient(tk.x,tk.y,5,tk.x,tk.y,80);g.addColorStop(0,'rgba(255,230,140,.45)');g.addColorStop(1,'rgba(255,230,140,0)');ctx.fillStyle=g;ctx.fillRect(tk.x-80,tk.y-80,160,160);spr('tikkit',tk.x,tk.y+34,.17,.5,1,Math.sin(tk.t*5)*.06,hero.face)}
 drawHero();
 for(const p of parts){ctx.globalAlpha=clamp(p.l/p.m,0,1);ctx.fillStyle=p.c;ctx.beginPath();ctx.arc(p.x,p.y,p.r,0,6.3);ctx.fill()}ctx.globalAlpha=1;
 // کرم شب‌تاب در تونل
 const zb=zoneA(hero.x).B;if(zb>.05)for(const f of fire){const fx=f.x-((cam.x*.0)%1),a=zb*(.5+.5*Math.sin(hero.t*2+f.p));ctx.globalAlpha=a;ctx.fillStyle='#ffe28a';ctx.beginPath();ctx.arc(f.x+Math.sin(hero.t*.7+f.p)*20,f.y+Math.cos(hero.t*.9+f.p)*14,2.2,0,6.3);ctx.fill();ctx.globalAlpha=1}
 ctx.restore()}
function render(){drawBG();drawWorld();drawFG()}
// ---------- حلقه ----------
let last=0,acc=0;
function loop(t){const dt=Math.min(.033,(t-last)/1000||0);last=t;if(S.state==='play')upd(dt);render();requestAnimationFrame(loop)}
function fit(){const s=Math.min(innerWidth/W,innerHeight/H);$('stage').style.transform='scale('+s+')'}
addEventListener('resize',fit);fit();
// ورودی
const K={};addEventListener('keydown',e=>{if(K[e.code])return;K[e.code]=1;if(['ArrowLeft','KeyA'].includes(e.code))I.l=1;if(['ArrowRight','KeyD'].includes(e.code))I.r=1;if(['Space','ArrowUp','KeyW'].includes(e.code)){I.j=1;I.jp=1;e.preventDefault()}});
addEventListener('keyup',e=>{K[e.code]=0;if(['ArrowLeft','KeyA'].includes(e.code))I.l=0;if(['ArrowRight','KeyD'].includes(e.code))I.r=0;if(['Space','ArrowUp','KeyW'].includes(e.code))I.j=0});
function hold(id,on,off){const e=$(id);e.addEventListener('pointerdown',ev=>{e.setPointerCapture(ev.pointerId);on()});['pointerup','pointercancel','pointerleave'].forEach(n=>e.addEventListener(n,off))}
hold('bL',()=>I.l=1,()=>I.l=0);hold('bR',()=>I.r=1,()=>I.r=0);hold('btnJ',()=>{I.j=1;I.jp=1},()=>I.j=0);
function start(){$('msg').style.display='none';S.state='play';hero.t=0}
$('go').onclick=start;
window.__game={thorns,springs,stones,chunks:()=>chunks,hero,cam,S,I,G,LEN,plats,enemies,key,start,spawn,upd,render,get tk(){return tk}};
for(let i=0;i<60;i++)fire.push({x:Z1+Math.random()*(Z2-Z1),y:300+Math.random()*500,p:Math.random()*6});
load().then(()=>{build();buildTerrain();const sx=+Q.get('x')||180;spawn(sx);hero.cp.x=sx;cam.x=Math.max(0,sx-W*.34);cam.y=hero.y-460;if(Q.get('x'))for(const f of flags)if(f.x<sx)f.on=1;if(Q.get('auto')){$('msg').style.display='none';S.state='play';hero.t=Q.get('x')?10:0;egg.st=Q.get('x')?2:0;hero.hasTik=!!Q.get('x');tk.x=hero.x;tk.y=hero.y-120}requestAnimationFrame(loop)});
