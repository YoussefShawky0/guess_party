/* Season art: 200x200 characters. t goes 0..1 for one loop of movement.
   Drawn by season.html, exported by season.py. Needs crew.js. */
/* 200x200 characters. t goes 0..1 for one loop of movement. */
const TAU=Math.PI*2,sin=(t,k=1,p=0)=>Math.sin(TAU*(t*k+p));
let uid=0;
const blinkAt=t=>t>.46&&t<.54;
const eye2=(x,y,r,t,c='#fff',lx=3,ly=0,ink=INK)=>blinkAt(t)?`<path d="M${x-r} ${y}q${r} ${r*.7} ${2*r} 0" fill="none" ${ST(5)}/>`:`<circle cx="${x}" cy="${y}" r="${r}" fill="${c}" ${ST(4.5)}/><circle cx="${x+lx}" cy="${y+ly}" r="${r*.5}" fill="${ink}"/><circle cx="${x+lx+r*.18}" cy="${y+ly-r*.22}" r="${r*.18}" fill="#fff"/>`;
const spark=(x,y,s,o=1)=>`<path transform="translate(${x} ${y}) scale(${s})" opacity="${o}" d="M0 -10Q1.5 -1.5 10 0Q1.5 1.5 0 10Q-1.5 1.5 -10 0Q-1.5 -1.5 0 -10Z" fill="#ffe08a"/>`;
const halo=t=>`<circle cx="100" cy="98" r="${80+3*sin(t)}" fill="#ffd76a" opacity=".14"/>`;
const twinkles=t=>`${spark(24,50,1.1,.4+.6*Math.abs(sin(t)))}${spark(178,44,.9,.4+.6*Math.abs(sin(t,1,.3)))}${spark(183,104,.6,.4+.6*Math.abs(sin(t,1,.15)))}`;
const pom=(x,y,c,r=7)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${c}" ${ST(4)}/>`;
const collar=(a,b,c)=>`<path d="M52 206C54 184 76 168 100 168S146 184 148 206Z" fill="${a}" ${ST(4.5)}/><path d="M64 206C66 191 82 179 100 179S134 191 136 206Z" fill="${b}" ${ST(3.5)}/><path d="M77 206C79 197 88 190 100 190S121 197 123 206Z" fill="${c}" ${ST(3.5)}/>`;
const SEASON={
/* cat in a striped royal headcloth */
cat:(t=.1)=>{const id='c'+uid++,b=sin(t)*2.2,g=.55+.45*sin(t,1,.2),ear=blinkAt((t+.25)%1)?-5:0;return `
<circle cx="100" cy="96" r="${78+3*g}" fill="#ffd76a" opacity=".14"/>${spark(26,46,1.1,.4+.6*Math.abs(sin(t,1)))}${spark(176,40,.9,.4+.6*Math.abs(sin(t,1,.3)))}${spark(181,98,.6,.4+.6*Math.abs(sin(t,1,.15)))}
<path d="M46 204C46 176 68 160 100 160S154 176 154 204Z" fill="#27364f" ${ST()}/>
<g transform="translate(0 ${b})"><clipPath id="${id}"><path d="M50 66C60 34 140 34 150 66L178 152Q170 178 140 172L60 172Q30 178 22 152Z"/></clipPath>
<g clip-path="url(#${id})"><rect x="10" y="20" width="180" height="170" fill="#f5b83d"/>${[0,1,2,3,4,5,6].map(i=>`<path d="M10 ${74+i*20}Q100 ${36+i*20} 190 ${74+i*20}v9Q100 ${45+i*20} 10 ${83+i*20}Z" fill="#1f5fbf"/>`).join('')}<path d="M150 60L190 160V190H150Z" fill="${sh}"/></g>
<path d="M50 66C60 34 140 34 150 66L178 152Q170 178 140 172L60 172Q30 178 22 152Z" fill="none" ${ST()}/></g>
<path d="M56 204C58 184 78 168 100 168S142 184 144 204Z" fill="#f5b83d" ${ST(4.5)}/><path d="M66 204C68 190 82 178 100 178S132 190 134 204Z" fill="#14b8a6" ${ST(3.5)}/><path d="M78 204C80 195 88 188 100 188S120 195 122 204Z" fill="#ef4444" ${ST(3.5)}/>
<g transform="translate(0 ${b})"><path d="M56 88L${48+ear} 22L92 62Z" fill="#33455f" ${ST()}/><path d="M61 74L${56+ear} 40L79 62Z" fill="#f59eb0"/><path d="M144 88L152 22L108 62Z" fill="#33455f" ${ST()}/><path d="M139 74L144 40L121 62Z" fill="#f59eb0"/><circle cx="${51+ear}" cy="50" r="8" fill="none" stroke="${INK}" stroke-width="7"/><circle cx="${51+ear}" cy="50" r="8" fill="none" stroke="#f5b83d" stroke-width="3.5"/>
<path d="M48 104C46 66 154 66 152 104C154 140 128 158 100 158S46 140 48 104Z" fill="#33455f" ${ST()}/><path d="M128 78C152 88 152 128 124 152C150 144 153 122 151 100C149 86 140 80 128 78Z" fill="${sh}"/>
<path d="M53 88Q100 58 147 88L149 100Q100 74 51 100Z" fill="#f5b83d" ${ST(4.5)}/><circle cx="100" cy="76" r="${9}" fill="#14b8a6" ${ST(4)}/><circle cx="97" cy="73" r="2.6" fill="#fff"/>
<path d="M60 112Q46 112 40 104M140 112Q154 112 160 104" fill="none" ${ST(6)}/>
${eye2(77,113,15,t,'#7ff5e3',3)}${eye2(123,113,15,t,'#7ff5e3',3)}
<path d="M94 130h12l-6 7z" fill="#f59eb0" ${ST(3)}/><path d="M100 137q-1 9 -11 7M100 137q1 9 11 7" fill="none" ${ST(4)}/><path d="M60 134l-20 -3M60 141l-18 5M140 134l20 -3M140 141l18 5" ${ST(3)}/></g>`},
mummy:(t=.1)=>{const b=sin(t)*2,w=sin(t,1,.1)*7,g=.6+.4*Math.abs(sin(t,2)),id='m'+uid++;return `${halo(t)}${twinkles(t)}
<path d="M44 206C46 178 66 162 100 162S154 178 156 206Z" fill="#f3e3bd" ${ST()}/><path d="M50 190Q100 172 150 190M46 203Q100 186 154 203" fill="none" stroke="#c9ae78" stroke-width="4"/>
<g transform="translate(0 ${b})">
<path d="M148 128C${168+w/2} 122 ${166+w} 142 ${184+w} 136L${182+w} 151C${164+w} 157 ${162+w/2} 142 144 146Z" fill="#f3e3bd" ${ST(4.5)}/>
<path d="M44 102C42 34 158 34 156 102C158 144 134 166 100 166S42 144 44 102Z" fill="#f3e3bd" ${ST()}/>
<clipPath id="${id}"><path d="M44 102C42 34 158 34 156 102C158 144 134 166 100 166S42 144 44 102Z"/></clipPath><g clip-path="url(#${id})"><path d="M40 88Q100 72 162 92V128Q100 134 40 124Z" fill="#3b2417"/><path d="M40 66Q96 40 160 74M60 46Q110 40 150 60M40 138Q100 150 162 134M46 154Q100 160 150 148M40 128L74 160M118 130L160 150" fill="none" stroke="#c9ae78" stroke-width="4.500"/><path d="M130 40C156 60 156 140 124 168H170V40Z" fill="${sh}"/></g>
<path d="M44 102C42 34 158 34 156 102C158 144 134 166 100 166S42 144 44 102Z" fill="none" ${ST()}/>
${eye2(76,106,18,t,'#ffd45e',3)}${eye2(125,107,15,t,'#ffd45e',3)}<path d="M108 88L150 82L154 97L112 101Z" fill="#f3e3bd" ${ST(4.5)}/>
<path d="M88 144q13 10 25 -2" fill="none" ${ST(5)}/><path d="M104 146l2 8l6 -4" fill="#fff" ${ST(3)}/>
<path d="M48 74Q100 40 152 74L149 86Q100 55 51 86Z" fill="#f5b83d" ${ST(4.5)}/>
<g transform="translate(100 58)"><path d="M-10 0Q-34 -20 -44 4Q-26 14 -8 8ZM10 0Q34 -20 44 4Q26 14 8 8Z" fill="#38bdf8" ${ST(4)}/><ellipse rx="13" ry="16" cy="2" fill="#1f5fbf" ${ST(4.5)}/><path d="M0 -8V17M-12 -3Q0 3 12 -3" ${ST(3)} fill="none"/><circle cy="-19" r="8" fill="#ef4444" ${ST(4)}/><circle cx="-2.500" cy="-21.500" r="2.200" fill="#fff" opacity="${g}"/></g></g>`},
hippo:(t=.1)=>{const b=sin(t)*2,e=blinkAt((t+.25)%1)?6:0,s=sin(t,1,.1)*5,B='#2fa8dc',L='#0f4c81',id='h'+uid++;const lotus=(x,y,k,r=0)=>`<g transform="translate(${x} ${y}) rotate(${r}) scale(${k})" fill="none" stroke="${L}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"><path d="M0 14V34M-14 -4Q-12 14 0 14Q12 14 14 -4L6 4L0 -10L-6 4Z"/></g>`;return `${halo(t)}${twinkles(t)}
<path d="M40 206C42 176 64 158 100 158S158 176 160 206Z" fill="${B}" ${ST()}/>${collar('#f5b83d','#ef4444','#14b8a6')}
<g transform="translate(0 ${b})">
<ellipse cx="${54-e/2}" cy="46" rx="15" ry="17" fill="${B}" ${ST()}/><ellipse cx="${54-e/2}" cy="48" rx="7" ry="9" fill="#f59eb0"/><ellipse cx="146" cy="46" rx="15" ry="17" fill="${B}" ${ST()}/><ellipse cx="146" cy="48" rx="7" ry="9" fill="#f59eb0"/>
<path d="M50 84C48 36 152 36 150 84C166 94 172 116 164 138C156 162 128 168 100 168S44 162 36 138C28 116 34 94 50 84Z" fill="${B}" ${ST()}/>
<clipPath id="${id}"><path d="M50 84C48 36 152 36 150 84C166 94 172 116 164 138C156 162 128 168 100 168S44 162 36 138C28 116 34 94 50 84Z"/></clipPath><g clip-path="url(#${id})"><path d="M32 134C36 100 70 104 100 104S164 100 168 134C168 160 130 170 100 170S32 160 32 134Z" fill="#7dd3f5"/>${lotus(52,132,.62,-14)}${lotus(148,132,.62,14)}<path d="M134 48C158 70 150 96 158 112C168 138 150 162 120 170H176V48Z" fill="${sh}"/></g>
<path d="M50 84C48 36 152 36 150 84C166 94 172 116 164 138C156 162 128 168 100 168S44 162 36 138C28 116 34 94 50 84Z" fill="none" ${ST()}/>
${eye2(77,83,15,t,'#fff',3)}${eye2(123,83,15,t,'#fff',3)}<path d="M62 63q12 -7 24 0M114 63q12 -7 24 0" fill="none" ${ST(4.5)}/>
<ellipse cx="80" cy="116" rx="5" ry="7" fill="${INK}"/><ellipse cx="120" cy="116" rx="5" ry="7" fill="${INK}"/><path d="M66 138Q100 160 134 138" fill="none" ${ST(5)}/><path d="M76 143h12v10q-7 3 -12 -2zM112 144h12v7q-5 5 -12 2z" fill="#fff" ${ST(3.5)}/>
<g transform="rotate(${s} 100 50)"><path d="M100 48C74 48 66 30 64 16Q80 18 86 28Q90 10 100 0Q110 10 114 28Q120 18 136 16C134 30 126 48 100 48Z" fill="#f9a8d4" ${ST()}/><path d="M100 46C88 38 88 18 100 6C112 18 112 38 100 46Z" fill="#fff" ${ST(4)}/><path d="M78 50Q100 40 122 50Q100 60 78 50Z" fill="#22c55e" ${ST(4)}/></g></g>`},
croc:(t=.1)=>{const b=sin(t)*2,s=sin(t,1,.1)*6,j=2+2*Math.max(0,sin(t,2)),G='#4fb84a',id='r'+uid++;return `${halo(t)}${twinkles(t)}
<path d="M46 206C46 178 66 160 100 160S154 178 154 206Z" fill="${G}" ${ST()}/>${collar('#1f5fbf','#f5b83d','#ef4444')}
<g transform="translate(0 ${b})">
<path d="M52 138Q100 ${168+j*2} 148 138L142 154Q100 ${182+j*2} 58 154Z" fill="#7f1d1d" ${ST()}/><path d="M54 146Q100 ${170+j*2} 146 146L140 160Q100 ${184+j} 60 160Z" fill="#8fd67f" ${ST()}/>
<path d="M56 62C50 88 34 104 36 126C38 146 66 150 100 150S162 146 164 126C166 104 150 88 144 62Z" fill="${G}" ${ST()}/>
<clipPath id="${id}"><path d="M56 62C50 88 34 104 36 126C38 146 66 150 100 150S162 146 164 126C166 104 150 88 144 62Z"/></clipPath><g clip-path="url(#${id})"><path d="M128 60C150 90 158 120 132 152H170V60Z" fill="${sh}"/><path d="M92 92h16M88 104h24" stroke="#2f8a3c" stroke-width="6" stroke-linecap="round"/></g>
<path d="M50 138l7 13l8 -11zM74 145l7 13l8 -12zM112 146l7 12l8 -13zM136 140l7 11l7 -13z" fill="#fff" ${ST(3.5)}/>
<path d="M76 122q7 -9 14 0M110 122q7 -9 14 0" fill="none" ${ST(5.5)}/>
<circle cx="70" cy="62" r="25" fill="${G}" ${ST()}/><circle cx="130" cy="62" r="25" fill="${G}" ${ST()}/>
${eye2(70,64,17,t,'#ffe27a',3)}${eye2(130,64,17,t,'#ffe27a',3)}
<path d="M44 50Q100 18 156 50L160 34Q132 26 126 8Q112 20 100 2Q88 20 74 8Q68 26 40 34Z" fill="#f5b83d" ${ST()}/><path d="M140 32Q130 24 126 8L118 16Q124 34 134 40L156 50L160 34Z" fill="${sh}"/><path d="M50 40Q100 16 150 40" fill="none" stroke="#ef4444" stroke-width="5"/><circle cx="100" cy="27" r="8" fill="#38bdf8" ${ST(4)}/><circle cx="72" cy="31" r="5" fill="#fff" ${ST(3)}/><circle cx="128" cy="31" r="5" fill="#fff" ${ST(3)}/>
<g transform="rotate(${s} 160 92)"><path d="M160 88v14" ${ST(4)}/>${pom(160,104,'#38bdf8',6)}<path d="M154 110h12l3 16h-18z" fill="#f5b83d" ${ST(4)}/></g><g transform="rotate(${-s} 40 92)"><path d="M40 88v14" ${ST(4)}/>${pom(40,104,'#38bdf8',6)}<path d="M34 110h12l3 16H31z" fill="#f5b83d" ${ST(4)}/></g></g>`}
};
/* rings around a 200 box, hole radius 70 */
const seg=(n,r0,r1,cols)=>Array.from({length:n},(_,i)=>{const a=i*TAU/n,b=(i+1)*TAU/n,p=(r,x)=>`${100+r*Math.cos(x)} ${100+r*Math.sin(x)}`;return `<path d="M${p(r0,a)}A${r0} ${r0} 0 0 1 ${p(r0,b)}L${p(r1,b)}A${r1} ${r1} 0 0 0 ${p(r1,a)}Z" fill="${cols[i%cols.length]}" ${ST(2.5)}/>`}).join('');
const royalRing=()=>`<circle cx="100" cy="100" r="84" fill="none" stroke="${INK}" stroke-width="33"/><circle cx="100" cy="100" r="96" fill="none" stroke="#f5b83d" stroke-width="5"/>${seg(28,78,92,['#1f5fbf','#f5b83d','#14b8a6','#f5b83d'])}<circle cx="100" cy="100" r="74" fill="none" stroke="#f5b83d" stroke-width="6"/><circle cx="100" cy="8" r="13" fill="#ef4444" ${ST(4.5)}/><path d="M86 8Q58 -8 34 14Q58 22 86 14ZM114 8Q142 -8 166 14Q142 22 114 14Z" fill="#f5b83d" ${ST(4.5)}/>`;
const coin=(s=1,x=0,y=0)=>`<g transform="translate(${x} ${y}) scale(${s})"><circle cx="50" cy="54" r="42" fill="#b7811a" ${ST(6)}/><circle cx="50" cy="47" r="42" fill="#f5b83d" ${ST(6)}/><circle cx="50" cy="47" r="32" fill="#ffd66e"/><path d="M22 40C30 33 42 34 50 40C58 34 70 33 78 40C80 53 72 62 62 62C55 62 53 57 50 54C47 57 45 62 38 62C28 62 20 53 22 40Z" fill="#8a5a10"/><ellipse cx="37" cy="48" rx="6" ry="5" fill="#ffd66e"/><ellipse cx="63" cy="48" rx="6" ry="5" fill="#ffd66e"/></g>`;
const pyramid=(x,y,w,h)=>`<path d="M${x} ${y-h}L${x+w} ${y}H${x-w}Z" fill="#f5b83d" ${ST()}/><path d="M${x} ${y-h}L${x+w} ${y}H${x+w*.25}Z" fill="#b7811a" ${ST(4)}/>`;
const pyramidDance=(t=.1)=>`${Array.from({length:10},(_,i)=>`<path d="M100 70L${100+130*Math.cos((i+t*2)*TAU/10)} ${70+130*Math.sin((i+t*2)*TAU/10)}L${100+130*Math.cos((i+.45+t*2)*TAU/10)} ${70+130*Math.sin((i+.45+t*2)*TAU/10)}Z" fill="#ffe08a" opacity=".28"/>`).join('')}${pyramid(100,194,96,92)}${put('tall',100,110-Math.abs(sin(t))*8,.62,{lx:0,ly:-3,m:'grin'})}${pyramid(30,194,30,34)}${pyramid(172,194,30,34)}`;
const bag=()=>`<path d="M60 70C10 110 10 196 100 196S190 110 140 70Z" fill="#b45309" ${ST()}/><path d="M128 76C166 110 170 180 118 195C188 192 186 108 140 70Z" fill="${sh}"/><path d="M56 40Q78 52 100 40Q122 52 144 40L134 72H66Z" fill="#b45309" ${ST()}/><rect x="58" y="64" width="84" height="14" rx="7" fill="#f5b83d" ${ST(4.5)}/>${coin(.72,64,94)}`;
const py=(x,y,w,h,c,d)=>`<path d="M${x} ${y-h}L${x+w} ${y}H${x-w}Z" fill="${c}"/><path d="M${x} ${y-h}L${x+w} ${y}H${x+w*.2}Z" fill="${d}"/>`;
const palm=(x,y,s)=>`<g transform="translate(${x} ${y}) scale(${s})"><path d="M0 0Q-8 -40 4 -78" fill="none" stroke="#2b0f33" stroke-width="9" stroke-linecap="round"/><path d="M4 -78Q-20 -100 -46 -78Q-22 -86 4 -78Q-34 -76 -40 -48Q-22 -72 4 -78Q22 -104 50 -84Q26 -88 4 -78Q40 -78 46 -50Q28 -72 4 -78Q0 -108 20 -118Q12 -96 4 -78Z" fill="#2b0f33"/></g>`;
const scene=`<svg width="390" height="262"><rect width="390" height="262" fill="#6d2a7e"/><path d="M0 120H390V262H0Z" fill="#8f3a78"/><circle cx="112" cy="138" r="74" fill="#c65a5a"/><circle cx="112" cy="138" r="54" fill="#f5b83d"/>${[[40,96],[250,104],[330,70],[200,86],[300,130]].map(([x,y])=>spark(x,y,.6,.8)).join('')}${py(112,222,116,112,'#e59a3c','#a8611f')}${py(20,222,66,64,'#c97f30','#8a4b1c')}<path d="M0 214Q100 196 200 216T390 206V262H0Z" fill="#4a1a56"/>${palm(28,232,.8)}</svg>`;
