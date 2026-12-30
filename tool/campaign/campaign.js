/* The campaign pictures: one investigation wall, cut into pictures that continue each other. */
const Q=new URLSearchParams(location.search),L=Q.get('lang')||'ar',AR=L==='ar',SHOTS='../../build/store-shots';
const C={ink:'#0B1622',wall:'#1C4D8D',line:'#17406F',deep:'#122F54',sky:'#8CC4F2',mid:'#4988C4',paper:'#F9F7F7',gold:'#F5B83D',red:'#DC2626',cord:'#EF4444',navy:'#112D4E'};
const svg=(w,h,x,z=1)=>`<svg width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" style="position:absolute;left:0;top:0;z-index:${z}" overflow="hidden">${x}</svg>`;
const who=(k,x,y,s,o={},r=0,flip=1)=>`<g transform="translate(${x} ${y}) rotate(${r}) scale(${s*flip} ${s})">${CREW[k](o)}</g>`;
function wall(w,h,lights=[]){
  const st=96,bw=196;let p='',b='';
  for(let y=40,r=0;y<h+st;y+=st,r++){p+=`<path d="M0 ${y}H${w}"/>`;
    for(let x=-bw+(r%2)*bw/2;x<w+bw;x+=bw){p+=`<path d="M${x} ${y}v${st}"/>`;if((Math.round(x*7+r*131)%11+11)%11<2)b+=`<rect x="${x+6}" y="${y+6}" width="${bw-12}" height="${st-12}" rx="8"/>`}}
  return `<defs><radialGradient id="lt"><stop offset="0" stop-color="${C.sky}" stop-opacity=".72"/><stop offset="1" stop-color="${C.sky}" stop-opacity="0"/></radialGradient><radialGradient id="wm"><stop offset="0" stop-color="#BFE0FA" stop-opacity=".78"/><stop offset="1" stop-color="#FFF3C4" stop-opacity="0"/></radialGradient></defs>
<rect width="${w}" height="${h}" fill="${C.wall}"/><g fill="#fff" opacity=".055">${b}</g><g stroke="${C.line}" stroke-width="7" fill="none">${p}</g>${lights.map(([x,y,r,k])=>`<circle cx="${x}" cy="${y}" r="${r}" fill="url(#${k||'lt'})"/>`).join('')}`}
/* the cord: sags between its pins */
const cordPath=(pts,sag)=>pts.map(([x,y],i)=>{if(!i)return`M${x} ${y}`;const[a,b]=pts[i-1];return`Q${(a+x)/2} ${(b+y)/2+sag} ${x} ${y}`}).join('');
const cord=(pts,sag=70,w=18)=>{const d=cordPath(pts,sag);return`<g fill="none" stroke-linecap="round"><path d="${d}" stroke="${C.ink}" stroke-width="${w+8}" opacity=".28" transform="translate(0 16)"/><path d="${d}" stroke="${C.ink}" stroke-width="${w+9}"/><path d="${d}" stroke="${C.cord}" stroke-width="${w}"/><path d="${d}" stroke="#fff" stroke-width="${w/5}" opacity=".35" stroke-dasharray="16 20"/></g>`};
const pin=(x,y,r=24,c=C.cord)=>`<ellipse cx="${x+6}" cy="${y+18}" rx="${r}" ry="${r*.55}" fill="${C.ink}" opacity=".3"/><circle cx="${x}" cy="${y}" r="${r}" fill="${c}" stroke="${C.ink}" stroke-width="7"/><circle cx="${x-r*.3}" cy="${y-r*.35}" r="${r*.26}" fill="#fff" opacity=".85"/>`;
let uid=0;
function photo(x,y,w,rot,bg,inner){const h=w*1.18,i=++uid;return`<g transform="translate(${x} ${y}) rotate(${rot})"><rect x="${-w/2+8}" y="${-h/2+18}" width="${w}" height="${h}" rx="14" fill="${C.ink}" opacity=".3"/><rect x="${-w/2}" y="${-h/2}" width="${w}" height="${h}" rx="14" fill="${C.paper}" stroke="${C.ink}" stroke-width="9"/><clipPath id="c${i}"><rect x="${-w/2+20}" y="${-h/2+20}" width="${w-40}" height="${w*.82}" rx="6"/></clipPath><g clip-path="url(#c${i})"><rect x="${-w/2}" y="${-h/2}" width="${w}" height="${w}" fill="${bg}"/>${inner}</g></g>`}
const mug=(k,w,o={},dy=0)=>who(k,0,w*.62+dy,w/155,o);
const note=(x,y,w,rot,c,t,fs)=>`<g transform="translate(${x} ${y}) rotate(${rot})"><rect x="${-w/2+6}" y="${-w/2+14}" width="${w}" height="${w}" rx="10" fill="${C.ink}" opacity=".3"/><rect x="${-w/2}" y="${-w/2}" width="${w}" height="${w}" rx="10" fill="${c}" stroke="${C.ink}" stroke-width="9"/><text y="${fs*.36}" text-anchor="middle" font-family="B" font-weight="800" font-size="${fs}" fill="${c===C.red?'#fff':C.navy}">${t}</text></g>`;
const qm=AR?'؟':'?';
function phone(name,x,y,w,rot=0,z=3){const h=w*2532/1170,b=w*.026;return`<div style="position:absolute;z-index:${z};left:${x-w/2-b}px;top:${y-b}px;width:${w+2*b}px;height:${h+2*b}px;box-sizing:border-box;background:${C.ink};border-radius:${w*.115}px;padding:${b}px;transform:rotate(${rot}deg);box-shadow:0 ${w*.04}px 0 rgba(5,13,24,.32)"><img src="${SHOTS}/${L}/${name}.png" style="display:block;width:${w}px;height:${h}px;border-radius:${w*.092}px"></div>`}
const text=(t,x,y,w,fs,{c='#fff',a='center',wt=800,lh=1.18,z=6,dir=AR?'rtl':'ltr',sh=true}={})=>`<div style="position:absolute;z-index:${z};left:${x}px;top:${y}px;width:${w}px;font-size:${fs}px;font-weight:${wt};line-height:${lh};color:${c};text-align:${a};direction:${dir};text-wrap:balance;${sh?'text-shadow:0 6px 0 rgba(5,13,24,.42)':''}">${t}</div>`;
const pill=(t,cx,y,fs,bg=C.gold,c=C.navy)=>`<div style="position:absolute;z-index:6;left:${cx-1000}px;width:2000px;top:${y}px;text-align:center"><span style="display:inline-block;direction:${AR?'rtl':'ltr'};background:${bg};color:${c};border:7px solid ${C.ink};border-radius:${fs}px;padding:${fs*.14}px ${fs*.75}px;font-size:${fs}px;font-weight:800;line-height:1.35;box-shadow:0 10px 0 rgba(5,13,24,.32)">${t}</span></div>`;
const band=(t,x,y,w,h,fs,o={})=>`<div style="position:absolute;z-index:6;left:${x}px;top:${y}px;width:${w}px;height:${h}px;display:flex;align-items:center;justify-content:center"><div style="width:100%;font-size:${fs}px;font-weight:800;line-height:1.16;color:${o.c||'#fff'};text-align:center;direction:${AR?'rtl':'ltr'};text-wrap:balance;text-shadow:0 6px 0 rgba(5,13,24,.42)">${t}</div></div>`;
const T=(a,e)=>AR?a:e;
/* n pictures side by side; place(i)=left edge of picture i in reading order; seam(i)=line between i and i+1 */
const strip=(n,w,rtl=AR)=>({place:i=>rtl?(n-1-i)*w:i*w,seam:i=>rtl?(n-1-i)*w:(i+1)*w,d:rtl?-1:1});
const SCENES={
 store(){const W=1080,H=1920,n=8,{place,seam,d}=strip(n,W),w=n*W;
  const caps=[T('مين فينا الإمبوستر؟','Who’s the imposter?'),T('كلكم عارفين الكلمة، إلا واحد','Everyone knows the word but one'),T('لمّح من غير ما تقولها','Hint at it, never say it'),T('شاكك في مين؟','Who do you suspect?'),T('عرفتوا تمسكوه؟','Did you catch them?'),T('موبايل واحد يلف عليكم','Pass one phone around'),T('أو كل واحد من موبايله','Or play on your own phones'),T('مين هيكسب القعدة؟','Who wins the night?')];
  const sh=['imposter_card','word_card','hints','vote','result','pass_phone','waiting_room','podium'];
  const mid=i=>place(i)+W/2,ys=[760,1130,640,1050,700,1180,760],pts=[[AR?w+60:-60,520]];
  for(let i=0;i<7;i++)pts.push([seam(i),ys[i]]);pts.push([mid(7)+d*430,560]);
  let back=wall(w,H,caps.map((_,i)=>[mid(i),900,820,i===0||i===7?'wm':'lt']))+cord(pts,90);
  back+=photo(seam(1),1130+190,400,-6*d,C.gold,mug('box',400,{lx:5*d},-105))+pin(...pts[2]);
  back+=photo(seam(3),1050+190,410,6*d,C.red,mug('imp',410,{lx:-5*d,m:'grin',sweat:1},40))+pin(...pts[4])+`<ellipse cx="${seam(3)}" cy="1230" rx="268" ry="296" fill="none" stroke="${C.gold}" stroke-width="20" stroke-dasharray="1560 90" transform="rotate(-14 ${seam(3)} 1230)"/>`;
  back+=note(seam(4),700+140,300,-7*d,C.gold,qm,250)+pin(...pts[5]);
  back+=photo(seam(6),760+190,390,5*d,'#5B3FA8',mug('round',390,{lx:4*d,m:'smile'},-70))+pin(...pts[7]);
  back+=pin(...pts[1])+pin(...pts[3])+pin(...pts[6]);
  back+=note(seam(2),640+140,290,6*d,'#DBE2EF',qm,240)+pin(...pts[3]);
  back+=photo(seam(0),760+190,390,-5*d,C.mid,mug('pear',390,{lx:-4*d}))+pin(...pts[1]);
  back+=note(seam(5),1180+140,290,-5*d,C.red,qm,240)+pin(...pts[6]);
  let front=who('tall',seam(0),1960,3.1,{lx:-6*d},3*d)+who('box',seam(2),1965,3.2,{lx:6*d},-2*d)+who('round',seam(4),1965,3,{lx:-6*d,m:'smile'},3*d)+who('pear',seam(1),1985,2.7,{lx:5*d},-3*d)+who('tall',seam(5),1975,2.9,{lx:6*d,m:'smile'},-3*d)+who('imp',seam(6),1975,3.1,{lx:6*d,m:'grin'},3*d)+who('pear',seam(3),1990,2.6,{lx:-6*d},4*d);
  front+=who('imp',place(0)+(AR?W-120:120),1975,3.2,{lx:6*d,m:'grin'},-4*d)+who('round',place(7)+(AR?110:W-110),1975,2.8,{lx:-6*d,m:'smile'},-4*d);
  let html=svg(w,H,back,1)+svg(w,H,front,4);
  sh.forEach((s,i)=>{html+=phone(s,mid(i),424,655,0,3)+band(caps[i],place(i)+60,70,W-120,310,i===0?128:106)});
  return[w,H,html]},
 feature(){const w=1024,H=500,m=AR?-1:1,x=v=>AR?w-v:v;const pts=[[-20,30],[x(104),64],[x(925),60],[1044,26]].sort((a,b)=>a[0]-b[0]);
  let b=wall(w,H,[[512,230,520,'lt']])+cord(pts,-34,10);
  b+=photo(x(104),142,144,-7*m,C.mid,mug('pear',144,{lx:4*m}))+pin(x(104),66,12)+photo(x(925),142,144,6*m,C.red,`<text y="40" text-anchor="middle" font-family="B" font-weight="800" font-size="140" fill="#fff">${qm}</text>`)+pin(x(925),62,12);
  b+=who('round',x(120),520,1.42,{lx:7*m})+who('box',x(300),522,1.55,{lx:7*m})+who('pear',x(468),524,1.36,{lx:7*m})+who('tall',x(622),530,1.32,{lx:7*m})+who('imp',x(850),524,1.6,{lx:-7*m,m:'grin'},-3*m);
  return[w,H,svg(w,H,b)+text('Guess Party',200,58,624,104,{dir:'ltr',lh:1})+text(T('مين فينا الإمبوستر؟','Who’s the imposter?'),200,166,624,50,{c:C.gold})]},
};
window.make=(name)=>{const[w,h,html]=SCENES[name]();document.body.innerHTML=`<div style="position:relative;width:${w}px;height:${h}px;overflow:hidden">${html}</div>`;document.title=w+'x'+h};
