/* The crew: every body has its own outline. Local origin = feet centre, y up is negative. */
const INK='#0b1622',ST=(w=5)=>`stroke="${INK}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"`;
const eye=(x,y,r,lx,ly,lid=0,c='#fff')=>`<g><circle cx="${x}" cy="${y}" r="${r}" fill="${c}" ${ST(4)}/><circle cx="${x+lx}" cy="${y+ly}" r="${r*.48}" fill="${INK}"/><circle cx="${x+lx+r*.17}" cy="${y+ly-r*.2}" r="${r*.16}" fill="#fff"/>${lid?`<path d="M${x-r} ${y}A${r} ${r} 0 0 1 ${x+r} ${y}Z" fill="${lid}" ${ST(4)}/>`:''}</g>`;
const mouth=(x,y,t)=>({smile:`<path d="M${x-10} ${y}q10 10 20 0" fill="none" ${ST(4.5)}/>`,o:`<ellipse cx="${x}" cy="${y+3}" rx="6" ry="8" fill="${INK}"/>`,flat:`<path d="M${x-9} ${y+3}h18" ${ST(4.5)}/>`,worry:`<path d="M${x-12} ${y+4}q4 -7 8 0t8 0t8 0" fill="none" ${ST(4)}/>`,grin:`<path d="M${x-16} ${y-3}h32q-2 19 -16 19t-16 -19z" fill="#fff" ${ST(4)}/><path d="M${x-14} ${y+5}h28" stroke="${INK}" stroke-width="2.5"/>`,smirk:`<path d="M${x-13} ${y+2}q14 12 27 -7" fill="none" ${ST(5)}/><path d="M${x+11} ${y-8}l6 3" ${ST(4)}/>`}[t]||'');
const sh='rgba(0,0,0,.17)',hi='rgba(255,255,255,.4)';
const hand=(x,y,c,r=11)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${c}" ${ST(4.5)}/>`;
const CREW={
/* tall, cap turned sideways */
tall:({lx=4,ly=0,m='smile'}={})=>`<path d="M-37 0V-128C-37 -176 37 -176 37 -128V0Z" fill="#4aa3f0" ${ST()}/><path d="M14 -158C40 -146 35 -110 35 -3H18C22 -60 26 -120 14 -158Z" fill="${sh}"/><path d="M-26 -122v36" stroke="${hi}" stroke-width="6" stroke-linecap="round"/>
<path d="M-39 -134C-40 -188 40 -188 39 -134Z" fill="#f5b83d" ${ST()}/><path d="M-36 -134h-24q-8 0 -5 -8q5 -9 26 -8z" fill="#f5b83d" ${ST()}/><path d="M16 -170c14 6 20 18 20 33H22c1 -14 0 -24 -6 -33z" fill="${sh}"/>
${eye(-15,-108,14,lx,ly)}${eye(16,-108,14,lx,ly)}${mouth(1,-78,m)}`,
/* short and square, glasses, one raised brow */
box:({lx=4,ly=0,m='flat'}={})=>`<path d="M-55 0V-78Q-55 -98 -35 -98H35Q55 -98 55 -78V0Z" fill="#2f6fd0" ${ST()}/><path d="M32 -96q21 0 21 20V-3H35Z" fill="${sh}"/><path d="M-22 -98q-4 -20 8 -22q-2 10 6 11q4 -14 16 -13q-6 9 2 13q6 4 4 11z" fill="#17365f" ${ST()}/>
${eye(-21,-62,18,lx,ly)}${eye(23,-62,18,lx,ly)}<path d="M-3 -62h8M-39 -64l-14 -5M41 -64l12 -5" ${ST(5)}/><circle cx="-21" cy="-62" r="20" fill="none" stroke="#f5b83d" stroke-width="5"/><circle cx="23" cy="-62" r="20" fill="none" stroke="#f5b83d" stroke-width="5"/><path d="M10 -91l26 -4" ${ST(5)}/>${mouth(1,-28,m)}`,
/* round, hijab */
round:({lx=-4,ly=0,m='o'}={})=>`<path d="M-54 0C-62 -52 -44 -118 0 -118S62 -52 54 0Z" fill="#7dd3fc" ${ST()}/><path d="M20 -112C58 -92 58 -40 51 -3H34C44 -40 42 -84 20 -112Z" fill="${sh}"/>
<ellipse cx="0" cy="-70" rx="35" ry="33" fill="#3b8be6" ${ST(4.5)}/><path d="M-46 -36Q0 -8 46 -34L42 -16Q0 8 -46 -18Z" fill="#38bdf8" ${ST(4.5)}/><path d="M-30 -104q10 -8 22 -8" stroke="${hi}" stroke-width="6" stroke-linecap="round" fill="none"/>
${eye(-14,-74,13,lx,ly)}${eye(15,-74,13,lx,ly)}${mouth(1,-54,m)}`,
/* pear, sleepy */
pear:({lx=-4,ly=2,m='flat'}={})=>`<path d="M-52 0C-60 -50 -34 -72 -28 -104C-22 -142 22 -142 28 -104C34 -72 60 -50 52 0Z" fill="#5b7cfa" ${ST()}/><path d="M12 -131C38 -118 26 -88 40 -66C54 -44 53 -20 50 -3H34C38 -50 18 -90 12 -131Z" fill="${sh}"/><path d="M-3 -132q-4 -18 10 -22M4 -132q8 -12 18 -8" fill="none" ${ST(5)}/>
${eye(-13,-96,13,lx,ly,'#3f58c4')}${eye(15,-96,13,lx,ly,'#3f58c4')}${mouth(1,-68,m)}`,
/* the imposter: messy tuft, purple mask, bad at pretending */
imp:({lx=5,ly=0,m='grin',sweat=1,raise=0}={})=>`<path d="M-22 -124C-30 -150 -4 -166 34 -160C26 -154 24 -150 25 -146C34 -148 40 -146 46 -140C34 -138 30 -132 26 -122Z" fill="#4a0f1a" ${ST()}/><path d="M-52 0C-58 -40 -56 -84 -48 -108C-38 -140 38 -140 48 -108C56 -84 58 -40 52 0Z" fill="#ef4444" ${ST(5.5)}/><path d="M22 -129C46 -122 54 -84 49 -3H31C39 -50 38 -100 22 -129Z" fill="${sh}"/><path d="M-39 -58v26" stroke="${hi}" stroke-width="7" stroke-linecap="round"/>
<path d="M-55 -102C-40 -112 -18 -110 0 -100C18 -110 40 -112 55 -102C58 -80 44 -64 26 -64C12 -64 6 -72 0 -78C-6 -72 -12 -64 -26 -64C-44 -64 -58 -80 -55 -102Z" fill="#7c3aed" ${ST()}/><path d="M52 -100q12 -8 20 -4q-6 6 -5 14q-8 -2 -16 -1z" fill="#7c3aed" ${ST(4)}/>
${eye(-24,-86,15,lx,ly)}${eye(25,-86,15,lx,ly)}<path d="M-40 ${-117-raise}q12 -8 26 -2M16 -117q13 -4 25 4" fill="none" ${ST(6)}/>${mouth(2,-40,m)}${sweat?`<path d="M-62 -122q-9 13 0 17q9 -4 0 -17z" fill="#bae6fd" ${ST(3.5)}/>`:''}`};
const put=(k,x,y,s=1,o={},r=0)=>`<g transform="translate(${x} ${y}) rotate(${r}) scale(${s})">${CREW[k](o)}</g>`;
const card=(x,y,r,c='#fff',t='')=>`<g transform="translate(${x} ${y}) rotate(${r})"><rect x="-25" y="-34" width="50" height="68" rx="9" fill="${c}" ${ST(4.5)}/>${t}</g>`;
const words=`<path d="M-13 -14h26M-13 -1h26M-13 12h15" stroke="#3F72AF" stroke-width="6" stroke-linecap="round"/>`;
const q=(c='#fff')=>`<text x="0" y="15" text-anchor="middle" font-family="B" font-weight="800" font-size="46" fill="${c}">؟</text>`;
