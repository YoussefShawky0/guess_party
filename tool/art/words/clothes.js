/* clothes. */
{
const C=(x,y,r,f,w=5)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${f}" ${ST(w)}/>`;
let aN=0;
const aR=(x,y,w,h,r)=>`M${x+r} ${y}H${x+w-r}Q${x+w} ${y} ${x+w} ${y+r}V${y+h-r}Q${x+w} ${y+h} ${x+w-r} ${y+h}H${x+r}Q${x} ${y+h} ${x} ${y+h-r}V${y+r}Q${x} ${y} ${x+r} ${y}Z`;
const aP=(d,f,w)=>`<path d="${d}" fill="${f}" ${w?ST(w):O}/>`;
const aU=(ds,f)=>ds.map(d=>`<path d="${d}" fill="${K}" stroke="${K}" stroke-width="11" stroke-linejoin="round"/>`).join('')+ds.map(d=>`<path d="${d}" fill="${f}"/>`).join('');
const aS=(d,x0)=>{const id='qcl'+aN++;return `<clipPath id="${id}"><path d="${d}"/></clipPath><path d="M${x0} -10Q${x0+5} 50 ${x0} 110H120V-10Z" fill="${SH}" clip-path="url(#${id})"/>`};
const aH=d=>`<path d="${d}" fill="none" stroke="${HI}" stroke-width="4" stroke-linecap="round"/>`;
const aDr=(x,y,s,c,w=4)=>`<path transform="translate(${x} ${y}) scale(${s})" d="M0 -10Q8 2 8 6A8 8 0 0 1 -8 6Q-8 2 0 -10Z" fill="${c}" ${ST(w/s)}/>`;
const aStar=(x,y,s,c)=>`<path transform="translate(${x} ${y}) scale(${s})" d="M0 -12Q2 -2 12 0Q2 2 0 12Q-2 2 -12 0Q-2 -2 0 -12Z" fill="${c}" ${ST(3.5/s)}/>`;
const aFlame=(x,y,s)=>`<g transform="translate(${x} ${y}) scale(${s})"><path d="M0 -16Q15 2 0 16Q-15 2 0 -16Z" fill="#fb923c" ${ST(4.5/s)}/><path d="M0 -2Q7 6 0 13Q-7 6 0 -2Z" fill="#fde047"/></g>`;
const aBub=(x,y,r)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="#e0f7ff" ${ST(4)}/>`;
const aCloud=cs=>cs.map(([x,y,r])=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${K}" stroke="${K}" stroke-width="11"/>`).join('')+cs.map(([x,y,r])=>`<circle cx="${x}" cy="${y}" r="${r}" fill="#fff"/>`).join('');
const aL=(d,w=4,c=K,x='')=>`<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${x}/>`;
const aG=(d,inner)=>{const id='qcl'+aN++;return `<clipPath id="${id}"><path d="${d}"/></clipPath><g clip-path="url(#${id})">${inner}</g>`};
const aM=(x,y,s,c)=>`<path transform="translate(${x} ${y}) scale(${s})" d="M0 -9A9 9 0 1 0 9 4A7.500 7.500 0 0 1 0 -9Z" fill="${c}"/>`;
const aSt=(x,y,s,c)=>`<path transform="translate(${x} ${y}) scale(${s})" d="M0 -8L2.400 -2.400L8 0L2.400 2.400L0 8L-2.400 2.400L-8 0L-2.400 -2.400Z" fill="${c}"/>`;
const aBt=(x,y,r=3.2,c='#fbbf24')=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${c}" ${ST(3)}/>`;
const mir=d=>d.replace(/([MLQHVZTAC])([^MLQHVZTAC]*)/g,(m,c,a)=>{if(c=='V'||c=='Z')return m;const n=a.trim().split(/[\s,]+/).filter(Boolean).map(Number);if(c=='H')return 'H'+(100-n[0]);return c+n.map((v,i)=>i%2==0?100-v:v).join(' ')});

/* 1 overcoat */
const coatB='M40 3Q50 8 60 3L67 9Q75 12 77 24L82 56Q83 60 79 60H67L77 96Q64 98 53 96L50 89L49 96Q35 98 23 96L33 60H21Q17 60 18 56L23 24Q25 12 33 9Z';
const coat=aP(coatB,'#dfa05b')+aS(coatB,64)+
aL('M33 60L35 41L32 25M67 60L65 41L68 25M20 52L32 53M68 53L80 52',4)+
aP('M40 3Q50 8 60 3L50 27Z','#764628',4)+
aP('M40 3L31 12L37 17L33 21L50 29Z','#f4bd78',4)+
aP('M60 3L69 12L63 17L67 21L50 29Z','#f4bd78',4)+
aL('M50 29V36',3.5)+aL('M51 49Q52 69 50 89',3.5,'#8a5229')+
aL('M30.5 68L36 60M69.5 68L64 60',4.5,'#653d27')+
aL('M33 89L37 75M67 89L63 75',3.5,'#af743d')+
aP(aR(34,38,32,9,2),'#965829',4)+
aP(aR(44,36,12,13,2.5),'#ffd058',3.5)+aL('M48 42.5H52',3.5,'#764628')+
[32,54,67].map(y=>C(43.5,y,2.6,'#a76532',3.5)+C(56.5,y,2.6,'#a76532',3.5)).join('')+
aH('M26 26L23 45')+aH('M31 75L28 85');
/* 2 suit */
const suitB='M38 8L18 16Q9 20 8 34L7 77Q7 82 12 82H27L28 90Q28 94 32 94H68Q72 94 72 90L73 82H88Q93 82 93 77L92 34Q91 20 82 16L62 8Z';
const suit=aP(suitB,'#243b8f')+aS(suitB,66)+
aP('M38 8L50 64L62 8Z','#fff',4.5)+
aP('M38 8L33 18L45 24Z','#fff',3.5)+aP('M62 8L67 18L55 24Z','#fff',3.5)+
aP('M36 7L30 18L36 26L28 40L40 48L50 66L50 64L38 50L40 40Z','#3555b8',4)+aP('M64 7L70 18L64 26L72 40L60 48L50 66Z','#3555b8',4)+
aP('M46 22H54L56 30L58 56L50 62L42 56L44 30Z','#ef4444',4)+aP('M46 20H54L55 26H45Z','#dc2626',3.5)+
aL('M44.500 40L56.500 36M43.500 49L57 45',3.5,'#fff')+
aL('M28 80H42M58 80H72',4.5)+aL('M50 66V94',4)+aBt(44,73,3.2)+aBt(44,86,3.2)+
aL('M62 49H73',4.5)+aP('M63 49L64 40L68 44L72 39L73 49Z','#fde047',3.5)+
aL('M7 69H27M73 69H93',3.5)+aH('M14 28L13 52');

/* 3 jeans */
const jeB='M22 14H78L86 94H56L50 44L44 94H14Z';
const jeans=aP(jeB,'#2f6fe0')+aS(jeB,68)+
aL('M18 84H43M57 84H82',4,'#1e4fb5')+
aL('M23 19Q38 21 39 36',3,'#fbbf24','stroke-dasharray="4.500 4"')+aL('M77 19Q62 21 61 36',3,'#fbbf24','stroke-dasharray="4.500 4"')+
aL('M50 19V34Q50 40 44 39',3,'#fbbf24','stroke-dasharray="4.500 4"')+
aP(aR(22,5,56,15,3),'#1e4fb5',5)+aP(aR(31,3,5,17,1.500),'#2f6fe0',3.5)+aP(aR(64,3,5,17,1.500),'#2f6fe0',3.5)+aP(aR(46,8,8,9,2),'#2f6fe0',3.5)+
aBt(50,12.500,3.2)+aBt(24,28,2.400)+aBt(76,28,2.400)+aH('M20 40L18 70')+aH('M58 52L61 74');

/* 4 pyjama */
const pjT='M38 4L18 10Q8 14 7 28L5 46Q5 51 10 51H22V55Q22 59 26 59H74Q78 59 78 55V51H90Q95 51 95 46L93 28Q92 14 82 10L62 4Q50 14 38 4Z';
const pjP='M27 46H73L78 95H54L50 64L46 95H22Z';
const pjC='#6a4cdc';
const pjPat=(a)=>a.map(([x,y,s,t])=>t?aM(x,y,s,'#fde047'):aSt(x,y,s,'#fff')).join('');
const pyjama=aP(pjP,pjC)+aG(pjP,pjPat([[36,74,.9,1],[66,80,.8,0],[34,90,.7,0],[62,68,.9,1]]))+aS(pjP,68)+aL('M23 86H46M54 86H77',4,'#4a32b0')+
aP(pjT,pjC)+aG(pjT,pjPat([[26,24,1.1,1],[44,34,.9,0],[62,22,.9,0],[70,40,1.2,1],[18,42,.8,0],[48,50,.8,1],[84,30,.8,1],[12,30,.6,0]]))+aS(pjT,68)+
aL('M22 51H5M78 51H95',4.5,'#fde047')+aL('M22 56H78',4.5,'#fde047')+
aP('M38 4L50 30L62 4Q50 14 38 4Z','#fde047',4.5)+aL('M50 30V50',4)+aBt(50,38,2.800,'#fff')+aBt(50,47,2.800,'#fff')+aH('M13 24L12 38');

/* 5 t-shirt */
const tsB='M32 8L8 21L16 43L28 37V92Q28 95 31 95H69Q72 95 72 92V37L84 43L92 21L68 8Q50 22 32 8Z';
const tshirt=aP(tsB,'#f97316')+aG(tsB,`<rect x="0" y="50" width="100" height="10" fill="#fff"/><rect x="0" y="60" width="100" height="5" fill="#1e3a8a"/><path d="M0 50H100M0 60H100M0 65H100" stroke="${K}" stroke-width="3" fill="none"/>`)+aS(tsB,66)+
aL('M28 37Q30 22 32 9M72 37Q70 22 68 9',4)+aL('M12 32L22 41M88 32L78 41',4)+
aL('M32 8Q50 24 68 8',7,'#c2410c')+aL('M32 8Q50 24 68 8',0.1,K)+aH('M36 66L36 86')+aH('M13 24L17 35');

/* 6 bomber */
const bmB='M34 10L16 17Q8 21 7 36L6 76H28V82H72V76H94L93 36Q92 21 84 17L66 10Q50 16 34 10Z';
const bGr='#22c55e',bDk='#15803d',bOr='#fb923c';
const rib=(x,y,w,h,n,v)=>aP(aR(x,y,w,h,4),bDk,5)+aG(aR(x,y,w,h,4),(()=>{let s='';for(let i=1;i<n;i++){const xx=v?x+w*i/n:x;s+=v?`<path d="M${xx} ${y}V${y+h}" stroke="${K}" stroke-width="3" opacity="1"/>`:''}return s})());
const bomber=aP(bmB,bGr)+aS(bmB,66)+
aL('M28 76V44Q27 30 22 18M72 76V44Q73 30 78 18',4)+
rib(5,73,23,15,5,1)+rib(72,73,23,15,5,1)+rib(27,80,46,14,9,1)+
aL('M5 80.500H28M72 80.500H95M27 87H73',3.5,bOr)+
aL('M31 54L39 66M69 54L61 66',4.5)+aL('M31 54L39 66M69 54L61 66',1.500,'#d1d5db')+
aL('M50 20V80',5)+aL('M50 20V80',2,'#d1d5db')+
aP('M33 10L36 2Q50 9 64 2L67 10Q50 22 33 10Z',bDk,4.5)+aL('M37 6Q50 13 63 6',3.5,bOr)+
aP(aR(47,24,6,10,2),'#fbbf24',3.5)+aH('M13 30L12 56')+aH('M33 66L34 72');

/* 7 formal shoe */
const shoeB='M8 54Q8 46 14 46H34Q38 56 54 60Q74 63 90 70Q98 74 98 82V86H8Z';
const shoe=aP('M32 48Q33 36 44 37L47 60Z','#7a3e12',4.5)+aP(shoeB,'#7a3e12')+aS(shoeB,72)+
aP('M9 52Q9 46 14 46H33Q36 50 37 54H9Z','#5c2d0b',4)+
aP('M70 66Q84 69 90 72Q98 76 98 82V86H74Q80 76 70 66Z','#5c2d0b',4)+
aL('M70 66Q80 76 74 86',3.5,'#fde68a','stroke-dasharray="3 4"')+
[[40,58],[47,61],[54,64]].map(([x,y])=>ln(`M${x-3} ${y+5}L${x+3} ${y-5}`,'#fde68a',3.5,4)).join('')+
aP(aR(6,83,92,8,4),'#2a1507',5)+aP(aR(7,88,26,8,3),'#2a1507',5)+
aL('M14 62Q13 70 15 78',3.5,HI)+aL('M60 66Q72 68 82 73',4,HI)+aL('M86 76Q91 78 93 82',3.5,HI);
/* 8 galabeya */
const gB='M41 3Q50 13 59 3L67 7Q76 10 77 21L81 43Q81 45 78 45H67Q70 73 78 95Q72 98 62 96Q54 99 45 96Q33 98 22 95Q30 73 33 45H22Q19 45 19 43L23 21Q24 10 33 7Z';
const galab=aP(gB,'#dce9f3')+
aG(gB,aL('M35 9C39 35 37 67 29 98M42 13C44 34 43 67 39 98M50 32V98M58 13C56 34 57 67 61 98M65 9C61 35 63 67 71 98',3.5,'#8caec7')+
`<path d="M36 54Q37 75 30 98L36 98Q38 75 36 54ZM64 55Q66 77 71 98H65Q62 77 64 55Z" fill="#759bb7"/>`)+aS(gB,68)+
aL('M33 45Q35 24 31 15M67 45Q65 24 69 15',3.5)+
aL('M21 39H32M68 39H79',4,'#668dad')+
aL('M41 5Q50 16 59 5',4.5,'#527c9d')+
aP('M46 12Q50 15 54 12V32Q50 38 46 32Z','#6a95b6',3.5)+
aL('M50 18V29',3,'#f0f8ff')+
aH('M26 20L24 33')+aH('M46 43L46 59');
/* 9 gloves */
const glv=(m)=>{
const ds=[aR(4,32,37,34,8),aR(4,10,9.500,34,4.500),aR(13.500,3,9.500,40,4.500),aR(23,8,9.500,36,4.500),aR(32.500,16,8.500,28,4),'M8 62L-3 50Q-8 44 -3 38Q2 33 8 38L16 50Z'];
const hand=ds.join('');
const shade=m?`<path d="M-20 -10H10Q4 50 10 110H-20Z" fill="${SH}"/>`:`<path d="M30 -10Q36 50 30 110H60V-10Z" fill="${SH}"/>`;
const id='qcl'+aN++;
return `<g transform="translate(${m?74:26} 52) ${m?'scale(-1 1) ':''}rotate(-9) translate(-20 -48)">`+aU(ds,'#ef4444')+
`<clipPath id="${id}">${ds.map(d=>`<path d="${d}"/>`).join('')}</clipPath><g clip-path="url(#${id})">${m?`<path d="M-20 -10H12Q6 50 12 110H-20Z" fill="${SH}"/>`:`<path d="M31 -10Q37 50 31 110H60V-10Z" fill="${SH}"/>`}<path d="M0 56H50" stroke="#fff" stroke-width="3.500" stroke-dasharray="3 5" stroke-linecap="round"/></g>`+
aL('M13.500 16V36M23 14V36M32.500 22V36',3.5)+
aL('M22.500 38V54M15 42L30 50M15 50L30 42',3.5,'#fff')+aSt(22.500,46,0.4,'#fff')+
aP(aR(7,63,31,27,5),'#2563eb',5)+aL('M14 68V86M20.500 68V86M27 68V86M33 68V86',3.5,'#1e40af')+aL('M7 66H38',3.5,'#fde047')+
aH('M8 16V26')+`</g>`};
const gloves=glv(0)+glv(1);

/* 10 belt */
const belt=aP('M44 76H90L99 85L90 94H44Z','#a0602a',5.5)+aL('M52 80H88M52 90H88',3,'#fde68a','stroke-dasharray="4 4"')+aBt(66,85,2.8,'#3b1d08')+aBt(76,85,2.8,'#3b1d08')+aBt(86,85,2.8,'#3b1d08')+
`<circle cx="42" cy="42" r="36" fill="#a0602a" ${ST(6)}/>`+
aG('M6 42A36 36 0 1 0 78 42A36 36 0 1 0 6 42Z',`<path d="M62 14H120V120H20Z" fill="${SH}"/>`)+
`<circle cx="42" cy="42" r="36" fill="none" ${ST(6)}/><circle cx="42" cy="42" r="25" fill="#b8722f" ${ST(4.5)}/><circle cx="42" cy="42" r="14" fill="#8b5524" ${ST(4.5)}/><circle cx="42" cy="42" r="6" fill="#3b1d08" ${ST(3.5)}/>`+
aL('M12 32A31 31 0 0 1 26 16',3.5,'#fde68a','stroke-dasharray="4 4"')+aH('M9 44A33 33 0 0 1 11 36')+
`<g transform="rotate(-38 68 24)">`+aP(aR(54,10,28,28,5),'#fbbf24',5.5)+aP(aR(61,17,14,14,2),'#a0602a',4)+aL('M68 12V36',5,'#fbbf24')+aL('M68 14V34',2.5,K)+`</g>`;

/* 11 watch */
const wTop='M34 4Q34 2 38 2H62Q66 2 66 4L69 34L31 34Z';
const wBot='M31 66L69 66L66 96Q66 98 62 98H38Q34 98 34 96Z';
const watch=aP(wTop,'#3b82f6')+aP(wBot,'#3b82f6')+aS(wTop+wBot,60)+
aL('M44 10V28M56 10V28',3,'#fde047','stroke-dasharray="4 4"')+aL('M43 72V90M57 72V90',3,'#fde047','stroke-dasharray="4 4"')+
aBt(50,76,2.800,'#1e3a8a')+aBt(50,84,2.800,'#1e3a8a')+aBt(50,92,2.800,'#1e3a8a')+
aP(aR(73,45,9,10,2.500),'#fbbf24',4.500)+
`<circle cx="50" cy="50" r="27" fill="#fbbf24" ${ST(6)}/><circle cx="50" cy="50" r="20" fill="#fff" ${ST(4.5)}/>`+
aG('M30 50A20 20 0 1 0 70 50A20 20 0 1 0 30 50Z',`<path d="M56 20Q62 50 56 80H90V20Z" fill="${SH}"/>`)+
aL('M50 34V37M50 63V66M34 50H37M63 50H66',3.5)+aL('M50 50V40',4.5)+aL('M50 50L59 55',4.5)+aL('M50 50L44 60',2.8,'#ef4444')+`<circle cx="50" cy="50" r="3.500" fill="#ef4444" ${ST(2.500)}/>`+
aL('M35 40Q38 34 44 31',3.5,HI)+aH('M36 20Q42 14 50 14');

/* 12 flip-flops */
const sole='M22 4Q42 4 42 26Q42 44 36 54Q32 64 34 78Q34 94 21 94Q8 94 8 78Q8 64 6 54Q2 44 2 26Q2 4 22 4Z';
const ff=(x,r)=>`<g transform="translate(${x} 3) rotate(${r} 22 50)">`+
`<path d="${sole}" fill="${K}" stroke="${K}" stroke-width="6" transform="translate(2 4)"/><path d="${sole}" fill="#0f9488" transform="translate(2 4)"/>`+
aP(sole,'#2dd4bf')+aG(sole,`<path d="M30 -10Q38 50 30 110H80V-10Z" fill="${SH}"/>`+aL('M22 22L-4 58M22 22L48 58',17,K)+aL('M22 22L-4 58M22 22L48 58',10,'#fde047'))+
`<path d="${sole}" fill="none" ${ST(6)}/>`+
`<circle cx="22" cy="22" r="5.500" fill="#f59e0b" ${ST(3.5)}/>`+aL('M14 78Q22 84 30 78M15 68Q22 73 29 68',3.5,'#14b8a6')+aH('M9 22Q9 14 15 11')+`</g>`;
const flip=ff(1,-6)+ff(53,6);

/* 13 socks */
const sk='M12 6H36V52Q36 58 44 60Q56 64 56 76Q56 90 44 90H18Q6 90 6 78Q6 68 12 58Z';
let sks='';for(let i=-6;i<12;i++)sks+=`<path d="M${i*12-20} 0L${i*12+20} 0L${i*12+60} 100L${i*12+20} 100Z" fill="${i%2?'#fff':'#ef4444'}"/>`;
const sock=(x,r)=>`<g transform="translate(${x} 4) rotate(${r} 30 50)">`+aP(sk,'#fff')+
aG(sk,sks+`<rect x="0" y="0" width="70" height="17" fill="#2563eb"/><path d="M40 62H70V100H40Z" fill="#2563eb"/><path d="M0 56H18L12 76H0Z" fill="#2563eb"/><path d="M31 0Q35 50 31 100H80V0Z" fill="${SH}"/>`)+
aL('M12 17H36',3.5)+aL('M15 9H33',3,'#93c5fd')+aL('M36 52Q36 58 44 60',0.1,K)+aH('M16 24V42')+`</g>`;
const socks=sock(-4,-3)+sock(48,3);
/* 14 backpack */
const bpB='M26 22Q26 8 50 8Q74 8 74 22V88Q74 94 68 94H32Q26 94 26 88Z';
const backpack=ln('M42 10Q42 0 50 0Q58 0 58 10','#1e3a8a',5,6)+
ln('M30 22Q6 24 9 52Q12 76 30 88','#fb923c',8,6)+ln('M70 22Q94 24 91 52Q88 76 70 88','#fb923c',8,6)+
aP(bpB,'#3b82f6')+aS(bpB,66)+
aP('M26 22Q26 8 50 8Q74 8 74 22V34Q50 44 26 34Z','#2563eb',4.5)+aP(aR(45,36,10,12,2),'#fbbf24',3.5)+
aP(aR(32,52,36,34,7),'#fde047',4.5)+aL('M36 62H64',3.5)+aBt(64,62,3,'#f97316')+aL('M38 74H56',3.5,'#f59e0b')+
aP('M70 62H92V92Q92 96 88 96H74Q70 96 70 92Z','#1e3a8a',4.5)+aP(aR(74,48,14,22,4),'#38bdf8',4.5)+aP(aR(76,43,10,7,2),'#ef4444',3.5)+aH('M78 54V64')+
aL('M12 40L6 50',3.5,'#fed7aa')+aH('M31 24V40');

/* 15 shorts */
const shB='M16 12H84L96 82H56L50 44L44 82H4Z';
const shorts=`<g transform="translate(0 6)">`+aP(shB,'#06b6d4')+aG(shB,`<path d="M16 12H25L16 82H4Z" fill="#fde047"/><path d="M25 12H29L20 82H16Z" fill="#fff"/><path d="M84 12H75L84 82H96Z" fill="#fde047"/><path d="M75 12H71L80 82H84Z" fill="#fff"/>`)+aS(shB,72)+
aL('M5 72H43M57 72H95',4,'#0891b2')+aL('M19 20Q34 22 36 40M81 20Q66 22 64 40',3.5,'#0e7490')+
aL('M48 16Q44 28 42 38M52 16Q56 28 58 38',4.5,K)+aL('M48 16Q44 28 42 38M52 16Q56 28 58 38',2.5,'#fff')+aBt(42,39,2.4,'#fff')+aBt(58,39,2.4,'#fff')+
aP(aR(16,4,68,14,4),'#0891b2',5)+aBt(44,11,2.2,'#083344')+aBt(56,11,2.2,'#083344')+aH('M10 40L7 64')+`</g>`;

/* 16 beanie */
const bnD='M13 66Q10 22 50 22Q90 22 87 66Z';
const beanie=aCloud([[50,13,8],[41,15,6.500],[59,15,6.500]])+aP(bnD,'#14b8a6')+
aG(bnD,`<path d="M0 44L9 38L18 44L27 38L36 44L45 38L54 44L63 38L72 44L81 38L90 44L99 38" fill="none" stroke="#fff" stroke-width="5" stroke-linejoin="round"/><path d="M0 54L9 48L18 54L27 48L36 54L45 48L54 54L63 48L72 54L81 48L90 54L99 48" fill="none" stroke="#fde047" stroke-width="4.5" stroke-linejoin="round"/>`)+aS(bnD,70)+
aP(aR(8,60,84,28,10),'#fbbf24',6)+aL('M18 64V85M28 64V85M38 64V85M48 64V85M58 64V85M68 64V85M78 64V85',3.5,'#d97706')+
`<path d="M8 64H92" stroke="${K}" stroke-width="0"/>`+aH('M20 46Q24 34 36 29')+aH('M16 70V80');

/* 17 abaya */
const abB='M42 3Q50 12 58 3L67 7Q76 11 79 22L92 48Q83 54 68 53Q74 77 82 95Q67 98 50 97Q33 98 18 95Q26 77 32 53Q17 54 8 48L21 22Q24 11 33 7Z';
const gd='#fbbf24';
const abaya=aP(abB,'#232c41')+aS(abB,65)+
aL('M33 17Q31 32 32 53M67 17Q69 32 68 53',4)+
`<path d="M39 34Q42 58 27 89L34 90Q46 58 39 34ZM61 34Q62 58 73 89L66 90Q55 59 61 34Z" fill="#495770"/>`+
aL('M42 5Q50 15 58 5M50 10V91',3.5,gd)+
aL('M23 90Q50 94 77 90',6,gd)+
aL('M14 45Q21 49 30 47M70 47Q79 49 86 45',5,'#be7c18')+
aL('M16 42L20 46L24 43L28 47M72 47L76 43L80 46L84 42',3.5,'#ffcf55')+
aH('M25 20L19 34')+aH('M38 61Q37 69 34 76');
/* 18 dress */
const skD='M30 44H70Q86 70 95 94Q50 100 5 94Q14 70 30 44Z';
const bdD='M38 6Q50 15 62 6L72 12L70 46H30L28 12Z';
const dress=aP(skD,'#f472b6')+aG(skD,[[22,80],[38,70],[56,84],[74,72],[84,90],[46,92],[30,92],[64,60]].map(([x,y])=>`<circle cx="${x}" cy="${y}" r="3" fill="#fff"/>`).join(''))+aS(skD,70)+
aL('M41 52Q34 74 25 90M59 52Q66 74 75 90',3.5,'#db2777')+aL('M7 91Q50 98 93 91',5,'#fff')+
aP(bdD,'#f472b6')+aS(bdD,62)+aL('M38 7Q50 17 62 7',5,'#fff')+aBt(50,28,2.5,'#fff')+aBt(50,37,2.5,'#fff')+
aP('M31 11Q22 12 19 24L9 62Q8 68 14 69H21Q25 68 26 63L33 38Z','#f472b6')+aP('M69 11Q78 12 81 24L91 62Q92 68 86 69H79Q75 68 74 63L67 38Z','#f472b6')+
aL('M10 61L25 62M90 61L75 62',5,'#fff')+aH('M18 28L13 50')+
aP(aR(29,42,42,9,2),'#e11d48',4.5)+aP('M49 51L40 70L47 66L50 72Z','#e11d48',4)+aP('M51 51L60 70L53 66L50 72Z','#e11d48',4)+
aP('M50 46Q36 34 33 46Q36 58 50 46Z','#e11d48',4.5)+aP('M50 46Q64 34 67 46Q64 58 50 46Z','#e11d48',4.5)+aP(aR(45,41,10,10,3),'#be123c',4);

/* 19 shirt */
const shtB='M38 8L18 15Q9 19 8 34L7 84Q7 88 12 88H27L28 92Q50 98 72 92L73 88H88Q93 88 93 84L92 34Q91 19 82 15L62 8Z';
const shirt=aP(shtB,'#7dd3fc')+aS(shtB,66)+
aL('M28 88L28 40Q28 24 22 16M72 88L72 40Q72 24 78 16',4)+
aP(aR(7,72,22,14,3),'#38bdf8',4.5)+aP(aR(71,72,22,14,3),'#38bdf8',4.5)+aBt(18,79,2.5,'#fff')+aBt(82,79,2.5,'#fff')+
aP(aR(45,20,10,76,0),'#5cc0f5',4)+aL('M50 24V92',3,'#fff','stroke-dasharray="1 7"')+
[32,46,60,74].map(y=>aBt(50,y,2.800,'#fff')).join('')+
aP('M58 42H73V54L65.500 60L58 54Z','#7dd3fc',4)+aL('M58 46H73',3.5,'#38bdf8')+
aP('M36 4L50 20L42 34L28 17Z','#bae6fd',4.5)+aP('M64 4L50 20L58 34L72 17Z','#bae6fd',4.5)+
aL('M14 36Q18 56 12 66M86 36Q82 56 88 66',3.5,'#38bdf8')+aH('M13 28L12 50');

/* 20 cap */
const capD='M10 66Q6 20 48 15Q84 12 92 58Q50 52 10 66Z';
const capV='M50 62Q74 52 96 62Q102 68 96 74Q90 82 76 80Q58 76 44 68Z';
const cap=`<g transform="translate(0 8)">`+aP(capV,'#b91c1c')+aL('M54 68Q74 64 92 70',3,'#fca5a5','stroke-dasharray="4 4"')+aS(capV,70)+
aP(capD,'#ef4444')+aS(capD,66)+aL('M48 15Q40 38 44 58M28 21Q20 40 22 63M68 16Q76 36 80 56',4)+
aBt(48,15,4,'#b91c1c')+aBt(38,32,2.3,'#7f1d1d')+aBt(58,34,2.3,'#7f1d1d')+aP(aR(2,60,18,10,3),'#fde047',4)+aH('M18 44Q20 30 32 23')+`</g>`;

/* 21 tie */
const tieK='M39 4H61L64 12Q66 22 60 26H40Q34 22 36 12Z',tieB='M41 24H59L72 84L50 98L28 84Z';
const tie=aU([tieK,tieB],'#dc2626')+
aG(tieB,`<g transform="rotate(-25 50 60)"><rect x="0" y="30" width="100" height="7" fill="#1e3a8a"/><rect x="0" y="42" width="100" height="3.500" fill="#fde047"/><rect x="0" y="54" width="100" height="7" fill="#1e3a8a"/><rect x="0" y="66" width="100" height="3.500" fill="#fde047"/><rect x="0" y="78" width="100" height="7" fill="#1e3a8a"/><rect x="0" y="90" width="100" height="3.500" fill="#fde047"/></g>`)+
aG(tieK,`<rect x="0" y="0" width="100" height="100" fill="#b91c1c"/>`)+aL('M40 14Q50 20 60 14',3.5,'#7f1d1d')+
aG(tieB+tieK,`<path d="M54 -10Q58 50 54 110H100V-10Z" fill="${SH}"/>`)+aL('M44 30L36 80',3.5,'#7f1d1d')+aH('M40 10Q38 16 41 21')+aH('M39 40L34 66');

/* 22 sneaker */
const snU='M10 34Q10 26 18 26H34Q38 44 56 50Q76 54 90 62Q98 66 98 76V80H10Z';
const sneaker=aP('M30 28Q31 12 44 15L47 38Z','#1d4ed8',4.5)+aP(snU,'#3b82f6')+aS(snU,70)+
aP('M10 36Q10 26 18 26H34Q35 31 36 36Z','#1d4ed8',4)+
aP('M74 56Q88 60 92 64Q98 68 98 76V80H72Q78 66 74 56Z','#fb923c',4)+
ln('M16 62Q36 66 58 55','#fde047',5,5)+
[[40,38],[47,43],[54,47]].map(([x,y])=>ln(`M${x-5} ${y+4}L${x+5} ${y-4}`,'#fff',3.5,4)).join('')+
aP(aR(6,80,92,12,6),'#1e3a8a',5)+aP(aR(4,68,94,18,9),'#fff',5.500)+aL('M10 77H90',3.5,'#cbd5e1')+aH('M16 38V56');

/* 23 scarf */
const fringe=(x,n,y,c)=>{let s='';const w=26/n;for(let i=0;i<n;i++){const a=x+i*w;s+=`<path d="M${a} ${y}V${y+7}Q${a+w/2} ${y+11} ${a+w} ${y+7}V${y}Z" fill="${c}" ${ST(4)}/>`}return s};
const tl=(x0,rot)=>{const d=`M${x0} 34H${x0+26}V88H${x0}Z`;return `<g transform="rotate(${rot} ${x0+13} 34)">`+fringe(x0,3,88,'#ef4444')+aP(d,'#ef4444')+aG(d,`<rect x="0" y="50" width="100" height="11" fill="#fff"/><rect x="0" y="71" width="100" height="11" fill="#fff"/><path d="M${x0+17} 0Q${x0+21} 50 ${x0+17} 110H100V0Z" fill="${SH}"/>`)+`</g>`};
const rg='<ellipse cx="50" cy="26" rx="38" ry="14" fill="none"';
const scarf=tl(25,4)+tl(49,-4)+
rg+` ${ST(32)}/>`+rg+` stroke="#ef4444" stroke-width="26"/>`+rg+` stroke="#fff" stroke-width="9"/>`+rg+` stroke="#b91c1c" stroke-width="26" stroke-dasharray="3.500 11"/>`+
`<ellipse cx="50" cy="26" rx="38" ry="14" fill="none" stroke="#fff" stroke-width="0"/>`+aL('M16 18Q40 8 62 10',4,HI);
/* 24 swimsuit */
const swB='M26 6H38Q38 18 50 20Q62 18 62 6H74Q76 22 76 32V80H54V60Q50 56 46 60V80H24V32Q24 22 26 6Z';
const swim=ln('M56 72Q75 56 94 72','#fb923c',4,6)+
`<g transform="translate(-14 4) scale(.95)">`+aP(swB,'#1e3a8a')+
aG(swB,`<rect x="0" y="0" width="31" height="100" fill="#fb923c"/><rect x="69" y="0" width="40" height="100" fill="#fb923c"/>`)+aS(swB,66)+
aL('M31 24V80M69 24V80',3.5,'#fff')+aL('M38 6Q38 18 50 20Q62 18 62 6',4.5,'#fde047')+aL('M25 74H45M55 74H75',4,'#fff')+aH('M42 30V50')+`</g>`+
`<circle cx="64" cy="80" r="12" fill="#38bdf8" ${ST(6)}/><circle cx="86" cy="80" r="12" fill="#38bdf8" ${ST(6)}/><circle cx="64" cy="80" r="12" fill="none" stroke="#fde047" stroke-width="3.500"/><circle cx="86" cy="80" r="12" fill="none" stroke="#fde047" stroke-width="3.500"/>`+aL('M58 75Q60 72 64 72M80 75Q82 72 86 72',3,'#fff');
/* 25 sunglasses */
const lnL='M10 32Q10 30 12 30H44Q46 30 46 32V50Q46 68 27 68Q10 68 10 50Z',lnR='M90 32Q90 30 88 30H56Q54 30 54 32V50Q54 68 73 68Q90 68 90 50Z';
const palm=dx=>`<g transform="translate(${dx} 0)">`+aL('M29 62Q30 54 33 46',3.5,'#86efac')+aL('M33 46Q25 38 17 44M33 46Q30 35 22 34M33 46Q41 36 42 44M33 46Q38 37 35 33',3.5,'#4ade80')+`</g>`;
const sunglasses=ln('M10 38L3 33M90 38L97 33','#f59e0b',6,6)+ln('M46 40Q50 35 54 40','#f59e0b',5,6)+
`<path d="${lnL}" fill="#1e293b" stroke="${K}" stroke-width="14" stroke-linejoin="round"/><path d="${lnR}" fill="#1e293b" stroke="${K}" stroke-width="14" stroke-linejoin="round"/>`+
`<path d="${lnL}" fill="#1e293b"/><path d="${lnR}" fill="#1e293b"/>`+palm(0)+palm(44)+
aL('M16 38L26 34M60 38L70 34',3.5,HI)+`<path d="${lnL}" fill="none" stroke="#f59e0b" stroke-width="7" stroke-linejoin="round"/><path d="${lnR}" fill="none" stroke="#f59e0b" stroke-width="7" stroke-linejoin="round"/>`+aL('M10 33H44M90 33H56',2.5,'#fde047');

add(
['5a86caaa-e4b9-4475-ab1e-75dc095b4150','بالطو',coat],
['439b07b8-a333-4f22-9532-ce356a2356fd','بدلة',suit],
['3a1b2571-baa1-49ea-9e20-5a04eb93939b','بنطلون',jeans],
['dd1f8b7c-0a0f-480e-822e-66f664892e4d','بيجامة',pyjama],
['d0e2271c-35e5-4f36-b186-b066e7844beb','تيشيرت',tshirt],
['09512a60-0201-4b28-9579-14a5bb568520','جاكيت',bomber],
['4df056cf-2ee1-4cef-8803-2c2e46f727e0','جزمة',shoe],
['5d6bc3b7-1d09-4fc7-909c-11aac50d9a3a','جلابية',galab],
['688c29a1-662e-462e-a8d3-b8e6250540ed','جوانتي',gloves],
['4a5f49a3-b631-45f0-8c3b-e856c03c942e','حزام',belt],
['3720e251-834a-4ff8-97c8-ba9c975ca2f3','ساعة إيد',watch],
['066b9b12-325a-4421-96d0-dc066cf04313','شبشب',flip],
['a1af4a57-b4c5-4767-b054-780f6b759261','شراب',socks],
['304e8bad-9aae-498b-bebd-34b6286fa1be','شنطة ضهر',backpack],
['a5a4f9db-70f2-42b0-b1bb-4f8ab6c2cd30','شورت',shorts],
['f919ccfb-f038-4bc7-9f49-4f5d01d8bd81','طاقية',beanie],
['fecfb95a-bd82-4717-ab8e-9fc15dc6ebf1','عباية',abaya],
['682d8af2-2fa5-4f72-a631-3823524db487','فستان',dress],
['57e6b5f4-c9fb-4686-b55f-a334ea21ab34','قميص',shirt],
['06154356-2670-4c58-8496-c06c83c59bcf','كاب',cap],
['2865639f-d6fc-4581-ab9c-c729a6a32ede','كرافتة',tie],
['05924ed3-2d4b-465f-8d0f-fdae1a94f386','كوتشي',sneaker],
['2b52c395-c86b-42a4-ab36-b2b878b64a1f','كوفية',scarf],
['7396bff0-695d-4066-9ff8-01d7d1ca6269','مايوه',swim],
['327769e1-d923-42b0-b420-51833d6eb7e0','نضارة شمس',sunglasses],
);
}
