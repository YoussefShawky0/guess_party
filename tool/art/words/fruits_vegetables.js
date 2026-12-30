/* fruits_vegetables. */
{
const C=(x,y,r,f,w=5)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${f}" ${ST(w)}/>`;
let aN=0;
const aR=(x,y,w,h,r)=>`M${x+r} ${y}H${x+w-r}Q${x+w} ${y} ${x+w} ${y+r}V${y+h-r}Q${x+w} ${y+h} ${x+w-r} ${y+h}H${x+r}Q${x} ${y+h} ${x} ${y+h-r}V${y+r}Q${x} ${y} ${x+r} ${y}Z`;
const aP=(d,f,w)=>`<path d="${d}" fill="${f}" ${w?ST(w):O}/>`;
const aU=(ds,f)=>ds.map(d=>`<path d="${d}" fill="${K}" stroke="${K}" stroke-width="11" stroke-linejoin="round"/>`).join('')+ds.map(d=>`<path d="${d}" fill="${f}"/>`).join('');
const aS=(d,x0)=>{const id='qfr'+aN++;return `<clipPath id="${id}"><path d="${d}"/></clipPath><path d="M${x0} -10Q${x0+5} 50 ${x0} 110H120V-10Z" fill="${SH}" clip-path="url(#${id})"/>`};
const aH=d=>`<path d="${d}" fill="none" stroke="${HI}" stroke-width="4" stroke-linecap="round"/>`;
const aDr=(x,y,s,c,w=4)=>`<path transform="translate(${x} ${y}) scale(${s})" d="M0 -10Q8 2 8 6A8 8 0 0 1 -8 6Q-8 2 0 -10Z" fill="${c}" ${ST(w/s)}/>`;
const aStar=(x,y,s,c)=>`<path transform="translate(${x} ${y}) scale(${s})" d="M0 -12Q2 -2 12 0Q2 2 0 12Q-2 2 -12 0Q-2 -2 0 -12Z" fill="${c}" ${ST(3.5/s)}/>`;
const aFlame=(x,y,s)=>`<g transform="translate(${x} ${y}) scale(${s})"><path d="M0 -16Q15 2 0 16Q-15 2 0 -16Z" fill="#fb923c" ${ST(4.5/s)}/><path d="M0 -2Q7 6 0 13Q-7 6 0 -2Z" fill="#fde047"/></g>`;
const aBub=(x,y,r)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="#e0f7ff" ${ST(4)}/>`;
const aCloud=cs=>cs.map(([x,y,r])=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${K}" stroke="${K}" stroke-width="11"/>`).join('')+cs.map(([x,y,r])=>`<circle cx="${x}" cy="${y}" r="${r}" fill="#fff"/>`).join('');
/* helpers */
const cp=(x,y,r)=>`M${x-r} ${y}a${r} ${r} 0 1 0 ${2*r} 0a${r} ${r} 0 1 0 ${-2*r} 0Z`;
const T=(d,ox,oy,s)=>d.replace(/(-?[\d.]+) (-?[\d.]+)/g,(m,a,b)=>`${+(ox+a*s).toFixed(2)} ${+(oy+b*s).toFixed(2)}`);
const cl=(d,inner)=>{const id='qfr'+aN++;return `<clipPath id="${id}"><path d="${d}"/></clipPath><g clip-path="url(#${id})">${inner}</g>`};
const dl=(d,c,w=3.5)=>`<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
const el=(x,y,rx,ry,f,w=0,rot=0)=>`<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" fill="${f}" ${w?ST(w):''} ${rot?`transform="rotate(${rot} ${x} ${y})"`:''}/>`;
const dots=(pts,r,c)=>pts.map(([x,y])=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${c}"/>`).join('');
const leaf=(d,c,v)=>aP(d,c,4.5)+(v?dl(v,'#14532d',3):'');
const fig=(x,y,w,h)=>`M${x} ${y}Q${x+.1*w} ${y+.12*h} ${x+.2*w} ${y+.25*h}Q${x+.5*w} ${y+.35*h} ${x+.5*w} ${y+.65*h}Q${x+.45*w} ${y+h} ${x} ${y+h}Q${x-.45*w} ${y+h} ${x-.5*w} ${y+.65*h}Q${x-.5*w} ${y+.35*h} ${x-.2*w} ${y+.25*h}Q${x-.1*w} ${y+.12*h} ${x} ${y}Z`;

/* pineapple */
const pnB='M24 50Q24 38 50 38Q76 38 76 50V78Q76 98 50 98Q24 98 24 78Z';
let pnL='';for(let i=-100;i<140;i+=17){pnL+=dl(`M${i} 30L${i+80} 110`,'#b45309')+dl(`M${i+80} 30L${i} 110`,'#b45309');}
const pine=aP('M50 42L24 20L40 24L32 4L47 18L50 -2L53 18L68 4L60 24L76 20Z','#22c55e')+aP('M50 42L43 22L50 8L57 22Z','#86efac',3.5)+
aP(pnB,'#fbbf24')+cl(pnB,pnL+dots([[50,56],[36,66],[64,66],[50,76],[36,86],[64,86]],3,'#92400e'))+`<path d="${pnB}" fill="none" ${O}/>`+aS(pnB,64)+aH('M31 58V82');

/* eggplant */
const egB='M42 30H62Q70 44 76 62Q80 92 52 94Q24 96 24 68Q26 46 42 30Z';
const eggp=ln('M52 28Q52 16 60 8','#15803d',7)+aP(egB,'#7c3aed')+aS(egB,62)+aP('M34 34Q36 22 52 24Q68 22 70 36Q62 42 54 38Q44 44 34 34Z','#22c55e',4.5)+dl('M52 26L52 36','#14532d',3.5)+aH('M34 56Q32 72 38 84')+`<ellipse cx="38" cy="50" rx="3.500" ry="6" fill="${HI}" transform="rotate(20 38 50)"/>`;

/* okra */
const okA='M8 18Q16 6 30 10L34 24Q34 62 36 94Q16 70 10 40Z';
const okB='M92 18Q84 6 70 10L66 24Q66 62 64 94Q84 70 90 40Z';
const okC='M38 14Q50 4 62 14L60 26L59 72H41L40 26Z';
const okra=aP(okA,'#4ade80')+aS(okA,26)+dl('M18 22Q26 52 36 86','#15803d')+aP('M8 18Q16 4 30 8L30 18Q18 22 8 18Z','#15803d',4)+
aP(okB,'#4ade80')+aS(okB,78)+dl('M82 22Q74 52 64 86','#15803d')+aP('M92 18Q84 4 70 8L70 18Q82 22 92 18Z','#15803d',4)+
aP(okC,'#22c55e')+aS(okC,52)+dl('M45 30V66','#15803d')+dl('M55 30V66','#15803d')+aP('M38 16Q50 2 62 16Q62 24 50 24Q38 24 38 16Z','#15803d',4)+
aU([0,1,2,3,4].map(i=>cp(50+8*Math.sin(i*1.2566),76-8*Math.cos(i*1.2566),8.5)).concat(cp(50,76,10)),'#ecfccb')+
dots([0,1,2,3,4].map(i=>[50+9*Math.sin(i*1.2566),76-9*Math.cos(i*1.2566)]),3,'#84cc16')+dots([[50,76]],3.5,'#65a30d')+aH('M41 34V58');

/* orange */
const orA=cp(36,60,30);
const orange=aP(orA,'#fb923c')+aS(orA,50)+dl('M20 66h5M40 78h5M30 50h5M48 64h5','#ea580c',3)+aH('M18 52Q20 44 28 40')+
aP('M36 32Q36 10 62 8Q62 30 36 32Z','#22c55e',4.5)+dl('M40 28Q48 20 56 14','#14532d',3)+
`<circle cx="70" cy="66" r="26" fill="#f97316" ${O}/><circle cx="70" cy="66" r="21" fill="#fef3c7" ${ST(3.5)}/><circle cx="70" cy="66" r="17" fill="#fbbf24"/>`+
[0,1,2,3,4,5,6,7].map(i=>dl(`M70 66L${70+17*Math.cos(i*Math.PI/4+.4)} ${66+17*Math.sin(i*Math.PI/4+.4)}`,'#fef3c7',3.5)).join('')+`<circle cx="70" cy="66" r="3.500" fill="#fef3c7"/>`;

/* broccoli */
const brCs=[[26,44,15],[50,30,20],[74,44,15],[38,52,14],[62,52,14]];
const brD=brCs.map(([x,y,r])=>cp(x,y,r)).join('');
const broc=aP('M34 98Q42 82 43 62H57Q58 82 66 98Z','#bef264')+ln('M44 66L28 48','#bef264',8)+ln('M56 66L72 48','#bef264',8)+
aU(brCs.map(([x,y,r])=>cp(x,y,r)),'#16a34a')+aS(brD,66)+
dots([[22,40],[34,38],[44,24],[58,24],[66,36],[78,42],[50,42],[40,54],[60,56],[28,52],[72,54]],3.5,'#4ade80')+
dots([[50,30],[30,44],[70,44]],3,'#15803d')+aH('M36 28Q40 20 48 16');

/* onion */
const onA='M36 18Q66 28 66 58Q66 88 36 90Q6 88 6 58Q6 28 36 18Z';
const onion=dl('M30 90L24 98','#d6b98c',3)+ln('M32 88L26 98','#e7d3a8',4,7)+ln('M40 88L42 98','#e7d3a8',4,7)+ln('M37 20Q34 12 38 4','#e7d3a8',5,8)+aP(onA,'#a21caf')+aS(onA,52)+
dl('M36 22Q20 52 30 88','#701a75')+dl('M36 22Q52 52 42 88','#701a75')+dl('M36 22Q4 54 22 82','#d946ef',3)+aH('M16 50Q18 38 26 32')+
`<circle cx="70" cy="68" r="24" fill="#a21caf" ${O}/><circle cx="70" cy="68" r="19" fill="#fdf4ff" ${ST(3.5)}/><circle cx="70" cy="68" r="13" fill="none" stroke="#d946ef" stroke-width="3.5"/><circle cx="70" cy="68" r="7" fill="none" stroke="#d946ef" stroke-width="3.5"/>`;

/* potato */
const poA='M6 54Q4 34 28 30Q52 24 60 40Q68 56 56 72Q40 84 20 76Q8 68 6 54Z';
const poB='M42 64Q44 44 68 40Q94 38 94 62Q96 84 74 92Q46 94 42 64Z';
const spots=(pts)=>pts.map(([x,y,r])=>el(x,y,3.5,2.5,'#8a5a2b',0,r)).join('');
const potato=aP(poA,'#c8935a')+aS(poA,48)+spots([[22,44,20],[40,40,0],[32,60,-20],[48,56,30],[16,62,0]])+aH('M12 46Q14 38 22 34')+
aP(poB,'#b9824a')+aS(poB,82)+aP('M58 56Q70 48 84 58Q80 74 66 76Q54 68 58 56Z','#fde68a',3.5)+dl('M64 62Q72 58 78 62','#fcd34d',3)+spots([[54,52,10],[88,70,-10],[62,86,0],[84,50,0]])+aH('M50 58Q52 50 58 46');

/* watermelon */
const wmA=cp(50,36,30);
const wmW='M10 56H90Q90 94 50 94Q10 94 10 56Z';
const melon=aP(wmA,'#22c55e')+cl(wmA,dl('M50 0Q36 36 50 76','#15803d',5)+dl('M30 4Q18 36 32 70','#15803d',5)+dl('M70 4Q82 36 68 70','#15803d',5))+`<path d="${wmA}" fill="none" ${O}/>`+aS(wmA,62)+aH('M30 22Q32 16 38 12')+
aP(wmW,'#16a34a')+`<path d="M17 56H83Q83 88 50 88Q17 88 17 56Z" fill="#fef9c3" ${ST(3.5)}/><path d="M21 56H79Q79 83 50 83Q21 83 21 56Z" fill="#ef4444"/>`+aS(wmW,70)+
[[36,66,-15],[52,72,0],[66,66,15],[44,60,10],[60,60,-10]].map(([x,y,r])=>el(x,y,2.8,4.2,K,0,r)).join('')+dl('M12 58H88',K,5);

/* dates */
const dt=(x,y,r=0)=>el(x,y,9,13,'#b4451f',4.5,r)+dl(`M${x-3} ${y-8}Q${x-5} ${y}${' '}${x-3} ${y+6}`,'rgba(255,255,255,.5)',3.5);
const dates=ln('M50 8Q50 30 50 38','#fbbf24',7)+ln('M50 34Q36 36 28 46','#fbbf24',6)+ln('M50 34Q64 36 72 46','#fbbf24',6)+ln('M50 38L50 50','#fbbf24',6)+
aP('M54 14Q72 -4 98 8Q86 12 92 20Q78 16 78 26Q68 20 62 28Q60 20 54 14Z','#22c55e',4.5)+dl('M58 16Q76 8 92 12','#14532d',3)+
dt(22,58,8)+dt(78,58,-8)+dt(50,64)+dt(34,76,5)+dt(66,76,-5)+dt(50,86);

/* apple */
const apD='M50 32Q62 20 78 28Q94 38 88 64Q82 90 66 92Q56 96 50 92Q44 96 34 92Q18 90 12 64Q6 38 22 28Q38 20 50 32Z';
const apple=ln('M50 34Q48 20 56 8','#78350f',5,8)+aP(apD,'#ef4444')+aS(apD,64)+aP('M54 22Q62 4 84 8Q78 26 54 22Z','#22c55e',4.5)+dl('M58 18Q68 12 78 12','#14532d',3)+aH('M22 48Q22 40 30 36')+dots([[22,58]],2.5,HI)+dl('M44 30Q50 36 56 30','#b91c1c',3.5);

/* garlic */
const gaB='M40 14Q44 28 56 34Q74 44 70 68Q64 90 38 90Q12 90 8 68Q6 44 24 34Q36 28 40 14Z';
const gaC='M80 40Q96 56 92 80Q88 94 76 92Q68 84 70 66Q72 50 80 40Z';
const garlic=aP('M30 88H46L44 98H32Z','#d6c7a1',4)+aP(gaB,'#f5f3ff')+aS(gaB,52)+dl('M40 24Q22 54 28 86','#a78bfa')+dl('M40 24Q56 54 50 88','#a78bfa')+dl('M40 24Q10 50 18 76','#c4b5fd',3)+aH('M16 54Q18 46 24 42')+
aP(gaC,'#f3e8ff')+aS(gaC,86)+dl('M80 48Q76 64 80 84','#a78bfa');

/* fig */
const fgA=fig(30,8,50,86),fgB=fig(72,8,50,86);
const figs=ln('M30 10Q32 2 40 -2','#15803d',5,8)+aP(fgA,'#7e22ce')+aS(fgA,42)+dl('M24 44Q20 66 26 84','#a855f7')+aH('M16 62Q16 52 22 46')+
ln('M72 10Q74 2 82 -2','#15803d',5,8)+aP(fgB,'#7e22ce')+aP(fig(72,19,36,68),'#fda4af',3.5)+aP(fig(72,38,22,44),'#e11d48',3)+
dots([[66,56],[78,56],[72,50],[68,64],[76,64],[72,72],[64,48],[80,48]],2,'#fde047');

add(
['3674ccc0-29eb-4591-8cfe-4f2e9184e34b','أناناس',pine],
['806fee94-e1be-4330-a1d5-101fb5dde185','باذنجان',eggp],
['2b4b487f-d851-49d9-bb96-a9a0b93cb9fe','برتقال',orange],
['9c785583-f0cf-4024-8d9a-210911930035','بروكلي',broc],
['ec15f5d8-796b-4a72-a352-c5585c5b73c9','بصل',onion],
['d47654af-0add-4d80-af61-e3847c0a2cb8','بطاطس',potato],
['2ba9ca9b-16bd-4679-a10c-a4556295c2df','بطيخ',melon],
['483da398-b4ea-4a14-92ed-bf95581f2d27','بلح',dates],
['7757483a-ef07-4f8a-83c7-0c3da1e41ff7','تفاح',apple],
['aed38205-d9f7-4bba-9fc9-900bc88db261','توم',garlic],
['5e0a7d6b-dd76-476b-b619-b7365c975293','تين',figs],
);

/* carrot */
const caB='M34 34Q34 26 50 26Q66 26 66 34Q62 72 50 98Q38 72 34 34Z';
const carrot=`<g transform="rotate(30 50 50)">`+aP('M50 30Q28 22 30 2Q46 6 50 30Z','#22c55e',4.5)+aP('M50 30Q72 22 70 2Q54 6 50 30Z','#16a34a',4.5)+aP('M50 30Q40 14 50 -4Q60 14 50 30Z','#4ade80',4.5)+
aP(caB,'#f97316')+aS(caB,56)+dl('M38 46H47','#c2410c')+dl('M54 58H62','#c2410c')+dl('M42 70H49','#c2410c')+dl('M53 82H58','#c2410c')+aH('M40 38Q40 54 43 62')+`</g>`;

/* guava */
const guA=cp(36,46,30);
const guava=ln('M36 18Q36 10 42 6','#78350f',5,8)+aP(guA,'#bef264')+aS(guA,50)+dots([[22,40],[30,58],[46,38],[50,56],[24,52],[40,70]],2.2,'#84cc16')+aH('M18 44Q20 34 28 28')+
aP('M38 20Q50 2 72 6Q66 24 38 20Z','#22c55e',4.5)+dl('M44 18Q56 10 66 10','#14532d',3)+
`<circle cx="66" cy="68" r="26" fill="#bef264" ${O}/><circle cx="66" cy="68" r="21" fill="#fef9c3" ${ST(3.5)}/><circle cx="66" cy="68" r="12" fill="#f5d08a" ${ST(3.5)}/>`+dots([[62,64],[70,64],[66,70],[60,72],[72,72],[66,60]],2.2,'#92400e');

/* lettuce */
const leA=[[20,56,16],[80,56,16],[32,34,16],[68,34,16],[50,26,18],[24,78,14],[76,78,14],[50,84,16],[50,56,34]];
const leB=[[28,58,14],[72,58,14],[40,40,14],[60,40,14],[50,72,16],[50,52,22]];
const lettuce=aU(leA.map(([x,y,r])=>cp(x,y,r)),'#16a34a')+aU(leB.map(([x,y,r])=>cp(x,y,r)),'#4ade80')+
aU([cp(50,52,14),cp(40,48,9),cp(60,48,9),cp(50,62,9)],'#d9f99d')+
dl('M50 92Q50 60 50 30','#15803d')+dl('M50 90Q30 70 20 46','#15803d')+dl('M50 90Q70 70 80 46','#15803d')+dl('M50 80Q38 66 36 52','#15803d',3)+dl('M50 80Q62 66 64 52','#15803d',3)+
dl('M30 24Q32 18 38 16','#bbf7d0')+dl('M66 70Q72 66 76 58','#bbf7d0')+aP('M40 94Q50 86 60 94Q58 100 42 100Z','#ecfccb',4);

/* peach */
const pcA='M36 28Q54 22 62 40Q72 66 52 86Q36 94 20 84Q6 66 14 44Q20 30 36 28Z';
const peach=ln('M36 30Q38 22 42 18','#78350f',5,8)+aP(pcA,'#fdba74')+cl(pcA,`<path d="M36 20Q70 40 56 96H0V60Z" fill="#fb7185"/>`)+`<path d="${pcA}" fill="none" ${O}/>`+aS(pcA,54)+dl('M36 32Q48 56 38 84','#be185d')+aH('M16 54Q18 44 26 38')+
aP('M38 26Q40 8 62 4Q62 24 38 26Z','#22c55e',4.5)+dl('M42 22Q50 14 58 10','#14532d',3)+
`<circle cx="72" cy="64" r="24" fill="#fb923c" ${O}/><circle cx="72" cy="64" r="19" fill="#fcd34d" ${ST(3.5)}/>`+el(72,64,9,12,'#92400e',3.5)+dl('M72 56Q69 64 72 72','#fbbf24',3);

/* cucumber */
const cuD='M6 30Q6 12 24 12H76Q94 12 94 30Q94 46 76 46H24Q6 46 6 30Z';
const slice=(x,y)=>`<circle cx="${x}" cy="${y}" r="15" fill="#15803d" ${ST(5)}/><circle cx="${x}" cy="${y}" r="11.500" fill="#d9f99d"/><circle cx="${x}" cy="${y}" r="6" fill="#f7fee7" ${ST(3)}/>`+dots([[x-2,y-1],[x+2,y+2],[x+1,y-3]],1.6,'#84cc16');
const cuke=aP(cuD,'#15803d')+aS(cuD,76)+dl('M16 24H84','#4ade80')+dl('M14 36H80','#166534')+dots([[20,20],[36,18],[52,22],[68,18],[84,22],[28,40],[46,40],[62,38],[78,40]],2.4,'#bbf7d0')+aH('M14 20Q18 18 24 18')+slice(20,78)+slice(50,82)+slice(80,78);

/* corn */
const coB='M50 6Q70 10 68 50Q66 80 50 84Q34 80 32 50Q30 10 50 6Z';
let coL='';for(let i=0;i<5;i++)coL+=dl(`M${34+i*8} 0V100`,'#d97706');for(let j=0;j<8;j++)coL+=dl(`M20 ${14+j*10}Q50 ${20+j*10} 80 ${14+j*10}`,'#d97706');
const corn=aP('M50 96Q14 88 12 46Q12 32 22 24Q26 60 50 76Z','#16a34a')+aP('M50 96Q86 88 88 46Q88 32 78 24Q74 60 50 76Z','#16a34a')+aP(coB,'#fde047')+cl(coB,coL)+`<path d="${coB}" fill="none" ${O}/>`+aS(coB,58)+aH('M42 20Q40 40 41 56')+
aP('M50 98Q22 92 20 64Q32 66 50 82Z','#22c55e')+aP('M50 98Q78 92 80 64Q68 66 50 82Z','#22c55e')+dl('M46 94Q28 84 24 70','#15803d',3)+dl('M54 94Q72 84 76 70','#15803d',3);

/* pomegranate */
const poD=cp(38,60,30)+'M20 38L22 22L32 30L38 18L46 30L54 22L56 38Z';
const sd=(x,y)=>`<circle cx="${x}" cy="${y}" r="5.500" fill="#e11d48" ${ST(3)}/>`+`<circle cx="${x-1.5}" cy="${y-1.5}" r="1.500" fill="#fecdd3"/>`;
const pome=aU(poD.split(/(?=M)/),'#dc2626')+aS(cp(38,60,30),52)+aH('M18 56Q20 46 28 40')+dl('M30 50Q38 44 46 50','#991b1b',3)+
`<circle cx="70" cy="68" r="25" fill="#dc2626" ${O}/><circle cx="70" cy="68" r="20" fill="#fecdd3" ${ST(3.5)}/>`+[[62,58],[76,58],[56,70],[70,70],[84,70],[63,81],[77,81]].map(([x,y])=>sd(x,y)).join('');

/* tomato */
const toD='M38 30Q74 24 74 58Q72 88 38 88Q4 88 4 58Q4 30 38 30Z';
const tomato=aP(toD,'#ef4444')+aS(toD,52)+aH('M12 54Q14 44 22 38')+
aP('M38 46L28 42L16 44L24 36L18 28L30 30L34 22L40 30L48 24L48 34L58 34L50 40L56 48L44 44Z','#22c55e',4)+ln('M38 36Q40 26 44 20','#15803d',4,8)+
`<circle cx="72" cy="70" r="24" fill="#dc2626" ${O}/><circle cx="72" cy="70" r="19" fill="#f87171" ${ST(3.5)}/>`+
[0,1,2].map(i=>el(72+10*Math.sin(i*2.094),70-10*Math.cos(i*2.094),5.5,7,'#fde68a',0,i*120)).join('')+`<circle cx="72" cy="70" r="4" fill="#fecaca"/>`;

/* grapes */
const gr=(x,y)=>`<circle cx="${x}" cy="${y}" r="10.500" fill="#7e22ce" ${ST(4.5)}/>`+aS(cp(x,y,10.5),x+3)+`<path d="M${x-6} ${y-2}Q${x-5} ${y-6} ${x-1} ${y-7}" fill="none" stroke="${HI}" stroke-width="3" stroke-linecap="round"/>`;
const grapes=ln('M52 28Q52 14 62 8','#78350f',5,8)+[[22,38],[40,38],[58,38],[76,38],[31,55],[49,55],[67,55],[40,72],[58,72],[49,88]].map(([x,y])=>gr(x,y)).join('')+
aP('M58 24Q56 4 82 2Q96 20 70 28Q62 28 58 24Z','#22c55e',4.5)+dl('M62 22Q74 14 88 10','#14532d',3);

/* strawberry */
const sbD='M50 94Q16 70 12 44Q10 26 30 26Q42 26 50 32Q58 26 70 26Q90 26 88 44Q84 70 50 94Z';
const sbS=[[30,40],[46,46],[62,40],[74,48],[22,52],[38,58],[54,60],[68,62],[30,70],[46,74],[60,76],[50,86],[78,36],[24,38]];
const straw=aP(sbD,'#ef4444')+aS(sbD,64)+sbS.map(([x,y])=>el(x,y,2.6,3.6,'#fde047')).join('')+aH('M20 46Q20 38 26 34')+
aP('M50 36L30 26L20 34L34 40L24 50L42 46L46 56L52 46L64 54L66 44L80 44L68 36L80 28L64 30L56 22Z','#22c55e',4.5)+ln('M50 32Q50 16 58 8','#15803d',5,8);

/* peppers */
const pd='M50 20Q62 18 70 24Q86 30 86 58Q86 90 64 92Q56 94 50 88Q44 94 36 92Q14 90 14 58Q14 30 30 24Q38 18 50 20Z';
const pepD=(ox,oy,s,c)=>{const d=T(pd,ox,oy,s);return ln(T('M50 22Q50 10 58 4',ox,oy,s),'#15803d',6,8)+aP(d,c)+aS(d,ox+s*68)+dl(T('M38 28Q28 56 38 90',ox,oy,s),'rgba(0,0,0,.2)')+dl(T('M62 28Q72 56 62 90',ox,oy,s),'rgba(0,0,0,.2)')+aP(T('M36 24Q50 14 64 24Q60 30 50 30Q40 30 36 24Z',ox,oy,s),'#15803d',4)};
const peppers=pepD(30,-4,.84,'#ef4444')+pepD(-6,12,.86,'#22c55e')+aH('M12 52Q12 44 18 38');

/* cauliflower */
const cfC=[[28,40,18],[50,30,20],[72,40,18],[38,56,16],[62,56,16],[50,50,22]];
const cauli=aP('M50 98Q8 92 6 52Q6 32 20 22Q20 62 50 78Z','#22c55e')+aP('M50 98Q92 92 94 52Q94 32 80 22Q80 62 50 78Z','#22c55e')+
aU(cfC.map(([x,y,r])=>cp(x,y,r)),'#f8fafc')+aS(cfC.map(([x,y,r])=>cp(x,y,r)).join(''),64)+
dl('M16 40Q24 34 32 40','#cbd5e1')+dl('M42 28Q50 22 58 28','#cbd5e1')+dl('M66 44Q74 38 82 44','#cbd5e1')+dl('M34 58Q42 52 50 58','#cbd5e1')+dl('M56 60Q64 54 70 60','#cbd5e1')+dl('M42 44Q50 38 58 44','#cbd5e1')+
aP('M50 100Q30 94 26 70Q40 70 50 84Z','#16a34a')+aP('M50 100Q70 94 74 70Q60 70 50 84Z','#4ade80')+dl('M20 36Q22 58 38 70','#15803d',3)+dl('M80 36Q78 58 62 70','#15803d',3);

add(
['af1e99cf-9766-482f-b785-0d862b5f3d4b','جزر',carrot],
['f335256b-7faa-41a5-9976-bbf27f960431','جوافة',guava],
['0c840122-a2ef-48c8-8074-f0a72e316c58','خوخ',peach],
['7dccb8de-f6fb-4aa6-aa4e-eb12d3fcc77e','ذرة',corn],
['c4f9f274-5692-49d4-b6b2-4f7100fcd9a3','رمان',pome],
['f0e84980-895f-4416-a264-7fc00fe1aa0d','طماطم',tomato],
['43e4482f-87f7-4b55-8213-c1089bc26004','عنب',grapes],
['354842de-49d8-47c4-bc35-66387707c6cb','فراولة',straw],
['2e17054b-a0d0-4d27-8719-4eb0ade2e222','فلفل',peppers],
['95bc4b6a-e97d-4338-9213-35315d6a53c9','قرنبيط',cauli],
);

/* pear */
const peD='M50 8Q58 8 58 22Q60 34 72 46Q90 62 82 80Q74 96 50 96Q26 96 18 80Q10 62 28 46Q40 34 42 22Q42 8 50 8Z';
const pear=ln('M50 12Q50 4 58 -2','#78350f',5,8)+aP(peD,'#bef264')+aS(peD,62)+dots([[36,70],[50,82],[28,62],[62,70],[46,58],[50,40],[40,86]],2.2,'#65a30d')+aH('M26 64Q24 56 30 50')+aH('M48 24V32')+
aP('M54 16Q70 0 90 12Q76 28 54 16Z','#22c55e',4.5)+dl('M58 16Q72 10 84 14','#14532d',3);

/* courgette */
const czB=aR(22,14,72,30,15),czF=aR(6,50,80,36,18);
const cour=`<g transform="rotate(-12 58 29)">`+aP(czB,'#86efac')+aS(czB,76)+dl('M32 24H80','#f0fdf4')+dl('M32 34H80','#f0fdf4')+aP(aR(88,20,10,18,3),'#4d7c0f',4)+`</g>`+
aP('M22 58L6 44L8 60L-2 68L10 72L8 86L24 78Z','#facc15',4.5)+dl('M12 62L22 68','#f59e0b',3)+
`<g transform="rotate(4 50 68)">`+aP(czF,'#a3e635')+aS(czF,74)+dl('M24 61H74','#ecfccb')+dl('M24 75H74','#ecfccb')+dots([[34,68],[50,68],[64,68]],2,'#4d7c0f')+aP(aR(84,58,12,20,4),'#4d7c0f',4)+aH('M22 56H40')+`</g>`;

/* kiwi */
const kw=cp(32,50,0);
const kiA='M32 20Q58 20 60 52Q60 82 32 84Q4 82 4 52Q6 20 32 20Z';
const kiwi=aP(kiA,'#a16207')+aS(kiA,46)+[[16,34,0],[26,28,10],[40,30,-10],[14,52,0],[50,44,10],[44,62,0],[22,70,-10],[34,76,5],[50,60,0],[28,48,5]].map(([x,y,r])=>dl(`M${x} ${y}l3 3`,'#713f12',3)).join('')+aH('M14 42Q14 34 20 30')+
`<ellipse cx="66" cy="66" rx="29" ry="27" fill="#a16207" ${O}/><ellipse cx="66" cy="66" rx="24" ry="22" fill="#84cc16" ${ST(3.5)}/><ellipse cx="66" cy="66" rx="14" ry="13" fill="#bef264"/><ellipse cx="66" cy="66" rx="6" ry="5.500" fill="#fef9c3"/>`+
[0,1,2,3,4,5,6,7,8,9].map(i=>el(66+10*Math.cos(i*.6283),66+9.5*Math.sin(i*.6283),2,2.8,K,0,i*36+90)).join('');

/* lemon */
const lmD=T('M4 48Q4 42 12 42Q18 26 42 26Q66 26 72 42Q82 42 82 48Q82 54 72 54Q66 70 42 70Q18 70 12 54Q4 54 4 48Z',-3,-22,1.15);
const lmW='M30 62H94Q94 96 62 96Q30 96 30 62Z';
const lemon=aP(lmD,'#facc15')+aS(lmD,66)+aH('M16 30Q22 22 34 20')+dl('M18 42Q28 52 42 52','#eab308',3)+aDr(14,80,1.6,'#38bdf8',3.5)+
aP(lmW,'#eab308')+`<path d="M35 62H89Q89 91 62 91Q35 91 35 62Z" fill="#fef9c3" ${ST(3.5)}/><path d="M39 62H85Q85 87 62 87Q39 87 39 62Z" fill="#fde047"/>`+
[0,1,2,3].map(i=>dl(`M62 62L${62+24*Math.cos(Math.PI*(.2+i*.2))} ${62+24*Math.sin(Math.PI*(.2+i*.2))}`,'#fef9c3',3.5)).join('')+dl('M32 63H92',K,5)+aS(lmW,82);

/* mango */
const mgA='M10 44Q20 12 56 18Q92 28 88 62Q80 92 46 88Q10 82 10 44Z';
const mgC='M44 62Q56 44 84 50Q98 68 82 88Q62 98 46 88Q38 76 44 62Z';
let mgL='';for(let i=-6;i<8;i++)mgL+=dl(`M${34+i*9} 40L${64+i*9} 110`,'#d97706',3)+dl(`M${100+i*9} 40L${64+i*9-36} 110`,'#d97706',3);
const mango=ln('M36 22Q32 12 36 6','#78350f',5,8)+aP(mgA,'#fb923c')+cl(mgA,`<path d="M0 0H60Q30 30 40 100H0Z" fill="#ef4444"/><path d="M50 100Q80 60 100 70V100Z" fill="#facc15"/>`)+`<path d="${mgA}" fill="none" ${O}/>`+aH('M18 42Q22 32 32 28')+
aP('M38 20Q42 2 70 0Q64 22 38 20Z','#22c55e',4.5)+dl('M44 16Q54 8 64 6','#14532d',3)+
aP(mgC,'#fde047')+cl(mgC,mgL)+`<path d="${mgC}" fill="none" ${O}/>`+aS(mgC,80);

/* banana */
const bnD='M14 6H34Q36 34 52 50Q68 62 90 62L94 82Q50 90 28 64Q8 40 14 6Z';
const bn=(dx,dy,c)=>{const d=T(bnD,dx,dy,.78);return aP(d,c)+aS(d,dx+52)+dl(T('M24 14Q24 40 46 58Q64 70 88 72',dx,dy,.78),'#eab308',3)+aP(T('M14 6H34V12H14Z',dx,dy,.78),'#a16207',3.5)+`<circle cx="${dx+90*.8}" cy="${dy+72*.8}" r="4" fill="#78350f"/>`};
const banana=bn(0,2,'#fde047')+bn(13,13,'#facc15')+bn(26,24,'#fde047');

const mx=d=>d.replace(/(-?[\d.]+) (-?[\d.]+)/g,(m,a,b)=>`${+(100-a).toFixed(2)} ${b}`);

/* banana v2 */
const bnB='M78 10Q70 50 8 64Q4 68 8 74Q50 88 80 66Q94 46 92 12Z';
const bnP=(ang,c)=>{const f=s=>T(s,8.6,1,.9);const d=f(bnB);return `<g transform="rotate(${ang} 86 10)">`+aP(d,c)+cl(d,`<circle cx="14" cy="65" r="8" fill="#78350f"/>`)+`<path d="${d}" fill="none" ${O}/>`+aS(d,70)+dl(f('M84 20Q86 44 72 62Q58 76 34 78'),'#d97706',3)+aH(f('M74 18Q70 46 44 58'))+`</g>`};
const banana2=bnP(20,'#fde047')+bnP(-22,'#facc15')+bnP(-2,'#fcd535')+aP('M70 8Q84 -6 99 4L99 22Q86 26 72 20Z','#92400e')+dl('M76 12Q86 4 94 8','#b45309',3);

/* courgette v2 */
const czS=s=>T(s,0,0,.92);
const czBody='M8 54Q8 37 28 37Q52 36 78 44Q84 46 84 49V59Q84 62 78 64Q52 72 28 71Q8 71 8 54Z';
const czStalk='M82 46L92 45L94 48L94 60L92 63L82 62Z';
const czOne=ang=>`<g transform="translate(2 -14) rotate(${ang} 46 50)">`+aP(czS(czBody),'#a7e36b')+aS(czS(czBody),64)+dl(czS('M16 48Q50 44 78 50'),'#e8fbd0',3)+dl(czS('M14 55Q50 54 80 56'),'#e8fbd0',3)+dl(czS('M16 62Q50 64 76 60'),'#e8fbd0',3)+aP(czS(czStalk),'#5a8f1c',4)+aH(czS('M18 44Q30 42 44 42'))+`</g>`;
const fx=80,fy=78;
const flPet=[0,1,2,3,4].map(i=>cp(fx+10*Math.cos(i*1.2566-1.5708),fy+10*Math.sin(i*1.2566-1.5708),8.5));
const flower=aU(flPet.concat(cp(fx,fy,9)),'#fde047')+[0,1,2,3,4].map(i=>dl(`M${fx} ${fy}L${fx+14*Math.cos(i*1.2566-1.5708)} ${fy+14*Math.sin(i*1.2566-1.5708)}`,'#f59e0b',3)).join('')+`<circle cx="${fx}" cy="${fy}" r="5" fill="#f59e0b" ${ST(3)}/>`;
const cour2=czOne(-38)+czOne(30)+flower;

/* cucumber v2 */
const cvB='M2 36Q2 30 12 28Q32 20 52 20Q76 20 90 30Q98 34 90 40Q76 52 52 52Q32 52 12 44Q2 42 2 36Z';
const cvS=(x,y)=>`<circle cx="${x}" cy="${y}" r="16" fill="#15803d" ${ST(5)}/><circle cx="${x}" cy="${y}" r="13" fill="#d9f99d"/><circle cx="${x}" cy="${y}" r="7.500" fill="#ecfccb" ${ST(2.5)}/>`+[0,1,2,3,4,5].map(i=>`<circle cx="${x+4.8*Math.cos(i*1.0472)}" cy="${y+4.8*Math.sin(i*1.0472)}" r="1.700" fill="#65a30d"/>`).join('')+aH(`M${x-9} ${y-6}Q${x-7} ${y-10} ${x-3} ${y-11}`);
const cuke2=`<g transform="translate(0 10) rotate(-28 50 36)">`+aP(cvB,'#15803d')+aS(cvB,76)+dl('M10 34Q50 28 88 34','#4ade80',3)+dl('M14 42Q50 44 82 38','#166534',3)+dots([[18,34],[30,26],[44,40],[58,26],[70,40],[80,30],[24,42],[52,33],[38,33],[66,33]],2.3,'#bbf7d0')+aH('M14 30Q30 24 46 24')+`</g>`+cvS(60,80)+cvS(80,66);

/* okra v2 */
const okPd='M38 14Q36 8 50 8Q64 8 62 14Q62 40 54 70Q51 84 50 94Q49 84 46 70Q38 40 38 14Z';
const okCap='M37 16Q34 4 50 4Q66 4 63 16Q58 22 50 22Q42 22 37 16Z';
const okF=s=>T(s,5,9.4,.9);
const okPod=(ang,c)=>`<g transform="rotate(${ang} 50 94)">`+ln(okF('M50 6L50 -2'),'#15803d',5,8)+aP(okF(okPd),c)+aS(okF(okPd),54)+dl(okF('M44 24Q42 52 49 84'),'#15803d')+dl(okF('M56 24Q58 52 51 84'),'#15803d')+aP(okF(okCap),'#15803d',4)+`</g>`;
const okS=(x,y)=>`<circle cx="${x}" cy="${y}" r="15" fill="#15803d" ${ST(5)}/><circle cx="${x}" cy="${y}" r="11.500" fill="#ecfccb"/>`+[0,1,2,3,4].map(i=>dl(`M${x} ${y}L${x+9*Math.sin(i*1.2566)} ${y-9*Math.cos(i*1.2566)}`,'#bef264',3)).join('')+[0,1,2,3,4].map(i=>`<circle cx="${x+6.5*Math.sin(i*1.2566)}" cy="${y-6.5*Math.cos(i*1.2566)}" r="2.700" fill="#65a30d"/>`).join('')+`<circle cx="${x}" cy="${y}" r="2.500" fill="#65a30d"/>`;
const okra2=okPod(-24,'#4ade80')+okPod(24,'#4ade80')+okPod(0,'#22c55e')+okS(79,77);

/* mango v2 */
const mgW='M10 30Q14 12 38 10Q62 8 80 28Q96 48 88 68Q80 86 58 82Q30 84 14 62Q6 46 10 30Z';
const mgCube=(x,y)=>`<rect x="${x}" y="${y}" width="10" height="10" rx="2.500" fill="#fde047"/><path d="M${x+2} ${y+3}Q${x+3} ${y+2} ${x+6} ${y+2}" fill="none" stroke="#fffbeb" stroke-width="2.500" stroke-linecap="round"/>`;
const mango2=ln('M34 12Q30 6 34 0','#78350f',5,8)+aP(mgW,'#fbbf24')+cl(mgW,`<path d="M0 0H58Q26 30 34 56Q20 80 0 80Z" fill="#ef4444"/><path d="M30 16Q52 22 44 48Q30 70 10 60Q0 40 8 26Z" fill="#fb923c"/>`)+`<path d="${mgW}" fill="none" ${O}/>`+aH('M16 34Q20 22 32 18')+
aP('M38 14Q44 -4 70 -4Q66 18 38 14Z','#22c55e',4.5)+dl('M44 10Q54 2 64 0','#14532d',3)+
`<ellipse cx="67" cy="71" rx="29" ry="27" fill="#fb923c" ${O}/><ellipse cx="67" cy="71" rx="26" ry="24" fill="#f59e0b"/>`+[0,1,2].map(r=>[0,1,2].map(c=>mgCube(49+c*13.500,54+r*13.500)).join('')).join('');

/* lettuce v2 */
const leBack='M50 98Q22 80 26 44Q22 30 30 18Q34 8 40 14Q44 2 52 10Q58 0 64 12Q72 8 72 22Q80 34 74 48Q78 80 50 98Z';
const leL='M50 98Q8 92 4 58Q2 40 12 30Q10 20 20 22Q22 12 32 20Q34 30 40 36Q42 70 50 98Z';
const leFr='M50 98Q30 90 32 66Q28 56 36 52Q38 44 46 48Q50 40 56 48Q64 44 66 52Q72 58 68 66Q70 90 50 98Z';
const rib='#f0fdf4';
const lfD='M50 98Q42 72 40 46Q34 34 38 24Q38 12 45 18Q48 6 54 16Q60 8 63 21Q68 32 62 46Q58 72 50 98Z';
const lfF=s=>T(s,4.5,9.8,.9).replace(/(-?[\d.]+) (-?[\d.]+)/g,(m,a,b)=>`${+(50+(a-50)*1.3).toFixed(2)} ${b}`);
const lfP=(ang,c)=>`<g transform="rotate(${ang} 50 98)">`+aP(lfF(lfD),c)+aS(lfF(lfD),54)+dl(lfF('M50 92Q50 60 50 28'),rib)+dl(lfF('M50 74Q44 66 42 54'),rib)+dl(lfF('M50 74Q56 66 58 54'),rib)+dl(lfF('M50 54Q45 46 44 38'),rib)+dl(lfF('M50 54Q55 46 56 38'),rib)+dl(lfF('M40 34Q44 30 46 34'),'#15803d',3)+`</g>`;
const lettuce2=lfP(-26,'#16a34a')+lfP(26,'#16a34a')+lfP(-13,'#4ade80')+lfP(13,'#4ade80')+lfP(0,'#86efac')+aP('M40 96Q50 88 60 96Q60 102 50 102Q40 102 40 96Z','#ecfccb',4);

add(
['83c04ce3-e68b-48a9-bfd0-9c75f1b6aafb','كمثرى',pear],
['191a636f-53d8-4f7e-bbdd-67dadc198d96','كوسة',cour2],
['b1a675f7-13d9-45e2-8314-ce8354bae6a9','كيوي',kiwi],
['0ed2d01e-cc07-4f0c-904d-f8e8ae7f50ac','ليمون',lemon],
['cfe6d65b-7921-435e-a538-de5f9039981a','مانجا',mango2],
['c6c639d3-605c-4aff-bd21-baeda3763221','موز',banana2],
['46ab547c-b95d-4429-8e7c-931a589db72e','خيار',cuke2],
['3adfa5c9-6bc4-4948-9a90-c5d6f198e913','بامية',okra2],
['d7b3a6be-a93b-45dc-9fff-2ce577e70eb1','خس',lettuce2],
);
}
