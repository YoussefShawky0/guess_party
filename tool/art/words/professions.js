/* professions. */
{
const C=(x,y,r,f,w=5)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${f}" ${ST(w)}/>`;
let aN=0;
const aR=(x,y,w,h,r)=>`M${x+r} ${y}H${x+w-r}Q${x+w} ${y} ${x+w} ${y+r}V${y+h-r}Q${x+w} ${y+h} ${x+w-r} ${y+h}H${x+r}Q${x} ${y+h} ${x} ${y+h-r}V${y+r}Q${x} ${y} ${x+r} ${y}Z`;
const aP=(d,f,w)=>`<path d="${d}" fill="${f}" ${w?ST(w):O}/>`;
const aU=(ds,f)=>ds.map(d=>`<path d="${d}" fill="${K}" stroke="${K}" stroke-width="11" stroke-linejoin="round"/>`).join('')+ds.map(d=>`<path d="${d}" fill="${f}"/>`).join('');
const aS=(d,x0)=>{const id='qpr'+aN++;return `<clipPath id="${id}"><path d="${d}"/></clipPath><path d="M${x0} -10Q${x0+5} 50 ${x0} 110H120V-10Z" fill="${SH}" clip-path="url(#${id})"/>`};
const aH=d=>`<path d="${d}" fill="none" stroke="${HI}" stroke-width="4" stroke-linecap="round"/>`;
const aDr=(x,y,s,c,w=4)=>`<path transform="translate(${x} ${y}) scale(${s})" d="M0 -10Q8 2 8 6A8 8 0 0 1 -8 6Q-8 2 0 -10Z" fill="${c}" ${ST(w/s)}/>`;
const aStar=(x,y,s,c)=>`<path transform="translate(${x} ${y}) scale(${s})" d="M0 -12Q2 -2 12 0Q2 2 0 12Q-2 2 -12 0Q-2 -2 0 -12Z" fill="${c}" ${ST(3.5/s)}/>`;
const aFlame=(x,y,s)=>`<g transform="translate(${x} ${y}) scale(${s})"><path d="M0 -16Q15 2 0 16Q-15 2 0 -16Z" fill="#fb923c" ${ST(4.5/s)}/><path d="M0 -2Q7 6 0 13Q-7 6 0 -2Z" fill="#fde047"/></g>`;
const aBub=(x,y,r)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="#e0f7ff" ${ST(4)}/>`;
const aCloud=cs=>cs.map(([x,y,r])=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${K}" stroke="${K}" stroke-width="11"/>`).join('')+cs.map(([x,y,r])=>`<circle cx="${x}" cy="${y}" r="${r}" fill="#fff"/>`).join('');
const white = '#f8fafc', ice = '#bae6fd', steelBlue = '#94a3b8';
const yellow = '#fbbf24', orange = '#fb923c', red = '#ef4444';
const blue = '#3b82f6', cyan = '#38bdf8', navy = '#264b80', teal = '#14b8a6';
const green = '#22c55e', purple = '#8b5cf6', pink = '#f472b6';
const lime = '#86db50', brown = '#b96534', tan = '#efad58';
const tones = { light:'#ffc691', tan:'#e8a06f', golden:'#c28149', brown:'#c4875c', deep:'#a9693f' };
const skinShades = { [tones.brown]:'#ad6f48', [tones.deep]:'#935633' };
const seam = d => '<path d="' + d + '" fill="none" ' + ST(4) + '/>';
const mark = (d, color, w=4) => '<path d="' + d + '" fill="none" stroke="' + color +
  '" stroke-width="' + w + '" stroke-linecap="round" stroke-linejoin="round"/>';
const fill = (d, color) => '<path d="' + d + '" fill="' + color + '"/>';
const box = (x,y,w,h,r,color,stroke) => aP(aR(x,y,w,h,r),color,stroke);
const tube = (d,color,w,outline=6) => ln(d,color,w,outline);
const shaded = (d,color,x,shine='',outline=O,shadeColor=SH) => {
  const id = 'qpr' + aN++;
  const right = 'M'+x+' -70Q'+(x+5)+' 26 '+x+' 110H120V-70Z';
  const shade = '<defs><clipPath id="'+id+'"><path d="'+d+'"/></clipPath></defs>' +
    '<g clip-path="url(#'+id+')">'+fill(right,shadeColor)+'</g>';
  return fill(d,color) + shade + '<path d="'+d+'" fill="none" '+outline+'/>' + (shine ? aH(shine) : '');
};
const move = (x,y,svg) => '<g transform="translate(' + x + ' ' + y + ')">' + svg + '</g>';
const tilt = (x,y,angle,svg) => '<g transform="translate(' + x + ' ' + y + ') rotate(' + angle + ')">' + svg + '</g>';

const shoulders = 'M5 91V82Q5 67 20 62L29 59H44L54 62Q67 67 67 82V91Q67 96 61 96H11Q5 96 5 91Z';
const head = 'M13 43C13 25 21 17 36 17S59 25 59 43C59 57 49 66 36 66S13 57 13 43Z';
const hood = 'M11 60C8 49 9 30 17 20C25 9 46 8 55 19C65 31 60 52 68 67Q58 82 39 82Q24 79 12 68Z';
const opening = 'M17 42Q17 25 36 22Q53 26 54 43C55 55 48 65 36 66C24 66 17 56 17 42Z';
const sidePart = 'M13 41Q9 22 23 16Q33 11 43 16Q51 12 58 26Q63 34 58 41L50 30Q37 33 28 24Q25 35 13 41Z';
const cropped = 'M13 40Q9 26 20 20Q19 15 26 13L32 18Q39 12 49 17Q61 21 59 39Q49 37 44 28Q33 37 21 34Z';
const smile = 'M31 55Q36 60 41 55';
const tie = color => aP('M31 66H41L40 73L44 86L36 92L29 86L33 73Z',color,4);
const collar = color => aP('M17 64L27 60L36 69L29 78Z M55 64L45 60L36 69L43 78Z',color,4);
const flower = (x,y,color) => move(x,y,
  aP('M0 -5C4 -10 9 -6 6 -2C12 0 10 6 5 5C5 11 -2 11 -3 5C-9 8 -12 2 -7 -1C-11 -7 -4 -10 0 -5Z',color,3.5) +
  '<circle r="2.6" fill="' + yellow + '"/>');

function bust({
  x=0, y=0, skin, shirt, outfit='', hat='', hair='', hairColor='#273849',
  hijab='', bloom=pink, face='smile', look=1, brow='', glasses='', moustache=false,
  behind='', front='', faceExtra='', faceRim=O, clearFace=false,
}) {
  const faceShape = hijab ? opening : head;
  const skinShade = skinShades[skin];
  const definedFace = clearFace || Boolean(skinShade);
  const definedEyes = definedFace && !glasses;
  const browMark = brow || (definedFace ? 'M22 36Q25 34 29 35M42 35Q46 34 49 36' : '');
  const faceMark = {
    smile, grin:'M29 54H43Q42 62 36 62Q30 62 29 54Z',
    flat:'M31 57H41', smirk:'M31 58Q37 60 42 54', o:'M33 57a3 4 0 1 0 6 0a3 4 0 1 0 -6 0',
  }[face];
  const mouthInk = definedFace ? '#591f18' : K;
  const mouthMark = definedFace && moustache ? 'M32 60Q36 62 40 60' : faceMark;
  const moustacheMark = definedFace
    ? 'M36 54Q32 51 28 53L25 55Q29 58 36 56Q43 58 47 55L44 53Q40 51 36 54Z'
    : 'M36 52Q32 48 28 52L24 54Q30 59 36 55Q42 59 48 54L44 52Q40 48 36 52Z';
  return move(x,y, behind + shaded(shoulders,shirt,53) + outfit +
    (hijab ? shaded(hood,hijab,48,'M16 32Q18 23 24 20') : '') +
    shaded(faceShape,skin,46,'',faceRim,skinShade) + (hair ? shaded(hair,hairColor,47) : '') +
    (browMark ? mark(browMark,K,definedFace?3.5:4) : '') +
    eye(glasses?24.5:26,definedEyes?45.5:44,definedEyes?6.6:7.3,look,0) +
    eye(glasses?46.5:45,definedEyes?45.5:44,definedEyes?6.6:7.3,look,0) +
    (glasses ? tube('M33 43Q35.5 40 38 43',glasses,3.5,3.5) +
      mark('M16 44a8.5 8.5 0 1 0 17 0a8.5 8.5 0 1 0 -17 0M38 44a8.5 8.5 0 1 0 17 0a8.5 8.5 0 1 0 -17 0',glasses,3.5) : '') +
    (definedFace ? mark('M34.5 50.5Q36 52 37.5 50.5','#6c3926',3) : '') +
    (face === 'grin' ? aP(faceMark,white,3.5) : face === 'o' ? (definedFace ? fill(faceMark,mouthInk) : aP(faceMark,K,3.5)) : mark(mouthMark,mouthInk,4)) +
    (moustache ? fill(moustacheMark,K) : '') +
    faceExtra + hat + (hijab ? flower(53,25,bloom) : '') + front);
}

const cap = (color, brimColor=color) =>
  shaded('M11 33Q11 13 29 10Q44 8 54 17Q60 23 61 33Z',color,47,'M20 23Q24 18 31 17') +
  aP('M10 32Q38 30 59 31Q73 35 70 40Q66 45 47 38H12Q8 38 10 32Z',brimColor,4.5);
const coat = color => aP('M24 62L31 70L36 91L42 70L49 62L55 66L49 78L45 80L48 83L40 95H32L23 83L27 80L21 77L17 66Z',color,4);
const handAt = (x,y,skin) => C(x,y,6.5,skin,4.5);
const scissors = (x,y,angle,color) => tilt(x,y,angle,
  aP('M-4 12L-13 -28Q-14 -31 -10 -29L9 -1L7 12Z',white,4.5) +
  aP('M4 12L13 -28Q14 -31 10 -29L-9 -1L-7 12Z',steelBlue,4.5) +
  C(-9,14,8,color,5) + C(9,14,8,color,5) + C(-9,14,3.4,K,0) + C(9,14,3.4,K,0) + C(0,-1,3.7,yellow,3.5));
const envelope = (x,y,angle) => tilt(x,y,angle,
  shaded(aR(-19,-13,38,27,4),white,9) + aP('M-18 -11L0 3L18 -11',ice,4) + seam('M-16 11L-8 4M16 11L8 4'));

const intercom = aP('M66 64V19Q66 13 72 13H94V24H77V64Z',tan,5) + shaded(aR(68,22,26,46,5),steelBlue,86,'M74 30V36') +
  box(75,31,12,12,2,navy,3.5) + seam('M76 48H86') + C(81,58,3.5,lime,3.5);
const keys = tilt(66,72,-16,
  aP('M-8 1Q-2 -3 5 1V10L10 12V16H5V21H1V25H-5V12Q-11 9 -8 1Z',yellow,4.5) +
  aP('M6 1Q10 -3 15 -1L19 9L24 11L22 16L25 20L21 25L16 23L9 12Z',ice,4.5) +
  C(4,-4,8,'none',4.5) + aH('M-2 9V15'));
const tailorTape = tube('M24 60Q15 68 18 91M49 60Q57 67 51 91',yellow,9) +
  seam('M15 75L20 76M15 84L20 84M51 76L56 77M49 84L54 85');
const thread = tube('M83 45Q79 58 69 52Q61 47 66 38Q71 32 75 39',pink,3.5,4) +
  aP('M79 60L88 42Q92 37 95 41Q96 44 92 48Z',white,3.5);
const barberPole = shaded(aR(73,13,19,75,7),white,86) +
  aP('M74 32L91 23V35L74 44Z M74 59L91 50V62L74 71Z',red,4) +
  aP('M74 45L91 36V48L74 57Z M74 72L91 63V75L74 84Z',cyan,4) +
  box(69,10,27,11,5,steelBlue) + box(69,81,27,11,5,steelBlue);
const comb = tilt(30,85,-13,aP('M-21 -8H21V7H15V0H9V7H3V0H-3V7H-9V0H-15V7H-21Z',teal,4.5));
const bakerCap = shaded('M15 35L13 24Q9 16 17 13Q20 5 32 9Q40 3 48 10Q61 8 62 19L56 35Z',white,47,'M20 18Q25 14 32 15') +
  aP('M15 28Q36 23 58 28L56 35Q36 31 15 35Z',ice,4);
const peel = tilt(72,65,25,
  aP('M-5 11H5V33Q5 38 0 38Q-5 38 -5 33Z',brown,5) +
  shaded('M-19 -16Q-19 -23 -12 -24H12Q19 -23 19 -16V10Q18 18 9 19H-9Q-18 18 -19 10Z',tan,11) +
  shaded('M-16 -4Q-19 -18 -7 -20Q2 -24 9 -19Q20 -16 19 -6Q22 3 13 8Q3 14 -7 10Q-18 8 -16 -4Z',tan,9,'M-10 -10Q-8 -15 -2 -16') +
  mark('M-8 -4Q-1 -11 8 -10M-1 4Q4 0 11 0',brown,3.5));
const stethoscope = tube('M20 61L16 71Q14 85 24 85Q33 85 35 73L37 64M24 85Q27 96 40 92Q47 90 47 83',blue,5.5) +
  C(47,82,8,cyan,4.5) + C(47,82,3.8,white,0);
const doctorClipboard = tilt(77,68,10,
  shaded(aR(-17,-23,34,47,5),brown,10)+box(-12,-17,24,34,3,white,4)+
  box(-8,-27,16,8,2,steelBlue,4)+
  aP('M0 7C-17 -4 -5 -12 0 -6C5 -12 17 -4 0 7Z',red,3.5)+mark('M-6 12H5',steelBlue,3.5));
const visor = 'M8 43C8 13 20 6 39 6C60 6 72 18 72 43V56Q72 69 59 73H20Q8 68 8 56Z';
const helmetGlass = 'M15 39Q16 21 38 20Q64 20 65 39V50Q63 62 53 64H28Q15 61 15 50Z';
const fireHat = shaded('M10 32Q12 17 23 14L27 7H44L49 14Q58 16 61 32L67 36Q70 42 63 43Q37 37 8 43Q0 42 4 36Z',red,48,'M16 29Q18 22 24 20') +
  aP('M29 17H44V27L36.5 32L29 27Z',yellow,4);
const waterJet = aP('M76 63Q75 49 79 37Q82 26 90 24Q89 32 87 37Q93 30 99 32Q98 41 91 45Q98 43 98 49Q89 52 85 66Z',cyan,4.5) +
  aH('M82 51Q83 45 86 41')+aDr(94,18,.54,cyan,3.5);
const nozzle = skin => tube('M39 91Q54 99 65 85L76 72',red,9) +
  tilt(75,71,28, box(-7,-9,14,22,3,steelBlue,5) + box(-10,-15,20,10,3,yellow,5)) + handAt(65,82,skin);
const postBag = tube('M53 60L18 88',tan,9) +
  shaded(aR(11,76,31,21,5),brown,32) + aP('M11 78H42L39 87H14Z',tan,4) + box(23,83,9,7,2,yellow,3.5);
const tap = tube('M66 71H81Q90 71 90 78V82',steelBlue,11) +
  box(67,63,11,12,2,steelBlue,4) + box(62,58,21,7,2,red,4) +
  box(83,79,13,8,2,steelBlue,4) + aDr(90,92,.67,cyan);
const pipeWrench = tilt(67,63,27,
  shaded('M-6 -27H11V-17H4V-10H13V0H4L5 29Q5 35 0 35Q-5 35 -5 30L-7 0H-12V-15H-6Z',red,5) +
  aP('M-6 -27H11V-17H4V-10H-6Z',steelBlue,4) + seam('M-11 -5H6') + aH('M-1 9V22'));
const taxiCab = shaded('M5 84L12 64Q14 58 22 57H76Q84 58 87 65L96 83V91Q96 96 90 96H10Q5 96 5 91Z',white,84) +
  aP('M18 65H80L86 80H13Z',ice,4.5);
const checkers = [13,29,45,61,77].map(x => fill('M'+x+' 82h8v6h8v6h-8v-6h-8Z',K)).join('');
const toque = shaded('M14 34L13 26Q3 25 6 15Q8 8 18 8Q22 1 32 5Q39 1 46 6Q57 3 61 13Q68 17 64 24Q61 28 57 28V34Z',white,49,'M12 16Q13 12 20 12') +
  aP('M14 27H57V35H14Z',ice,4) + seam('M26 18L28 25M45 17L44 25');
const pan = tilt(67,78,-18,
  tube('M11 -1H28',brown,9) + shaded('M-25 -4H19Q19 15 -3 15Q-23 15 -25 -4Z',navy,8) +
  aP('M-25 -4Q-3 -12 19 -4Q-3 5 -25 -4Z',steelBlue,4.5) +
  aP('M-18 -8Q-15 -15 -9 -11Q-5 -17 2 -11Q10 -11 11 -4Q2 0 -13 -2Z',white,3.5) + C(-4,-7,4,yellow,3.5));
const mic = tilt(76,54,23,
  shaded(aR(-6,-2,12,37,5),navy,2) + shaded(aR(-11,-24,22,29,9),steelBlue,3,'M-5 -16V-12') +
  seam('M-9 -6H9') + box(-7,4,14,8,2,red,4));
const notes = (x,y) => move(x,y,
  aP('M0 -7Q-9 -13 -20 -11V10Q-9 8 0 13Q9 8 20 10V-11Q9 -13 0 -7Z',white,5) +
  seam('M0 -7V11') + mark('M-14 -3l7 2M-14 3l7 2M7 -1l7 -2M7 5l7 -2',navy,3.5));

add(
  ['60d49a83-1aa1-495f-b071-179f617ff307','بواب',`${intercom + bust({skin:tones.golden,shirt:teal,hair:sidePart,moustache:true,look:2,
    outfit:aP('M17 64L26 62L31 94H12V80Z M52 63L46 62L41 94H61V80Z',brown,4) + seam('M36 69V84'),front:keys+handAt(59,68,tones.golden)})}`],
  ['e73d5d9b-1f87-4bb5-ae88-40a8fe07495f','ترزي',`${bust({skin:tones.brown,shirt:purple,hair:cropped,glasses:yellow,face:'smirk',
    outfit:collar(ice)+tailorTape,front:thread+scissors(75,76,25,pink)+handAt(55,82,tones.brown)})}`],
  ['5c7719f6-2af6-4be4-863f-b82454d0c7f9','حلاق',`${barberPole+bust({skin:tones.tan,shirt:red,hair:sidePart,moustache:true,
    outfit:coat(white),front:comb+scissors(64,76,24,yellow)})}`],
  ['5bc8b28d-9ab6-4426-83b5-aa89e13ba419','خباز',`${bust({skin:tones.light,shirt:orange,hat:bakerCap,face:'grin',
    outfit:aP('M19 66H25V75H46V66H52L55 94H16Z',white,4),front:peel+handAt(60,80,tones.light)})}`],
  ['5a3be935-6e19-4411-b52d-59886326c645','دكتور',`${bust({skin:tones.deep,shirt:white,hair:sidePart,face:'smile',look:-1,
    outfit:tie(navy)+coat(ice),front:stethoscope+doctorClipboard+handAt(62,80,tones.deep)})}`],
  ['3e3fd064-52ed-4bcd-bd38-5d73ab023855','رائد فضاء',`${
    C(79,28,12,purple,5)+tilt(79,29,-25,tube('M-15 0Q-20 7 0 7Q20 7 15 0',yellow,4.5,5))+
    bust({skin:tones.light,shirt:white,face:'o',
      behind:box(4,36,15,20,4,steelBlue)+box(64,36,15,20,4,steelBlue),
      outfit:box(20,74,39,17,4,navy,4)+box(25,79,14,7,2,cyan,3.5)+C(50,83,3.8,orange,3.5),
      hat:shaded(visor,white,58)+shaded(helmetGlass,cyan,53)+
        shaded('M19 44Q19 29 38 29Q61 29 61 45Q61 61 40 62Q19 61 19 44Z',tones.light,49,'',ST(3.5))+
        aH('M21 34Q25 27 34 26')+eye(30,44,7.3,1.5,0)+eye(49,44,7.3,1.5,0)+seam('M34 54Q39 60 44 54')+aH('M54 29L58 33')})
    }`],
  ['c44d00d5-dc0e-4d4b-ad85-141b2a68c3eb','رجل إطفاء',`${move(-2,0,waterJet)+bust({skin:tones.brown,shirt:navy,hat:fireHat,face:'flat',
    outfit:aP('M7 79H64L66 89H6Z',yellow,4)+aP('M29 65H43V76H29Z',red,4),front:nozzle(tones.brown)})}`],
  ['e853bb7f-d747-442e-a270-30568ead7684','ساعي بريد',`${bust({skin:tones.golden,shirt:blue,hat:cap(blue,navy),face:'grin',
    outfit:collar(ice)+postBag,front:envelope(73,72,-14)+handAt(55,80,tones.golden)})}`],
  ['c4232b8a-3d16-4e42-8ff7-6ded10c44c95','سباك',`${bust({skin:tones.deep,shirt:teal,hat:cap(orange),face:'smirk',brow:'M20 34L29 33',
    outfit:aP('M17 66H24V77H48V65H56V94H17Z',navy,4)+box(26,81,18,8,3,cyan,3.5),
    front:tap+pipeWrench+handAt(60,79,tones.deep)})}`],
  ['73a5a3b2-6d7c-47ee-b2d7-4ffa611a302a','سواق تاكسي',`${
    aP('M7 61L18 23Q19 18 25 18H77Q83 18 84 24L94 61Z',white)+
    aP('M16 57L26 27H76L85 57Z',ice,4.5)+
    bust({x:15,y:0,skin:tones.tan,shirt:teal,hair:cropped,moustache:true,outfit:collar(white)})+
    taxiCab+C(51,65,12,'none',5)+seam('M40 65H62M51 65V75')+C(41,62,4.5,tones.tan,3.5)+C(61,62,4.5,tones.tan,3.5)+checkers+box(39,5,31,14,4,yellow)+aH('M46 11H55')+box(15,68,16,9,3,yellow,3.5)+box(72,68,16,9,3,yellow,3.5)}`],
  ['e5c5ee0f-c2a6-4c51-a1da-41019f5e7f36','شيف',`${bust({skin:tones.golden,shirt:white,hat:toque,moustache:true,face:'smirk',
    outfit:aP('M24 62Q35 68 47 62L47 70L40 75L45 86L33 83L35 74L24 70Z',red,4)+C(21,82,2.7,navy,0),
    front:pan+handAt(88,70,tones.golden)})}`],
  ['b6f8a604-04f1-482f-8b3c-34de3b125773','صحفي',`${bust({skin:tones.brown,shirt:purple,hair:cropped,face:'o',brow:'M43 33L50 35',look:2,
    outfit:tie(yellow)+collar(white),front:notes(38,85)+handAt(18,89,tones.brown)+mic+handAt(68,72,tones.brown)})}`],
);

const bucketHat = shaded('M12 29L17 11Q34 4 53 10L59 29L69 38Q58 45 36 38Q19 41 6 37Z','#63a650',46,'M22 17Q29 13 36 13') +
  aP('M12 28Q36 21 59 28L63 34Q36 29 9 35Z',yellow,4);
const rod = tube('M22 89Q45 29 67 12Q84 -1 93 15',brown,5,5) +
  mark('M93 15V54',K,3.5) + box(18,74,10,20,4,orange,4.5) + C(29,77,7,steelBlue,4.5);
const fish = shaded('M65 68Q68 55 82 55Q90 55 95 64L98 59V77L95 73Q87 85 75 81Q67 77 65 68Z',orange,91,'M70 64Q73 61 76 61') +
  seam('M80 60Q85 68 80 77') + C(73,68,2.7,K,0) + aP('M80 66L89 68L82 74Z',yellow,3.5);
const pillJar = shaded(aR(57,53,32,41,8),orange,79,'M63 59V65') +
  box(54,43,38,14,4,white)+seam('M64 46V53M74 46V53M84 46V53') + box(57,68,32,16,1,white,4);
const capsule = tilt(82,88,-32,shaded(aR(-17,-7,34,14,7),red,7)+
  aP('M0 -7H10Q17 -7 17 0Q17 7 10 7H0Z',yellow,4)+aH('M-11 -1H-6'));
const crossBadge = aP('M20 74H26V80H32V86H26V92H20V86H14V80H20Z',green,3.5);
const dentalMask = aP('M19 57L28 63H47L54 57L49 73Q36 80 22 73Z',ice,4.5)+mark('M26 69Q36 72 46 69',blue,3.5);
const tooth = shaded('M60 64Q56 53 62 48Q68 42 77 48Q88 41 95 48Q101 55 95 65Q91 72 90 86Q88 95 84 93Q81 92 79 80Q77 70 74 80Q70 97 66 92Q62 88 63 78Q63 70 60 64Z',white,84,'M64 55Q66 50 71 51')+
  mark('M73 51Q78 55 85 51',steelBlue,4)+aStar(92,40,.52,yellow);
const dentalMirror = tilt(21,74,-23,tube('M0 1V22',steelBlue,6,5)+
  C(0,-6,9,navy,5)+C(0,-6,5,ice,0)+aH('M-3 -7L0 -10'));
const peaked = (top,band,badge) =>
  shaded('M10 30L7 20Q8 13 20 11L36 6L54 11Q66 14 66 20L63 30L55 37H18Z',top,50,'M15 19L25 16')+
  aP('M11 28H62L59 36H13Z',band,4)+
  aP('M17 36H57Q53 45 37 43Q23 44 17 36Z',navy,4.5)+badge;
const wings = aP('M22 20H50L43 26H40L36 30L32 26H29Z',yellow,3.5);
const plane = tilt(74,72,-17,
  shaded('M-21 0L-23 -15H-16L-8 -4H12Q21 -4 23 3Q25 10 16 10H-17Q-23 10 -23 5Z',white,16)+
  aP('M3 8H13L2 20H-10Z',ice,4.5)+mark('M-19 -10L-15 -4',blue,3.5)+
  mark('M14 0L18 2',navy,3.5)+mark('M-9 3h0M-2 3h0M5 3h0',blue,4));
const epaulettes = aP('M8 73L23 65L28 72L13 81Z M46 72L51 65L65 72L60 81Z',navy,4)+
  mark('M15 74L21 71M53 72L59 75',yellow,3.5);
const stopGlove = aP('M56 88L50 77L64 67L71 62L85 67Q81 86 66 91Z',white)+
  shaded('M69 69Q64 67 61 60L56 51Q54 46 58 44Q62 43 68 51V35Q68 30 72 30Q76 30 76 35V43V29Q76 24 80 24Q84 24 84 29V43V32Q84 27 88 27Q92 27 92 32V46V38Q92 34 96 34Q100 34 100 39V54Q100 66 87 72Z',white,91)+
  aP('M68 66L88 70L86 78L65 74Z',ice,4.5)+mark('M69 53Q77 53 79 61',steelBlue,3.5);
const policeStar = aP('M28 72L30.5 77L36 78L32 82L33 88L28 85L23 88L24 82L20 78L25.5 77Z',yellow,3.5);
const gavel = tilt(73,65,-35,
  shaded(aR(-5,-5,10,43,4),tan,1)+shaded(aR(-22,-17,44,23,7),brown,12,'M-12 -11H5')+
  box(-24,-19,10,27,3,tan,4.5)+box(14,-19,10,27,3,tan,4.5));
const electrical = tube('M47 94Q64 89 71 66L78 46',purple,10,5) +
  tube('M73 57Q80 44 77 33',red,4,4) + tube('M78 57Q90 48 93 40',blue,4,4) +
  mark('M77 36L77 28M91 42L97 35',tan,4) + aStar(90,23,.7,yellow);
const pliers = tilt(63,69,36,
  aP('M-8 7L-12 -5L-9 -19L-2 -24V-13L-5 -7L1 0L2 10Z',steelBlue,4.5)+
  aP('M8 7L12 -5L9 -19L2 -24V-13L5 -7L-1 0L-2 10Z',white,4.5)+
  tube('M-4 7L-10 26',orange,8,5)+tube('M4 7L12 26',red,8,5)+C(0,4,4,yellow,3.5));
const headset = tube('M13 39V30Q13 9 36 9Q60 9 60 31V42',purple,8,5) +
  box(5,33,13,24,5,navy,4.5)+box(53,33,14,24,5,navy,4.5)+
  box(6,39,7,12,3,pink,3.5)+box(59,39,7,12,3,pink,3.5)+
  tube('M60 53Q57 62 46 62',navy,4,4);
const laptop = shaded('M37 62H92Q96 62 95 67L90 91H30L33 66Q34 62 37 62Z',navy,81)+
  aP('M26 89H94L99 94Q99 98 94 98H29Q25 98 24 94Z',steelBlue,4.5)+
  mark('M55 70L47 77L54 83M73 70L80 77L72 83M67 69L61 84',cyan,4.5);
const calculator = tilt(73,68,12,
  shaded(aR(-19,-29,38,56,6),purple,11)+box(-13,-23,26,14,3,lime,4)+
  [-10,0,10].map(x=>[0,10,20].map(y=>box(x-3,y-3,6,6,1,x===10?yellow:white,2.8)).join('')).join('')+
  aH('M-9 -18H1'));
const receipt = tilt(26,79,-17,
  aP('M-12 -13H13V18L7 15L1 19L-5 15L-12 18Z',white,4.5)+
  aP('M-12 -13Q-13 -20 -7 -20H12Q17 -20 17 -14Q17 -10 12 -10H-12Z',ice,4)+
  mark('M-6 -3H6M-6 4H6M-6 11H0',navy,3.5));
const file = tilt(39,81,-8,
  shaded('M-21 -15H-6L0 -10H19Q22 -10 22 -6V12Q22 17 17 17H-16Q-21 17 -21 12Z',tan,12)+
  aP('M-20 -4H22V12Q22 17 17 17H-16Q-20 17 -20 12Z',yellow,4)+box(-10,2,16,8,2,white,3.5));
const scales = tube('M77 49V90M61 57Q69 52 77 55Q85 52 93 57',yellow,5,5)+
  aP('M53 74L61 58L69 74 M85 74L93 58L101 74',tan,3.5)+
  aP('M51 73H71Q69 83 61 83Q53 83 51 73Z M83 73H103Q101 83 93 83Q85 83 83 73Z',yellow,4.5)+
  box(64,89,26,8,3,brown,5)+C(77,49,4,yellow,4);

add(
  ['70b3dec3-735b-4205-a128-d132f3cf4cc0','صياد سمك',`${rod+bust({skin:tones.deep,shirt:teal,hat:bucketHat,moustache:true,look:2,
    outfit:coat('#b16b38')+box(12,76,13,10,2,tan,4),front:box(16,76,10,20,4,orange,4.5)+C(29,78,7,steelBlue,4.5)+handAt(20,85,tones.deep)+fish})}`],
  ['da49ba07-bd25-4e14-b7c8-eef8add55ddd','صيدلي',`${bust({skin:tones.tan,shirt:white,hair:cropped,glasses:cyan,look:2,
    outfit:tie(teal)+coat(white)+crossBadge,front:move(5,1,pillJar)+capsule+handAt(58,77,tones.tan)})}`],
  ['2fc5b5fc-5ddc-49f9-8579-eb9fb3c5a5cd','طبيب أسنان',`${bust({skin:tones.brown,shirt:teal,face:'grin',
    hat:shaded('M11 33Q10 15 24 11Q39 4 54 14Q61 20 60 34Z',cyan,47,'M19 23Q23 17 29 16'),
    outfit:collar(ice),faceExtra:dentalMask,front:dentalMirror+handAt(26,83,tones.brown)+tooth})}`],
  ['6bfef703-aa65-4eb6-a6d3-c798a019cbc9','طيار',`${bust({skin:tones.golden,shirt:navy,
    hat:peaked(navy,white,wings)+aP('M19 32H35V38Q30 42 23 39Z M37 32H53L50 39Q44 42 37 38Z','#172938',3.5)+mark('M23 34L28 35M41 34L46 35',ice,3.5),
    outfit:tie(yellow)+coat(white)+epaulettes,front:plane+handAt(61,84,tones.golden)})}`],
  ['182cf718-2362-45d9-8f4b-50c2556f95a4','ظابط شرطة',`${bust({skin:tones.light,shirt:white,face:'smirk',moustache:true,
    hat:peaked('#1e293b',navy,C(36,21,6,steelBlue,3.5)),outfit:collar(white)+epaulettes+seam('M36 73V94')+
      move(1,3,policeStar),front:move(-2,0,stopGlove)})}`],
  ['cca3015a-1b58-427f-8dba-bebf3d9e1e2f','قاضي',`${bust({skin:tones.deep,shirt:'#283445',face:'flat',hair:sidePart,hairColor:'#64748b',
    brow:'M20 34L29 36M42 36L50 34',outfit:collar(white)+aP('M12 71L23 62L54 96H36Z',green,4),
    front:box(58,88,35,9,4,brown,5)+gavel+handAt(82,85,tones.deep)})}`],
  ['0f4240a9-3f26-4938-8ddb-e4056f08af11','كهربائي',`${bust({skin:tones.tan,shirt:blue,hat:cap(teal,navy),face:'smirk',
    outfit:collar(ice)+box(14,78,16,10,2,navy,4),front:electrical+pliers+handAt(52,86,tones.tan)})}`],
  ['05af7656-bcb4-4028-bba2-2d3c3b2aa9c0','مبرمج',`${bust({skin:tones.light,shirt:purple,hair:cropped,hat:headset,face:'grin',
    outfit:aP('M18 64Q36 70 54 64L49 77L36 80L24 77Z',pink,4)+seam('M28 75V85M44 75V85'),
    front:laptop+handAt(28,89,tones.light)})}`],
  ['7a897557-20c6-4cd8-8591-9f47f69fb68e','محاسب',`${bust({skin:tones.brown,shirt:teal,hair:sidePart,glasses:yellow,face:'flat',look:2,
    outfit:collar(white)+seam('M36 73V91'),front:receipt+calculator+handAt(51,80,tones.brown)})}`],
  ['90af9922-bd87-49d2-a7ec-516831fcdf98','محامي',`${bust({skin:tones.deep,shirt:'#2d3546',hair:sidePart,face:'smirk',
    outfit:aP('M20 64H52L46 87H26Z',white,4)+tie(navy)+collar(white),front:move(-4,0,scales)+file+handAt(20,83,tones.deep)})}`],
);

const board = shaded(aR(47,59,52,36,5),'#cb864c',90,'M53 63H62')+
  box(52,65,42,23,2,'#246453',3.5)+
  mark('M55 74L58 72V81M62 76H68M65 73V79M71 74L74 72V81M78 74H83M78 79H83M86 73Q92 70 92 74L87 81H92',white,2.8);
const chalk = tube('M43 73L49 59',white,4.5,4.5);
const headcloth = shaded('M9 33Q8 20 15 16Q19 8 36 8Q56 7 61 18Q68 26 60 35L64 48L56 57L53 32Q34 27 17 36L15 49L7 43Z',white,47,'M19 20Q27 14 38 14')+
  aP('M9 32Q34 19 61 25L61 32Q41 27 10 39Z',ice,4);
const grain = 'M0 0Q-12 -4 -6 -15Q0 -14 0 -9Q0 -14 6 -15Q12 -4 0 0Z';
const wheatEar = (x,y,r) => tilt(x,y,r,tube('M0 -30V22','#cd8c2e',4,4)+
  [0,-10,-20].map(d=>move(0,d,aP(grain,yellow,3.5))).join(''));
const wheat = wheatEar(80,61,4)+wheatEar(71,69,-9)+wheatEar(84,70,13)+
  tube('M68 85L87 82',red,4,4);
const hoe = tilt(20,87,27,tube('M-4 14L3 -22',brown,7,6)+
  aP('M-16 -24Q2 -30 18 -23L16 -10Q0 -15 -14 -10Z',steelBlue,5)+aH('M-8 -22L3 -24'));
const beret = shaded('M10 32Q4 19 17 13Q25 8 40 10Q57 10 65 20Q69 25 60 31L54 35H13Z',red,49,'M16 21Q21 17 29 17')+
  seam('M36 10L39 6M15 31Q34 25 58 29');
const camera = shaded('M39 64H47L52 55H71L76 62H92Q97 62 97 68V91Q97 97 92 97H40Q34 97 34 91V69Q34 64 39 64Z',navy,83)+
  box(77,50,15,12,3,steelBlue,4)+box(79,51,11,6,2,white,3.5)+box(40,71,10,17,3,purple,4)+
  C(68,79,15,steelBlue,5)+C(68,79,9,cyan,4)+aH('M65 76L68 74');
const flash = aStar(88,38,.92,yellow)+mark('M74 26L70 22M96 28L99 24',white,3.5);
const heart = aP('M22 91C4 78 17 72 22 78C27 72 40 78 22 91Z',red,4);
const syringe = tilt(75,72,35,
  tube('M0 -16V-34',steelBlue,3.5,4)+box(-4,-20,8,9,2,steelBlue,4)+
  shaded(aR(-10,-13,20,28,4),ice,3)+aP('M-8 0H8V13H-8Z',cyan,3.5)+
  seam('M-7 -6H-2M-7 4H-2')+box(-4,13,8,11,2,white,4)+box(-11,22,22,6,2,purple,4));
const hardHat = shaded('M10 33Q11 18 22 14L26 9Q34 5 44 8L49 13Q59 17 61 33Z',yellow,48,'M18 28Q19 22 23 20')+
  seam('M28 11L25 28M43 10L47 28')+box(4,31,63,10,5,yellow,5);
const plan = shaded('M48 61L79 55L94 60V86Q93 94 85 94L46 98Q39 99 38 92V68Q39 62 48 61Z',blue,81)+
  aP('M39 69Q40 61 48 62Q56 63 56 69V90Q48 83 39 91Z',ice,4.5)+
  mark('M61 72L78 69V83L61 86V79L69 78V71',white,3.5);
const ruler = tilt(84,69,21,shaded(aR(-6,-23,12,46,2),yellow,2)+
  seam('M-5 -15H1M-5 -6H-1M-5 3H1M-5 12H-1'));
const sofa = shaded('M58 72V66Q58 58 66 58H87Q95 58 95 66V75L97 84H56Z',orange,84)+
  aP('M56 87H64V94H56Z M88 87H96V94H88Z',brown,4)+
  aP('M52 74Q52 69 57 69Q62 69 62 74V78H90V74Q90 69 95 69Q100 69 100 74V88H52Z',orange,5)+
  aP('M62 78H90V84H62Z',yellow,4)+seam('M76 60V75')+aH('M63 65H70');
const swatchFan = move(35,91,
  [-43,-12,20,48].map((angle,i)=>tilt(0,0,angle,
    box(-6,-20,12,24,3,[blue,green,yellow,pink][i],4)+aP('M-5 -10H5V-4H-5Z',white,3.5))).join('')+
  C(0,0,3.5,steelBlue,3.5));
const reverseCap = shaded('M13 34Q7 32 3 36Q-2 39 3 43L23 40L57 36Q59 25 52 17Q44 8 30 10Q14 12 13 34Z',red,44,'M24 21Q29 17 36 17')+
  aP('M46 29Q52 28 57 31V37H45Z',orange,3.5)+seam('M15 34L30 34');
const gear = (x,y) => move(x,y,
  shaded('M-5 -23H5L7 -16L12 -14L19 -17L24 -8L18 -3V3L24 8L19 17L12 14L7 16L5 23H-5L-7 16L-12 14L-19 17L-24 8L-18 3V-3L-24 -8L-19 -17L-12 -14L-7 -16Z',steelBlue,10)+
  C(0,0,9,navy,4.5)+aH('M-13 -9L-10 -12'));
const spanner = tilt(38,81,65,
  shaded('M-7 -9Q-18 -17 -10 -29L-4 -32L-4 -21L4 -21V-32Q16 -29 16 -18Q16 -11 7 -7L6 23Q5 29 0 29Q-6 29 -6 23Z',white,5,'M-1 1V15')+
  C(0,22,2.8,navy,0));
const pencil = tilt(10,28,-12,
  aP('M-4 -16H4V13L0 19L-4 13Z',yellow,4)+box(-4,-19,8,8,2,pink,3.5)+fill('M-4 12H4L0 19Z',tan));
const plank = tilt(39,84,-14,shaded(aR(-31,-8,62,17,3),tan,24,'M-26 -2H-17')+
  mark('M-21 4Q-10 -2 0 4Q10 8 19 1',brown,3.5));
const saw = tilt(62,67,-20,
  aP('M-26 -9H18V9L12 14L8 9L3 14L-1 9L-6 14L-10 9L-15 14L-19 9L-23 13Z',steelBlue,5)+
  aP('M12 -13Q12 -18 19 -18H28Q36 -18 36 -11V4Q36 10 28 11H19Q12 11 12 4Z',orange,5)+
  box(22,-10,7,13,2,navy,3.5)+aH('M-19 -3H5'));

add(
  ['64c08110-cead-4f8a-84ec-55dd8f9b2ea6','مدرس',`${bust({skin:tones.light,shirt:purple,hair:cropped,glasses:yellow,face:'grin',look:2,
    outfit:aP('M11 70L22 63L36 79L50 63L62 70V94H11Z',teal,4)+collar(white),
    front:board+chalk+handAt(42,75,tones.light)})}`],
  ['b4c5d9f1-b23c-4412-a92b-0d3a7c55dc2b','مزارع',`${bust({skin:tones.brown,shirt:teal,hat:headcloth,moustache:true,face:'smirk',
    outfit:seam('M36 70V89')+box(45,71,14,13,2,'#1b9b91',4),front:hoe+wheat+handAt(24,88,tones.brown)})}`],
  ['65eb7441-cdf7-4aee-b4c1-c9a3c77ae723','مصور',`${flash+bust({skin:tones.golden,shirt:yellow,hat:beret,face:'grin',clearFace:true,
    outfit:tube('M16 64L39 87M51 64L58 71',red,6,5),front:camera+handAt(36,83,tones.golden)})}`],
  ['da18e24b-d3ed-4825-a5da-80be62455887','ممرضة',`${bust({skin:tones.tan,shirt:cyan,hijab:white,bloom:pink,look:2,
    outfit:aP('M9 78H63L66 91H6Z',ice,4),front:heart+syringe+handAt(61,88,tones.tan)})}`],
  ['cbee9ee9-9ecd-4ebf-817e-6eabe1ab2a45','مهندس',`${bust({skin:tones.deep,shirt:blue,hat:hardHat,face:'smirk',
    outfit:aP('M11 74L21 63L29 66L23 96H11Z M51 63L62 70L64 96H50L45 66Z',orange,4),
    front:plan+ruler+handAt(39,83,tones.deep)})}`],
  ['ebc67105-4df7-4177-93e3-642f92444628','مهندس ديكور',`${bust({skin:tones.light,shirt:navy,hijab:'#d19bfa',bloom:pink,faceRim:ST(3.5),face:'smirk',look:2,
    front:move(-1,0,sofa)+swatchFan+handAt(35,94,tones.light)})}`],
  ['72a62283-1181-4129-a047-03a2bccf6329','ميكانيكي',`${bust({skin:tones.tan,shirt:navy,hat:move(3,0,reverseCap),face:'smirk',
    outfit:aP('M14 71L20 65H53L62 73V91H14Z',blue,4)+box(22,76,15,8,2,ice,3.5),
    faceExtra:mark('M47 55L51 53M19 53L22 56','#506035',4),front:gear(73,73)+spanner+handAt(27,87,tones.tan)})}`],
  ['f4fe0979-8d14-4d44-81f5-b2b969facd54','نجار',`${bust({x:2,skin:tones.golden,shirt:orange,hair:sidePart,face:'grin',
    outfit:aP('M18 65H24V74H49V65H55L57 95H16Z',teal,4),faceExtra:C(14,42,5,tones.golden,4),behind:pencil,
    front:plank+saw+handAt(84,62,tones.golden)})}`],
);
}
