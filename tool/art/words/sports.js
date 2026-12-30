/* sports. */
{
const C=(x,y,r,f,w=5)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${f}" ${ST(w)}/>`;
let aN=0;
const aR=(x,y,w,h,r)=>`M${x+r} ${y}H${x+w-r}Q${x+w} ${y} ${x+w} ${y+r}V${y+h-r}Q${x+w} ${y+h} ${x+w-r} ${y+h}H${x+r}Q${x} ${y+h} ${x} ${y+h-r}V${y+r}Q${x} ${y} ${x+r} ${y}Z`;
const aP=(d,f,w)=>`<path d="${d}" fill="${f}" ${w?ST(w):O}/>`;
const aU=(ds,f)=>ds.map(d=>`<path d="${d}" fill="${K}" stroke="${K}" stroke-width="11" stroke-linejoin="round"/>`).join('')+ds.map(d=>`<path d="${d}" fill="${f}"/>`).join('');
const aS=(d,x0)=>{const id='qsp'+aN++;return `<clipPath id="${id}"><path d="${d}"/></clipPath><path d="M${x0} -10Q${x0+5} 50 ${x0} 110H120V-10Z" fill="${SH}" clip-path="url(#${id})"/>`};
const aH=d=>`<path d="${d}" fill="none" stroke="${HI}" stroke-width="4" stroke-linecap="round"/>`;
const aDr=(x,y,s,c,w=4)=>`<path transform="translate(${x} ${y}) scale(${s})" d="M0 -10Q8 2 8 6A8 8 0 0 1 -8 6Q-8 2 0 -10Z" fill="${c}" ${ST(w/s)}/>`;
const aStar=(x,y,s,c)=>`<path transform="translate(${x} ${y}) scale(${s})" d="M0 -12Q2 -2 12 0Q2 2 0 12Q-2 2 -12 0Q-2 -2 0 -12Z" fill="${c}" ${ST(3.5/s)}/>`;
const aFlame=(x,y,s)=>`<g transform="translate(${x} ${y}) scale(${s})"><path d="M0 -16Q15 2 0 16Q-15 2 0 -16Z" fill="#fb923c" ${ST(4.5/s)}/><path d="M0 -2Q7 6 0 13Q-7 6 0 -2Z" fill="#fde047"/></g>`;
const aBub=(x,y,r)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="#e0f7ff" ${ST(4)}/>`;
const aCloud=cs=>cs.map(([x,y,r])=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${K}" stroke="${K}" stroke-width="11"/>`).join('')+cs.map(([x,y,r])=>`<circle cx="${x}" cy="${y}" r="${r}" fill="#fff"/>`).join('');

/* local helpers */
const cp=(x,y,r)=>`M${x-r} ${y}A${r} ${r} 0 1 0 ${x+r} ${y}A${r} ${r} 0 1 0 ${x-r} ${y}Z`;
const ep=(x,y,a,b)=>`M${x-a} ${y}A${a} ${b} 0 1 0 ${x+a} ${y}A${a} ${b} 0 1 0 ${x-a} ${y}Z`;
const clipOf=d=>{const id='qsp'+aN++;return [`<clipPath id="${id}"><path d="${d}"/></clipPath>`,`clip-path="url(#${id})"`]};
/* grid of thin lines clipped to shape d */
const grid=(d,x0,y0,x1,y1,st,col,w=2.5,diag=0)=>{const [c,a]=clipOf(d);let s='';
 if(diag){for(let k=-120;k<240;k+=st)s+=`M${k} 0L${k+120} 120M${k+120} 0L${k} 120`}
 else{for(let x=x0;x<=x1;x+=st)s+=`M${x} ${y0}V${y1}`;for(let y=y0;y<=y1;y+=st)s+=`M${x0} ${y}H${x1}`}
 return c+`<path d="${s}" fill="none" stroke="${col}" stroke-width="${w}" ${a}/>`};
const ballSeams=(cx,cy,r,col='#fff',w=3.5)=>{const [c,a]=clipOf(cp(cx,cy,r));return c+`<path d="M${cx-r*.8} ${cy-r}Q${cx-r*.1} ${cy} ${cx-r*.8} ${cy+r}M${cx+r*.8} ${cy-r}Q${cx+r*.1} ${cy} ${cx+r*.8} ${cy+r}" fill="none" stroke="${col}" stroke-width="${w}" stroke-linecap="round" ${a}/>`};

/* 1 squash */
const squash=(()=>{
 const hd=ep(50,32,17,26),inner=ep(50,32,11,20);
 const [c,a]=clipOf(inner);
 let sg='';for(let k=-8;k<=8;k+=5.5)sg+=`M${50+k} 8V58M30 ${32+k}H70`;
 const rk=`<g transform="rotate(-38 50 60)">`+aP('M37 54L47 70H53L63 54Z','#2563eb',5)+aP(hd,'#2563eb')+aS(hd,56)+aP(inner,'#e0f2fe',3.5)+c+`<path d="${sg}" fill="none" stroke="#64748b" stroke-width="2.5" ${a}/>`+aH('M37 20Q35 30 38 40')+aP(aR(44,66,12,30,5),'#ef4444',5)+`<path d="M44 76L56 80M44 84L56 88" stroke="${K}" stroke-width="3.5" fill="none"/></g>`;
 return ln('M54 46H98','#ef4444',6,7)+rk+C(80,28,14,'#1f2937',5)+`<circle cx="86" cy="26" r="3" fill="#fde047"/><circle cx="82" cy="36" r="3" fill="#fde047"/>`+aH('M70 22Q72 18 77 16').replace(HI,'#94a3b8');
})();

/* 2 pool table corner, striped ball and eight ball */
const billiards=(()=>{
 const table='M7 22Q7 12 18 12H75L94 31V86Q94 91 88 91H26L7 75Z';
 const cloth='M21 26H75L94 42V77H30L21 68Z';
 const eight=cp(48,55,18.5), stripe=cp(70,42,13.5);
 const [clip,mask]=clipOf(stripe);
 return aP(table,'#c97a35')+aS(table,81)+aP(cloth,'#21bf62',4.5)+aS(cloth,81)+
 aP('M8 74L26 90H88Q94 90 94 85V77H30L21 68Z','#a6572e',4.5)+
 aP('M7 26Q7 15 17 13Q13 19 14 27L14 65L8 73Z','#e6a660',3.5)+
 aP('M19 32Q16 27 20 22Q25 17 33 21Q37 24 33 29Q28 36 19 32Z',K,3.5)+
 aH('M41 19H62')+
 aP(stripe,'#fff',5)+clip+`<path d="M52 44Q72 36 85 37V47Q67 47 52 54Z" fill="#fbc928" ${mask}/><path d="${stripe}" fill="none" ${ST(4.5)}/>`+
 aH('M63 34L68 32')+
 aP(eight,'#233044')+aS(eight,56)+C(48,55,10.5,'#fff',3.5)+
 `<path d="M48 54C42 53 44 48 48 48C52 48 54 53 48 54C41 56 43 62 48 62C53 62 55 56 48 54Z" fill="none" ${ST(2.8)}/>`+
 aH('M34 49Q35 45 39 43')+
 aP('M76 73L101 89Q104 91 101 95Q99 98 95 96L71 76Z','#efb760',5)+
 aP('M72 70L84 77L80 82L70 75Q68 72 72 70Z','#e5edf6',4)+
 `<path d="M71 72L73 74" fill="none" stroke="#2563eb" stroke-width="3.5" stroke-linecap="round"/>`;
})();

/* 3 bowling ball striking three pins */
const bowling=(()=>{
 const pin=(transform)=>{
  const body='M-7 19C-12 5 -5 -3 -4 -13Q-8 -20 -7 -25Q-6 -32 0 -32Q6 -32 8 -26Q9 -20 5 -13C6 -3 14 5 9 18Q7 23 1 23H-1Q-5 23 -7 19Z';
  const [clip,mask]=clipOf(body);
  return `<g transform="${transform}">`+clip+
   `<g ${mask}><path d="${body}" fill="#fff"/><path d="M-11 -17H11V-12H-11ZM-11 -8H11V-3H-11Z" fill="#ef4444"/><path d="M2 -32Q6 -24 2 -13Q6 4 5 11Q4 21 0 23H13V-32Z" fill="${SH}"/></g><path d="${body}" fill="none" ${O}/>`+
   aH('M-4 7Q-5 10 -4 14')+'</g>';
 };
 const ball=cp(29,67,23);
 const burst='M62 50L65 61L80 57L72 69L82 77L69 78L65 89L58 79L46 82L51 71L44 61L57 63Z';
 return pin('translate(45 39) rotate(-13)')+
 pin('translate(67 37) rotate(7)')+
 pin('translate(79 48) rotate(28)')+
 aP(burst,'#fde047',4.5)+
 aP(ball,'#6352e8')+aS(ball,39)+
 `<path d="M12 78Q34 82 49 65" fill="none" stroke="#a89aff" stroke-width="5"/>`+
 [[23,56],[35,55],[30,66]].map(([x,y])=>C(x,y,3.5,K,3.5)).join('')+
 aH('M12 65Q14 57 19 53');
})();

/* 4 ice skate */
const skate=(()=>{
 const boot='M20 8H46Q48 8 48 12V44Q48 50 56 53Q82 58 87 66Q90 74 82 74H20Q14 74 14 68V14Q14 8 20 8Z';
 const blade=aR(8,84,86,7,3.5);
 return `<path d="M0 0" />`+
 aP(aR(4,92,92,7,3.5),'#7dd3fc',4)+
 aP(aR(24,72,8,14,2),'#94a3b8',4)+aP(aR(66,72,8,14,2),'#94a3b8',4)+
 aP('M8 84H92Q96 84 92 88Q90 90 84 90H8Q4 90 8 84Z','#cbd5e1')+aP(aR(8,82,84,7,3),'#cbd5e1',4)+
 aP(boot,'#fff')+aS(boot,36)+
 aP(aR(14,8,34,11,4),'#2563eb',4)+
 ln('M48 38L58 34M48 46L62 42M50 53L68 49','#2563eb',3.5,5).replace(/stroke-width="[\d.]+" stroke-linecap/,'stroke-width="3.5" stroke-linecap')+
 aP('M14 60H60Q66 62 80 64Q88 66 87 72H14Z','#cbd5e1',4)+aH('M20 24V50')+
 ln('M78 14V34M69 19L87 29M87 19L69 29','#7dd3fc',3.5,5);
})();

/* 5 mountain climbing */
const climb=(()=>{
 const m='M2 94L50 10L98 94Z';
 return aP(m,'#64748b')+aS(m,56)+
 aP('M50 10L34 38L40 36L45 46L52 36L59 46L64 38Z','#f8fafc',4)+
 aP('M18 94L38 60L50 76L66 56L82 94Z','#475569',4).replace('#475569','#94a3b8')+
 ln('M76 96L82 48','#92400e',5,7)+ln('M66 52Q80 42 96 56','#cbd5e1',6,7)+
 `<path d="M24 80H44V94H24Z" fill="none"/>`+
 ln('M28 74Q28 66 36 66Q44 66 44 74V86Q44 94 36 94Q28 94 28 86Z','#e2e8f0',4,6)+
 ln('M44 80Q60 92 80 76','#ef4444',4,6);
})();

/* 6 tennis */
const tennis=(()=>{
 const hd=ep(50,30,24,28),inn=ep(50,30,18,22);
 const rk=`<g transform="rotate(35 50 60)">`+aP('M33 50Q42 62 46 72H54Q58 62 67 50Z','#ef4444',5)+aP(hd,'#ef4444')+aS(hd,62)+aP(inn,'#f1f5f9',3.5)+grid(inn,28,6,72,56,6.5,'#94a3b8',2.5)+aH('M34 14Q28 26 31 40')+aP(aR(45,70,10,24,4),'#1e3a8a',5)+`<path d="M45 78L55 81M45 86L55 89" stroke="#60a5fa" stroke-width="3.5"/></g>`;
 const b=cp(74,76,17);
 return rk+aP(b,'#bef264')+aS(b,84)+ballSeams(74,76,17)+aH('M64 66Q66 62 70 60').replace(HI,'#fff');
})();

/* 7 table tennis */
const pingpong=(()=>{
 const net=aR(4,62,92,34,4);
 const bat=`<g transform="rotate(-25 44 50)">`+aP(aR(38,58,12,30,5),'#f59e0b',5)+`<path d="M38 70H50" stroke="${K}" stroke-width="3.5"/>`+C(44,38,27,'#f59e0b',6)+C(44,38,21,'#ef4444',3.5)+aS(cp(44,38,21),50)+aH('M30 30Q32 24 38 20')+'</g>';
 return aP(net,'#e2e8f0')+grid(net,8,70,96,94,7,'#64748b',2.5)+aP(aR(4,58,92,10,4),'#fff',4)+aP(aR(2,56,7,40,3),'#475569',4)+aP(aR(91,56,7,40,3),'#475569',4)+bat+
 aP(cp(80,28,12),'#fff')+aS(cp(80,28,12),86)+aH('M74 24Q76 20 80 19');
})();

/* 8 running shoe and stopwatch */
const running=(()=>{
 const upper='M9 72Q12 65 27 61L39 56Q48 49 49 40L52 29Q54 25 60 28L69 36Q76 39 83 32L90 27Q94 26 95 32L97 53Q96 58 91 60L22 85Q9 87 9 72Z';
 const sole='M8 74Q13 81 25 77L54 66L64 59L95 48Q99 47 99 54L98 62L68 74L59 74L26 89Q11 95 6 85Q4 81 8 74Z';
 const watch=cp(81,11,12);
 return ln('M78 78L94 72M55 93L70 87M81 91L98 84','#38bdf8',3.5,6.5)+
 aP(upper,'#fb7b25')+aS(upper,78)+
 aP('M48 43L53 29Q55 25 61 29L69 36L63 47L53 55L39 59Z','#2563eb',4)+
 aP('M11 70Q18 63 26 62L34 68L20 76L10 77Z','#fde047',4)+
 aP('M78 53L81 40Q89 37 94 32L97 50Z','#fde047',4)+
 aP(sole,'#f8fafc')+aS(sole,76)+
 `<path d="M18 86L23 83M32 83L37 79M72 68L78 65M86 62L91 59" fill="none" ${ST(3.5)}/><path d="M52 36L60 40M49 44L57 48M43 51L51 55" stroke="white" stroke-width="4.5" stroke-linecap="round"/>`+
 aH('M29 63L36 60')+
 aP(aR(76,-4,10,7,2),'#fde047',3.5)+aP(watch,'#14b8a6',4.5)+C(81,11,8,'#fff',3.5)+
 `<path d="M81 6V11L85 13" fill="none" ${ST(3.5)}/>`;
})();

/* 9 gymnastics */
const gym=(()=>{
 const ring=x=>`<circle cx="${x}" cy="52" r="14" fill="none" stroke="${K}" stroke-width="12"/><circle cx="${x}" cy="52" r="14" fill="none" stroke="#d97706" stroke-width="6"/><path d="M${x-12} 46A14 14 0 0 1 ${x-4} 40" fill="none" stroke="#fcd34d" stroke-width="3" stroke-linecap="round"/>`;
 const bd='M4 96L16 76H92L98 96Z';
 return aP(aR(6,2,88,10,5),'#94a3b8',5)+
 ln('M26 10V38','#fef3c7',5,6)+ln('M74 10V38','#fef3c7',5,6)+
 aP(aR(21,20,10,9,2),'#facc15',3.5)+aP(aR(69,20,10,9,2),'#facc15',3.5)+
 ring(26)+ring(74)+
 aP(bd,'#2563eb')+aS(bd,80)+aP('M16 76H92L96 84H10Z','#ef4444',4)+
 `<path d="M28 86V94M50 86V94M72 86V94" stroke="${K}" stroke-width="3.5" stroke-linecap="round"/>`;
})();

/* 10 golf */
const golf=(()=>{
 const g='M2 98V68Q30 58 56 64Q80 70 98 58V98Z';
 return aP(g,'#22c55e')+aS(g,60)+aP('M18 50H36Q34 62 30 62V72H24V62Q20 62 18 50Z','#ef4444',4)+
 `<ellipse cx="74" cy="72" rx="13" ry="5.5" fill="${K}" stroke="#15803d" stroke-width="3.5"/>`+
 ln('M74 68V12','#fff',4,6)+aP('M76 12L97 20L76 29Z','#ef4444',4.5)+
 aP(cp(27,40,14),'#fff')+aS(cp(27,40,14),36)+
 `<circle cx="22" cy="36" r="2.4" fill="#cbd5e1"/><circle cx="31" cy="34" r="2.4" fill="#cbd5e1"/><circle cx="26" cy="45" r="2.4" fill="#cbd5e1"/><circle cx="35" cy="43" r="2.4" fill="#cbd5e1"/>`+
 ln('M10 86Q14 80 16 84M46 90Q50 82 52 88','#16a34a',3.5,5);
})();

/* 11 loaded barbell with chalk puffs */
const lift=(()=>{
 const dustLeft='M27 85Q25 81 32 79Q33 73 39 75Q44 74 47 79Q53 79 52 84Q51 89 44 89H34Q29 89 27 85Z';
 const dustRight='M57 94Q55 90 60 87Q61 82 67 83Q72 81 75 87Q80 88 78 94Q77 97 71 97H64Q59 97 57 94Z';
 const shaft='M6 44Q27 44 41 49Q50 52 59 49Q75 44 94 44L96 53Q75 53 59 57Q50 60 41 57Q24 53 4 53Z';
 const stack=transform=>{
  const red=aR(8,16,10,64,4), blue=aR(17,22,11,51,4), yellow=aR(27,33,9,31,3);
  return `<g transform="${transform}">`+aP(yellow,'#fde047',4.5)+
   aP(blue,'#2563eb',5)+aP(red,'#ef4444')+aS(red,15)+
   aH('M12 24V38M23 28V37')+'</g>';
 };
 return aP(dustLeft,'#fff',4.5)+aP(dustRight,'#fff',4.5)+
 aS(dustLeft,44)+aS(dustRight,75)+
 aP(shaft,'#cbd5e1')+
 `<path d="M44 52Q50 54 56 52" fill="none" stroke="#fff" stroke-width="3.5" stroke-linecap="round"/>`+
 aP(aR(1,40,10,16,4),'#94a3b8',5)+aP(aR(89,40,10,16,4),'#94a3b8',5)+
 stack('translate(0 0)')+stack('translate(100 0) scale(-1 1)');
})();

/* 12 surfing */
const surf=(()=>{
 const w='M0 98V52Q4 22 34 12Q62 4 84 20Q98 32 94 54Q88 40 74 40Q58 40 52 54Q46 70 60 82Q72 92 100 92V98Z';
 const bd='M0 -36Q13 -18 13 4Q13 30 0 38Q-13 30 -13 4Q-13 -18 0 -36Z';
 return aP(w,'#38bdf8')+aS(w,60)+
 `<path d="M10 62Q16 40 34 30Q50 24 66 30" fill="none" stroke="#0ea5e9" stroke-width="5" stroke-linecap="round"/>`+
 aCloud([[88,50,6],[80,36,7],[68,28,6]]).replace(/stroke-width="11"/g,'stroke-width="9"')+
 aH('M16 80Q22 72 34 70')+
 `<g transform="translate(40 58) rotate(28)">`+aP('M-5 34L-10 46Q0 42 5 38Z','#1e3a8a',4)+aP(bd,'#facc15',6)+aS(bd,4)+`<path d="M0 -26V30" stroke="#ef4444" stroke-width="5" stroke-linecap="round"/></g>`+
 aH('M28 52Q30 44 38 38');
})();

/* 13 horse jumping a rail */
const saddle=(()=>{
 const mane='M47 22Q61 6 75 20Q86 29 85 45L94 54L87 56L95 67L83 67L86 76L60 74Z';
 const head='M76 77Q68 61 60 53Q53 64 39 60L24 66Q16 69 11 62L6 54Q4 49 10 44L27 31Q30 25 34 22L34 8Q35 4 39 8L48 18L50 9Q51 5 55 9Q65 19 65 28Q65 43 78 51L84 76Z';
 const muzzle='M9 45Q19 44 26 53L31 63L23 66Q16 69 11 62L6 54Q4 49 9 45Z';
 const post=x=>aP(aR(x,64,11,30,2),'#ef4444')+aP(aR(x-3,90,17,6,2),'#94a3b8',4);
 const rail=aR(6,73,88,12,3);
 const [clip,mask]=clipOf(rail);
 return aP(mane,'#693524')+aP(head,'#d18448')+aS(head,61)+aP(muzzle,'#f5b87b',3.5)+
 aH('M29 38L34 32')+`<path d="M38 13L41 18" ${ST(3.5)}/><ellipse cx="41" cy="34" rx="4.3" ry="3.4" fill="${K}"/><path d="M12 53L15 51M15 60L19 59" fill="none" ${ST(3.5)}/>`+
 ln('M34 23Q47 20 58 25M56 24Q49 43 33 54M21 39Q31 45 35 54','#ef4444',4,7)+
 ln('M33 54Q57 69 79 44','#ef4444',4,7)+C(33,54,4.6,'#fde047',3.5)+
 post(6)+post(83)+clip+`<path d="${rail}" fill="#fff"/><path d="M14 70h12L37 88H25ZM39 70h12L62 88H50ZM64 70h12L87 88H75Z" fill="#ef4444" ${mask}/><path d="${rail}" fill="none" ${O}/>`;
})();

/* 14 archery */
const archery=(()=>{
 let t='';[[31,'#fff'],[25,'#1f2937'],[19,'#2563eb'],[13,'#ef4444'],[7,'#fde047']].forEach(([r,c],i)=>{t+=`<circle cx="64" cy="48" r="${r}" fill="${c}" ${i?ST(3.5):O}/>`});
 return ln('M64 70L50 96M64 70L78 96','#92400e',5,7)+
 ln('M30 6Q8 22 10 50Q8 78 30 94','#92400e',6,7)+ln('M30 6V94','#fef3c7',2.5,4)+aP(aR(6,42,10,16,4),'#ef4444',4)+
 t+aS(cp(64,48,31),70).replace('fill="'+SH+'"','fill="'+SH+'"')+
 ln('M64 48L34 22','#fde68a',4,6)+aP('M34 22L26 14L36 14L40 18Z','#ef4444',3.5)+aP('M34 22L24 28L30 18Z','#ef4444',3.5);
})();

/* 15 swimming */
const swim=(()=>{
 const cap='M10 54Q6 6 50 6Q94 6 90 54Q50 44 10 54Z';
 const lens=x=>aP(cp(x,66,15),'#38bdf8',5);
 return aP(cap,'#ec4899')+aS(cap,70)+`<path d="M18 40Q50 28 82 40" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round"/>`+aH('M22 30Q24 18 38 12')+
 ln('M4 66H96','#1f2937',5,7)+
 lens(30)+lens(70)+aP('M44 62Q50 56 56 62','none',4.5)+aH('M22 62Q25 57 31 56')+aH('M62 62Q65 57 71 56')+
 ln('M4 90H96','#94a3b8',2.5,5)+[10,26,42,58,74,90].map((x,i)=>C(x,90,6,['#ef4444','#fff','#2563eb'][i%3],3.5)).join('');
})();

/* 16 cycling */
const cycling=(()=>{
 const wheel=x=>`<circle cx="${x}" cy="72" r="20" fill="#e0f2fe" ${ST(5)}/><circle cx="${x}" cy="72" r="14" fill="none" stroke="#2563eb" stroke-width="3.5"/><path d="M${x} 58V86M${x-14} 72H${x+14}M${x-10} 62L${x+10} 82M${x+10} 62L${x-10} 82" stroke="#64748b" stroke-width="2.5"/><circle cx="${x}" cy="72" r="4" fill="#facc15" ${ST(3.5)}/>`;
 const fr='M22 72L46 74L40 48L66 48L46 74M22 72L40 48M66 48L78 72';
 let cells='';const fx=54,fy=4,cw=6,ch=6.5;for(let i=0;i<6;i++)for(let j=0;j<3;j++)if((i+j)%2==0)cells+=`M${fx+i*cw} ${fy+j*ch}h${cw}v${ch}h-${cw}z`;
 const fl=aR(54,4,36,19.5,2),[c,a]=clipOf(fl);
 return ln('M90 2V62','#e2e8f0',4,6)+
 aP(fl,'#fff',4)+c+`<path d="${cells}" fill="${K}" ${a}/>`+
 wheel(22)+wheel(78)+
 `<path d="${fr}" fill="none" stroke="${K}" stroke-width="11" stroke-linejoin="round" stroke-linecap="round"/><path d="${fr}" fill="none" stroke="#ef4444" stroke-width="5" stroke-linejoin="round" stroke-linecap="round"/>`+
 ln('M40 48L42 40','#475569',4,6)+aP(aR(32,34,22,7,3.5),'#1f2937',4)+
 ln('M66 48L69 38H76Q85 38 85 46Q85 53 77 53','#475569',4,6)+
 aP('M4 32Q4 8 20 8Q36 8 36 32Z','#facc15',5)+aP(aR(2,27,36,8,4),'#ea580c',4)+`<path d="M14 12V24M24 12V24" stroke="${K}" stroke-width="3.5" stroke-linecap="round"/>`;
})();

/* 17 chess */
const chess=(()=>{
 const square=9.4,brd=aR(3,78,94,2*square,4),[c,a]=clipOf(brd);
 const checks=Array.from({length:10},(_,i)=>`M${(3+i*square).toFixed(1)} ${i%2?87.4:78}h${square}v${square}h-${square}Z`).join('');
 const kn='M60 74Q62 56 68 48Q56 48 52 38L62 20L64 8L72 16Q92 20 92 44Q90 60 92 74Z';
 const queen='M19 73Q24 57 22 43H38Q36 57 41 73Z';
 const crown='M17 39L12 15L23 24L30 7L37 24L48 15L43 39Z';
 return aP(brd,'#f6d79c')+c+`<path d="${checks}" fill="#573426" ${a}/>`+`<path d="${brd}" fill="none" ${ST(5)}/>`+
 aP(aR(8,70,44,9,4),'#fff1cf',5)+aP(queen,'#fff1cf')+aS(queen,34)+aH('M27 53L26 63')+
 aP(crown,'#fff1cf')+`<path d="M43 20L47 17L43 38H34L37 26Z" fill="${SH}"/>`+
 [[12,14],[30,7],[48,14]].map(([x,y])=>C(x,y,3.6,'#facc15',3.5)).join('')+
 aP(aR(15,37,30,9,4),'#facc15',4.5)+
 aP(aR(54,70,42,9,4),'#475569',5)+aP(kn,'#475569')+aS(kn,76)+aP('M68 48Q80 52 88 48','none',3.5).replace('fill="none"','fill="none"')+
 `<circle cx="70" cy="28" r="3" fill="#fff" stroke="${K}" stroke-width="2"/>`+`<path d="M78 24Q88 30 86 46M74 20Q84 22 84 30" fill="none" stroke="#94a3b8" stroke-width="3.5" stroke-linecap="round"/>`+aH('M58 40L64 28');
})();

/* 18 scuba */
const scuba=(()=>{
 const fin=(x,r)=>{const d='M-7 0H7L9 12L19 38Q22 46 14 46H-14Q-22 46 -19 38L-9 12Z';return `<g transform="translate(${x} 52) rotate(${r})">`+aP(d,'#facc15')+aS(d,4)+aP('M-7 0H7L9 14H-9Z','#ea580c',4)+`<path d="M-4 20V38M4 20V38" stroke="${K}" stroke-width="3" stroke-linecap="round"/></g>`};
 return fin(22,8)+fin(50,-8)+
 ln('M80 54Q82 70 72 76Q66 86 76 94','#475569',5,7)+aP(cp(76,93,5),'#94a3b8',3.5)+
 aP(aR(68,38,24,16,7),'#facc15',5)+`<path d="M74 46H86" stroke="${K}" stroke-width="3.5" stroke-linecap="round"/>`+
 aBub(80,20,6)+aBub(90,8,4.5)+aBub(72,6,4)+
 aP(aR(4,8,64,38,14),'#f97316')+aS(aR(4,8,64,38,14),52)+aP(aR(11,14,50,24,9),'#7dd3fc',4)+aP('M26 46Q36 56 46 46Z','#1f2937',4)+aH('M18 22Q20 19 28 19');
})();

/* 19 karate */
const karate=(()=>{
 const j='M30 8Q50 20 70 8L96 36L86 54L76 44V72H24V44L14 54L4 36Z';
 return aP(j,'#fff')+aS(j,64)+
 `<path d="M30 8L50 44L62 20M70 8L52 56" fill="none" stroke="${K}" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"/>`+
 aP('M30 8Q50 20 70 8L62 20L50 44Z','#e2e8f0',4)+
 `<path d="M10 46L20 52M90 46L80 52" stroke="${K}" stroke-width="3.5" stroke-linecap="round"/>`+
 ln('M45 62L38 76M55 62L64 76','#1f2937',5,6)+aP(aR(22,54,56,11,3),'#1f2937',5)+aP(aR(44,52,13,15,4),'#374151',4)+
 aP('M2 86L38 82L44 90L38 94L44 99L2 99Z','#d97706',4.5)+aP('M98 84L62 86L58 92L64 95L58 99L98 99Z','#fbbf24',4.5)+
 `<path d="M10 90H28M80 92H92" stroke="#92400e" stroke-width="2.5" stroke-linecap="round"/>`+
 aH('M14 40L8 36').replace(HI,'#cbd5e1');
})();

/* 20 basketball */
const basket=(()=>{
 const net='M18 52L32 94Q50 99 68 94L82 52Z',ball=cp(50,30,23);
 return aP(aR(6,0,0,0,0),'none',0).replace(/.*/,'')+
 aP(net,'#f8fafc',4)+grid(net,0,0,100,100,9,'#94a3b8',3,1)+`<path d="${net}" fill="none" ${ST(4)}/>`+
 `<path d="M16 50A34 8 0 0 1 84 50" fill="none" ${ST(11)}/><path d="M16 50A34 8 0 0 1 84 50" fill="none" stroke="#dc2626" stroke-width="5" stroke-linecap="round"/>`+
 aP(ball,'#f97316')+aS(ball,60)+`<path d="M50 7V53M27 30H73" fill="none" stroke="${K}" stroke-width="3.5"/>`+
 (()=>{const [c,a]=clipOf(ball);return c+`<path d="M34 10Q46 30 34 52M66 10Q54 30 66 52" fill="none" stroke="${K}" stroke-width="3.5" ${a}/>`})()+
 `<path d="M16 50A34 8 180 0 0 84 50" fill="none" ${ST(11)}/><path d="M16 50A34 8 0 0 0 84 50" fill="none" stroke="#dc2626" stroke-width="5" stroke-linecap="round"/>`+
 aH('M34 18Q36 14 42 11');
})();

/* 21 three-panel volleyball over a net */
const volley=(()=>{
 const net='M5 75Q49 80 95 75V92Q51 99 5 92Z';
 const tape='M5 69Q49 74 95 69V77Q50 83 5 77Z';
 const ball=cp(50,36,32.5);
 const [clip,mask]=clipOf(ball);
 return aP(net,'#c8def5')+grid(net,6,77,95,95,9,'#69819d',3)+
 aP(tape,'#fff',5)+
 aP(aR(3,69,6,25,3),'#94a3b8',4)+aP(aR(91,69,6,25,3),'#94a3b8',4)+
 clip+`<g ${mask}><path d="${ball}" fill="#fff"/>
 <path d="M24 4Q47 13 50 35Q31 44 31 70L12 55L9 17Z" fill="#2563eb"/>
 <path d="M50 35Q68 25 86 40L87 63L68 76L31 70Q31 44 50 35Z" fill="#fde047"/>
 <path d="M24 4Q47 13 50 35Q68 25 86 40M50 35Q31 44 31 70" fill="none" ${ST(4.5)}/>
 <path d="M17 18Q34 20 40 34M46 68Q46 50 57 44Q65 40 78 48" fill="none" stroke="white" stroke-width="3.5" stroke-linecap="round"/>
 </g>`+aS(ball,65)+`<path d="${ball}" fill="none" ${O}/>`+aH('M46 11Q52 10 58 12');
})();

/* 22 football in goal */
const football=(()=>{
 const net=aR(8,12,88,82,0);
 const pent=(cx,cy,r,rot)=>{let p=[];for(let i=0;i<5;i++){const t=(rot+i*72-90)*Math.PI/180;p.push([cx+r*Math.cos(t),cy+r*Math.sin(t)])}return p};
 const dd=p=>'M'+p.map(q=>q[0].toFixed(1)+' '+q[1].toFixed(1)).join('L')+'Z';
 const cx=58,cy=62,R=28,b=cp(cx,cy,R),[c,a]=clipOf(b);
 let patches='',lines='';
 const cen=pent(cx,cy,10,0);
 for(let i=0;i<5;i++){const t=(i*72-90)*Math.PI/180;const px=cx+Math.cos(t)*R*1.02,py=cy+Math.sin(t)*R*1.02;
  patches+=`<path d="${dd(pent(px,py,10,i*72+36))}" fill="${K}" stroke="${K}" stroke-width="2" stroke-linejoin="round"/>`;
  lines+=`M${cen[i][0].toFixed(1)} ${cen[i][1].toFixed(1)}L${(cx+Math.cos(t)*R*.62).toFixed(1)} ${(cy+Math.sin(t)*R*.62).toFixed(1)}`}
 return aP(net,'#dbeafe',0).replace(/stroke="[^"]*"[^/]*/,'')+grid(net,8,12,96,94,10,'#94a3b8',2.5,1)+
 aP(b,'#fff')+c+`<path d="${lines}" fill="none" stroke="${K}" stroke-width="3.5" stroke-linecap="round" ${a}/><g ${a}>${patches}</g>`+
 `<path d="${dd(cen)}" fill="${K}" stroke="${K}" stroke-width="3" stroke-linejoin="round"/>`+aS(b,70)+`<path d="${b}" fill="none" ${O}/>`+
 `<path d="M4 8H96" ${ST(12)}/><path d="M8 4V98" ${ST(12)}/>`+
 `<path d="M4 8H96" stroke="#fff" stroke-width="6" stroke-linecap="round"/><path d="M8 4V98" stroke="#fff" stroke-width="6" stroke-linecap="round"/>`;
})();

/* 23 handball grip in front of a striped goal */
const handball=(()=>{
 const net='M46 32H94V88H46Z';
 const frame='M44 26H91Q96 26 96 31V88H86V36H44Q40 36 40 31Q40 26 44 26Z';
 const [fc,fm]=clipOf(frame);
 const ball=cp(37,35,22);
 const [bc,bm]=clipOf(ball);
 const hand='M23 90L15 77Q9 68 11 56L14 45Q16 39 22 41Q27 43 25 49L23 56Q30 53 37 52L44 45L44 33Q43 27 48 25Q54 23 56 29L56 34L55 43L60 37Q61 31 66 32Q72 33 69 40L65 49L70 44Q74 40 78 44Q81 47 77 52L70 61L67 65L73 62Q79 59 81 64Q83 69 77 72L66 80Q59 88 43 89L37 96Z';
 return aP(net,'#e0f2fe',4)+grid(net,46,32,94,88,10,'#8499ae',3)+
 fc+`<path d="${frame}" fill="#fff"/><path d="M42 24H54V38H42ZM65 24H77V38H65ZM86 24H98V40H86ZM84 49H98V61H84ZM84 72H98V83H84Z" fill="#ef4444" ${fm}/><path d="${frame}" fill="none" ${O}/>`+
 ln('M10 12L18 8M5 26L12 22','#38bdf8',3.5,6.5)+
 bc+`<g ${bm}><path d="${ball}" fill="#ef4444"/><path d="M39 11Q48 31 19 48L27 61L62 57L64 17Z" fill="#2563eb" ${ST(3.5)}/><path d="M12 29Q30 29 39 48L27 62L8 54Z" fill="#fde047" ${ST(3.5)}/></g><path d="${ball}" fill="none" ${O}/>`+
 aH('M24 24Q27 20 32 19')+aP(hand,'#ffbd7c')+aS(hand,66)+
 `<path d="M55 43L49 51M65 49L60 56M67 65L62 68M23 56Q28 60 28 67M35 63Q41 60 48 64" fill="none" ${ST(3.5)}/>`+
 aH('M18 59Q17 65 20 69');
})();

/* 24 wrestling boots on a competition mat */
const wrestle=(()=>{
 const mat=ep(50,78,45,17);
 const boot=(transform,color,panel)=>{
  const body='M22 6Q22 2 28 2H45Q50 2 50 8L48 43Q48 52 43 58H12Q4 58 5 51Q6 46 13 44L20 36Z';
  return `<g transform="${transform}">`+aP(body,color)+aS(body,41)+
   aP('M22 7Q24 2 29 2H36L33 37L21 47L14 42L20 36Z',panel,3.5)+
   aP('M6 52Q16 54 27 52L48 49Q49 58 44 61H13Q5 61 6 52Z','#eef6ff',4.5)+
   `<path d="M25 11L37 13M24 20L35 22M22 29L33 31" stroke="white" stroke-width="4" stroke-linecap="round"/><path d="M36 46Q42 43 43 37" fill="none" ${ST(3.5)}/>`+aH('M11 48L16 46')+'</g>';
 };
 return aP('M5 78H95V83C95 93 75 98 50 98S5 93 5 83Z','#2563eb')+
 aP(mat,'#38bdf8')+aP(ep(50,78,33,12),'#fde047',4)+aP(ep(50,79,12,5),'#fb923c',3.5)+
 boot('translate(100 7) scale(-1 1)','#2563eb','#38bdf8')+
 boot('translate(2 10) rotate(-7 28 36)','#ef4444','#fb7185');
})();

/* 25 boxing gloves and impact burst */
const boxing=(()=>{
 const glove=(transform,color)=>{
  const body='M12 55C4 52 2 41 4 31Q8 12 31 10Q51 9 58 23Q64 34 58 47Q56 54 51 61L49 69L20 70L17 61Q13 62 12 55Z';
  const thumb='M18 56Q10 52 9 44Q8 34 15 33Q23 32 26 44L31 51';
  const cuff='M18 64Q32 68 51 62L53 78Q53 83 48 84L26 87Q21 88 20 83Z';
  return `<g transform="${transform}">`+aP(body,color)+aS(body,43)+
   `<path d="${thumb}" fill="#dc2626" ${ST(4)}/><path d="M28 52Q43 54 55 45" fill="none" ${ST(4)}/>`+
   aP(cuff,'#fff')+aS(cuff,43)+
   `<path d="M34 67L38 83" fill="none" ${ST(3.5)}/><path d="M30 73L42 71M32 79L43 77" stroke="#2563eb" stroke-width="3.5" stroke-linecap="round"/>`+
   aH('M20 22Q26 17 34 17')+'</g>';
 };
 const burst='M22 6L28 20L44 17L37 29L48 40L32 39L28 52L19 41L5 47L10 33L1 23L17 22Z';
 return aP(burst,'#fde047',4.5)+
 glove('translate(34 -5) rotate(22 33 50)','#ed3339')+
 glove('translate(3 16) rotate(-14 33 50)','#ff474d');
})();

add(
['78e40faf-dbb6-4d4f-8cd9-dd96325d46eb','اسكواش',squash],
['dfc49b92-99cb-4d2e-ba7c-ee718ab3f633','بلياردو',billiards],
['3452494f-ae72-46ba-8164-26d06475ecc8','بولينج',bowling],
['734858a4-f05b-4347-942a-e0e0ed2df0fa','تزلج على الجليد',skate],
['ee2b745a-3a20-4137-b196-d29d5695c225','تسلق الجبال',climb],
['6ff52d93-a598-407d-a9f8-4b71a7f12484','تنس',tennis],
['cb48856b-5ce8-416e-a1e3-b4bf9e086dc4','تنس طاولة',pingpong],
['3004c580-b52b-49b8-af5e-4fdffd7b64cf','جري',running],
['572e63dd-31d8-411f-a714-0e24be583442','جمباز',gym],
['846d56fc-af25-450d-835a-cee1eae5841d','جولف',golf],
['78326026-0690-4035-9dbf-92be9c2b570b','رفع أثقال',lift],
['ba42b88b-67d5-4125-b966-a74af3b8dced','ركوب الأمواج',surf],
['70eab16c-395e-4249-848b-aca58a2da315','ركوب الخيل',saddle],
['b86d7e5f-7cd7-41a1-a7a5-89b858cdce94','رماية',archery],
['f8139ed0-0250-47dd-a845-aa58149fb9f7','سباحة',swim],
['205b7975-e627-4b39-8bf4-f89b2192396e','سباق دراجات',cycling],
['5bb0eed0-dfd5-4a09-bfce-751448248dfa','شطرنج',chess],
['1dcaee45-bb47-40dc-9321-db0f490f4e58','غطس',scuba],
['880727a1-10b7-46ec-8824-93b22ab6669e','كاراتيه',karate],
['73bb0f64-3c78-4d90-b7ba-62aea00726bc','كرة السلة',basket],
['4dbaba03-fe57-40fa-9084-e3d8244edd9d','كرة الطائرة',volley],
['29ec38bf-9f39-4920-80b6-eb5394c917ea','كرة القدم',football],
['8535c994-ba82-4fb4-9e7e-1098cbd3961a','كرة اليد',handball],
['65d96b0a-afb5-4b91-9525-1e3cd430c6d8','مصارعة',wrestle],
['9e428307-0711-4d7e-b67d-e820cb890301','ملاكمة',boxing]
);
}
