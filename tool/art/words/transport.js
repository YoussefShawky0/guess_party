/* transport. */
{
const C=(x,y,r,f,w=5)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${f}" ${ST(w)}/>`;
let aN=0;
const aR=(x,y,w,h,r)=>`M${x+r} ${y}H${x+w-r}Q${x+w} ${y} ${x+w} ${y+r}V${y+h-r}Q${x+w} ${y+h} ${x+w-r} ${y+h}H${x+r}Q${x} ${y+h} ${x} ${y+h-r}V${y+r}Q${x} ${y} ${x+r} ${y}Z`;
const aP=(d,f,w)=>`<path d="${d}" fill="${f}" ${w?ST(w):O}/>`;
const aU=(ds,f)=>ds.map(d=>`<path d="${d}" fill="${K}" stroke="${K}" stroke-width="11" stroke-linejoin="round"/>`).join('')+ds.map(d=>`<path d="${d}" fill="${f}"/>`).join('');
const aS=(d,x0)=>{const id='qtr'+aN++;return `<clipPath id="${id}"><path d="${d}"/></clipPath><path d="M${x0} -10Q${x0+5} 50 ${x0} 110H120V-10Z" fill="${SH}" clip-path="url(#${id})"/>`};
const aH=d=>`<path d="${d}" fill="none" stroke="${HI}" stroke-width="4" stroke-linecap="round"/>`;
const aDr=(x,y,s,c,w=4)=>`<path transform="translate(${x} ${y}) scale(${s})" d="M0 -10Q8 2 8 6A8 8 0 0 1 -8 6Q-8 2 0 -10Z" fill="${c}" ${ST(w/s)}/>`;
const aStar=(x,y,s,c)=>`<path transform="translate(${x} ${y}) scale(${s})" d="M0 -12Q2 -2 12 0Q2 2 0 12Q-2 2 -12 0Q-2 -2 0 -12Z" fill="${c}" ${ST(3.5/s)}/>`;
const aFlame=(x,y,s)=>`<g transform="translate(${x} ${y}) scale(${s})"><path d="M0 -16Q15 2 0 16Q-15 2 0 -16Z" fill="#fb923c" ${ST(4.5/s)}/><path d="M0 -2Q7 6 0 13Q-7 6 0 -2Z" fill="#fde047"/></g>`;
const aBub=(x,y,r)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="#e0f7ff" ${ST(4)}/>`;
const aCloud=cs=>cs.map(([x,y,r])=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${K}" stroke="${K}" stroke-width="11"/>`).join('')+cs.map(([x,y,r])=>`<circle cx="${x}" cy="${y}" r="${r}" fill="#fff"/>`).join('');
const red='#ef4444', yellow='#fbbf24', orange='#fb923c', green='#22c55e';
const blue='#3b82f6', glass='#93ddfa', ice='#dff6ff', white='#fff';
const steel='#b5c5d5', tire='#354458', teal='#14b8a6', wood='#d89b56';
const box=(x,y,w,h,r,f,s)=>aP(aR(x,y,w,h,r),f,s);
const line=(d,w=4)=>`<path d="${d}" fill="none" ${ST(w)}/>`;
const strut=(d,f,w)=>ln(d,f,w,6);
const fill=(d,f)=>`<path d="${d}" fill="${f}"/>`;
const panel=(d,f,x)=>aP(d,f)+aS(d,x);
const wheel=(x,y,r,hub=steel)=>C(x,y,r,tire,6)+C(x,y,r*.42,hub,3.5);
const pane=(d,glare)=>aP(d,glass,4)+(glare?aH(glare):'');
const glassRow=(xs,y,w,h)=>xs.map(x=>box(x,y,w,h,2,glass,4)).join('');

const busBody='M13 23H86Q95 23 95 33V69Q95 76 88 76H12Q5 76 5 69V37Q5 25 13 23Z';
const cityBus=panel(busBody,red,80)+box(12,33,15,34,2,'#bc2c3e',4)+
  pane('M13 34H26V54H13Z','M17 39V45')+line('M20 55V65',3.5)+
  glassRow([33,49,65,81],34,10,18)+aH('M36 39L39 43')+
  fill('M32 58H92V63H32Z','#ffd15c')+box(5,61,8,8,2,'#fff4ac',3.5)+
  wheel(25,76,10)+wheel(76,76,10);

const taxiBody='M5 59Q6 53 14 51L23 50L33 37Q37 32 45 32H64Q73 32 80 41L86 50Q95 52 95 60V67Q95 73 89 73H11Q5 73 5 67Z';
const taxi=box(43,23,21,10,3,yellow,4.5)+panel(taxiBody,white,79)+
  pane('M28 50L36 40Q38 38 43 38H52V50Z','M36 46L40 42')+
  pane('M59 38H65Q72 39 79 50H59Z')+line('M56 51V69',3.5)+
  box(5,58,9,8,2,'#fff2a6',3.5)+box(88,55,7,7,2,red,3.5)+
  Array.from({length:18},(_,i)=>fill(`M${15+4*i} ${55+4*(i%2)}h4v4h-4Z`,K)).join('')+
  wheel(24,73,10)+wheel(77,73,10);

const trailerBox=aR(43,24,52,40,3);
const lorry=box(9,64,43,9,3,tire,4)+box(51,60,40,13,3,tire,4)+
  panel('M5 70V51L15 36H28Q33 36 33 42V70Z',teal,27)+
  pane('M10 52L18 41H27V52Z','M17 48L21 44')+box(5,59,8,7,2,yellow,3.5)+
  panel(trailerBox,orange,82)+line('M48 56H91',3.5)+
  fill('M51 37H84V44H51Z','#ffca67')+aH('M50 31H68')+
  wheel(17,74,9)+wheel(38,74,8)+wheel(69,74,8)+wheel(87,74,8);

const mountain='M5 92L24 70Q27 66 31 70L45 83L68 68Q72 65 76 70L95 92Z';
const gondolaBody='M31 27H69Q76 27 78 35L81 49Q81 59 71 61H29Q19 59 19 49L22 35Q24 27 31 27Z';
const cableCar=panel(mountain,'#8274d6',76)+
  aP('M60 74L68 68Q72 65 76 70L83 78L76 76L71 80L67 75Z',white,3.5)+
  aP('M18 77L24 70Q27 66 31 70L38 77L31 76L27 80L23 76Z',white,3.5)+
  strut('M7 22L93 7',steel,4)+strut('M49 15L55 22L53 28',steel,5)+
  panel(gondolaBody,red,63)+pane('M28 35H72L75 48H25Z','M30 41H39')+
  line('M50 35V48')+aH('M29 54H43');

const tukBody='M6 69Q7 57 16 50L29 44L36 27H79Q91 27 94 40V66Q94 76 85 76H13Q6 76 6 69Z';
const tukOpening='M56 35V62H85V44Q84 35 78 35Z';
const tukTuk=`<path d="${tukBody+tukOpening}" fill="${tire}" fill-rule="evenodd" ${O}/>`+aS(tukBody,88)+
  aP('M33 30L39 23H80Q93 23 95 35H31Z',yellow,5)+
  pane('M34 36H49L44 55H25Z','M35 43L40 40')+
  aP('M69 48H80V62H61V56H69Z','#ca713b',3.5)+
  aP('M6 67Q9 57 19 57H37L44 64H93V75H6Z',yellow,4.5)+
  box(8,61,9,7,2,'#fff3a2',3.5)+
  wheel(23,76,10)+wheel(77,76,12);

const tractorBody='M7 59Q7 53 13 52L36 47H54L60 30H82L90 59L94 73H10Z';
const tractor=strut('M27 52V31H33',tire,6)+panel(tractorBody,green,79)+
  aP('M60 33H77L83 53H53Z',glass,4.5)+aH('M63 39H69')+
  box(55,24,32,8,3,yellow,4.5)+line('M16 59H37M16 66H31',3.5)+
  C(9,62,4,'#fff1a1',3.5)+
  aP('M45 63Q51 48 68 48Q85 48 93 61L88 67Q79 56 68 56Q56 56 51 68Z','#16864a',4)+
  wheel(22,75,12,yellow)+wheel(70,72,22,yellow)+
  line('M55 65L52 68M67 56V60M83 63L86 66M84 81L87 83M68 85V89M55 81L52 83',3.5)+
  aH('M15 56H24');

const freighterHull='M5 60H95L89 77Q86 85 77 85H28Q17 85 12 75Z';
const container=(x,y,w,f)=>box(x,y,w,13,2,f,3.5)+line(`M${x+7} ${y+4}v5M${x+w-7} ${y+4}v5`,3.5);
const freighter=box(81,16,9,18,2,red,4)+box(72,28,21,33,2,white,4.5)+
  pane(aR(71,33,23,10,2),'M76 38H82')+line('M85 34V42',3.5)+
  box(78,47,15,14,2,ice,4)+
  container(24,35,22,yellow)+container(46,35,21,orange)+
  container(12,48,24,teal)+container(36,48,25,red)+container(61,48,19,blue)+
  aP(freighterHull,'#254f8c')+
  aP('M10 73H91L89 77Q86 85 77 85H28Q17 85 12 75Z',red,4)+
  aS(freighterHull,77)+aH('M18 66H34');

const scooterDeck='M24 73H80Q91 73 92 81L89 85H27Z';
const kickScooter=strut('M19 20L28 68L19 83',red,8)+
  strut('M9 17H40',tire,8)+box(7,12,14,10,4,steel,4)+box(32,12,14,10,4,steel,4)+
  panel(scooterDeck,red,75)+fill('M34 74H73V79H34Z',tire)+
  box(22,59,12,11,3,yellow,4)+wheel(16,84,9)+wheel(85,84,9)+
  aH('M22 32L24 43');

const rocketShell='M40 66Q28 37 50 7Q72 37 60 66L57 73H43Z';
const rocket=aStar(18,26,.8,yellow)+aStar(83,48,.8,yellow)+
  aP('M44 72Q35 85 50 96Q65 85 56 72Z',orange)+
  fill('M50 78Q56 85 50 91Q44 85 50 78Z','#fff068')+
  aP('M40 48Q25 53 26 76L43 66H57L74 76Q75 53 60 48Z',red)+
  aP(rocketShell,white)+aP('M35 32Q40 18 50 7Q60 18 65 32Z',red,4)+
  aS(rocketShell,56)+C(50,44,9,glass,4.5)+aH('M46 43L49 40')+
  box(41,65,18,8,2,tire,4);

const planeBody='M5 48Q8 42 20 43L72 55L80 39L91 42L89 60L95 65Q98 69 94 73L86 75L28 64Q8 60 5 53Z';
const airplane=aP('M63 25Q67 19 75 22Q79 12 89 17Q94 19 93 25Q100 29 94 32H68Q63 32 63 25Z',white,5)+
  aP('M58 56L47 31Q46 27 50 27L59 29L77 60Z',blue,5)+
  aP(planeBody,white)+
  aP('M10 53Q17 56 29 58L94 70L90 74L81 74L28 64Q15 62 10 57Z',blue,3.5)+
  aP('M9 46Q14 43 22 44L26 51L11 50Z',glass,3.5)+
  line('M34 51h1M45 53h1M56 55h1M67 57h1',4.5)+
  aP('M48 60L25 77Q23 80 28 82L38 84Q42 85 46 82L72 65Z','#62bbff',5)+
  aS(planeBody,82)+aH('M42 76L53 68');

const bicycle=wheel(21,72,17,steel)+wheel(79,72,17,steel)+
  C(21,72,12,ice,3.5)+C(79,72,12,ice,3.5)+
  line('M21 60V84M9 72H33M79 60V84M67 72H91',3.5)+
  strut('M21 72L35 42L31 31M35 42L65 46L51 72H79L65 46M51 72L35 42',teal,4.5)+
  strut('M31 32L27 23H39M29 45H19',steel,4)+
  aP('M7 37H27L25 52H11Z',wood,4.5)+line('M16 40V48M22 40V48',3.5)+
  C(37,22,4,yellow,3.5)+box(56,35,18,6,3,tire,4.5)+
  C(51,72,5,yellow,3.5)+strut('M51 72L55 79H62',steel,3.5)+aH('M10 40H14');

const hatchBody='M5 62Q5 54 14 51L25 49L34 34Q39 27 51 27H67Q79 27 85 41L91 50Q95 53 95 62V70Q95 76 88 76H12Q5 76 5 70Z';
const hatchback=panel(hatchBody,red,78)+
  pane('M31 49L39 37Q42 33 51 33H55V49Z','M40 44L46 38')+
  pane('M62 33H67Q76 33 83 49H62Z')+
  line('M58 50V71M66 57H73',3.5)+
  box(5,57,12,9,3,'#fff1a3',3.5)+box(87,53,8,8,2,orange,3.5)+
  aH('M36 58H47')+wheel(24,76,11)+wheel(77,76,11);

add(
  ['96f72e16-54a1-4a5d-87a5-3428b41aba0f','أتوبيس',`${cityBus}`],
  ['b2ef6e08-a1c3-40f9-8585-dc17ed602729','تاكسي',`${taxi}`],
  ['e04dc6b2-5c5f-4365-a169-e0b42ebe37ff','تريلا',`${lorry}`],
  ['2bb5aaba-b8f9-477d-85d1-14f53fb79530','تلفريك',`${cableCar}`],
  ['904d85fd-66ba-4941-ad32-cffe00826308','توكتوك',`${tukTuk}`],
  ['636ca199-eb74-429c-b6c3-0703a694b50a','جرار زراعي',`${tractor}`],
  ['9fc50d0a-ab31-4e70-8edf-3a52f5d5d0e1','سفينة',`${freighter}`],
  ['5d1414b6-cbd7-4581-98bf-f334a482396c','سكوتر',`${kickScooter}`],
  ['07316af8-3d61-41b4-95e3-ea8317f3746d','صاروخ',`${rocket}`],
  ['7a28373f-371e-40aa-bffb-d5814d69f557','طيارة',`${airplane}`],
  ['6be61a8b-b145-4aa8-9e77-4eb68deae92b','عجلة',`${bicycle}`],
  ['a99d6ace-dfc9-4b4f-b417-b6e93cd39552','عربية',`${hatchback}`]
);

const ambulanceBody='M5 65V56Q5 51 13 49L23 46L32 35Q36 30 45 30H86Q95 30 95 39V70Q95 77 88 77H12Q5 77 5 65Z';
const lifeStar=(x,y)=>`<path d="M${x} ${y-9}v18m-8-14l16 10m0-10l-16 10" fill="none" stroke="#2563eb" stroke-width="4.5" stroke-linecap="square"/>`;
const ambulance=box(52,21,24,10,4,blue,4.5)+aH('M57 25H63')+
  panel(ambulanceBody,white,84)+
  pane('M28 47L36 37H49V49H26Z','M36 45L40 40')+
  line('M52 37V72M44 55H48',3.5)+lifeStar(71,46)+
  fill('M6 61H94V69H6Z','#f14b36')+
  box(5,55,10,8,2,'#ffe49a',3.5)+wheel(24,76,10)+wheel(78,76,10);

const donkeyCoat='M13 36L20 28Q26 26 30 34L34 45Q42 43 50 47Q56 50 56 57L53 70H28Q23 66 22 56L20 50L10 53Q4 52 4 46Q4 41 13 36Z';
const donkeyCart=
  aP('M16 34Q9 27 9 15Q17 14 21 30L23 33Z','#a8a5bd',4.5)+
  aP('M22 32Q19 20 24 11Q32 16 29 31Z','#a8a5bd',4.5)+
  aP('M32 62L38 63L39 74L37 84H32L33 74Z','#777c96',4)+
  aP('M27 61L35 65L31 73L32 88H25L24 73Z','#a2a4b9',4)+
  aP('M43 62L48 64L45 75L47 84H42L39 75Z','#777c96',4)+
  aP('M47 63L53 64L55 77L54 88H47L49 77Z','#a2a4b9',4)+
  strut('M51 51Q59 52 58 60L55 65',tire,3.5)+
  panel(donkeyCoat,'#b9b9cb',43)+
  aP('M4 46Q4 41 12 38L17 44L14 51L10 53Q4 52 4 46Z','#f3d8ac',3.5)+
  fill('M24 29Q28 29 30 34L35 46L31 47L26 38Z',tire)+C(19,39,1.5,K,3.5)+
  line('M25 85H31M48 85H54',4.5)+
  line('M26 69L25 75M44 50L42 67',4.5)+
  strut('M35 53L61 63',wood,4)+
  C(87,76,12,wood,5)+C(87,76,4,steel,3.5)+
  aP('M57 58L66 52H96L92 58Z','#f3c178',4)+
  box(57,58,39,10,2,wood,4.5)+aH('M65 62H85')+
  C(71,76,14,wood,6)+line('M71 64V88M59 76H83M63 68L79 84M79 68L63 84',3.5)+
  C(71,76,4.5,steel,3.5);

const fireBody='M5 58L15 39Q17 34 23 34H39L43 41H87Q95 41 95 49V73H5Z';
const fireEngine=box(26,25,12,9,3,blue,4.5)+
  strut('M54 33L92 22M55 42L94 31M61 32L63 39M71 29L73 36M81 26L83 33M90 23L92 30',steel,3.5)+
  panel(fireBody,red,83)+
  pane('M13 53L22 40H35V53Z','M21 48L26 43')+
  aP(aR(47,46,40,18,3),steel,4)+line('M55 52H80M55 58H80',3.5)+
  fill('M8 65H91V70H8Z','#ffd66b')+box(5,59,10,8,2,'#fff3af',3.5)+
  wheel(24,75,10)+wheel(77,75,10);

const subBody='M25 44H70Q84 44 86 59V66Q86 83 67 83H29Q7 83 7 64Q7 45 25 44Z';
const submarine=strut('M86 63H93',steel,5)+
  aP('M91 53Q98 51 97 58L95 63L98 71Q97 77 91 74L89 64Z',orange,4.5)+
  strut('M49 36V19Q49 15 54 15H61',yellow,6)+
  box(33,31,32,16,5,yellow,5)+box(37,35,22,7,2,glass,3.5)+
  panel(subBody,yellow,69)+
  aP('M15 75Q25 79 40 78H67Q77 78 83 70Q81 82 67 83H29Q20 83 15 75Z',orange,3.5)+
  [29,48,67].map(x=>C(x,61,7,glass,4.5)).join('')+aH('M25 60L28 57')+
  aBub(16,29,5)+aBub(9,14,4)+aBub(83,25,6)+aBub(94,13,3.5);

const coach='M56 35L80 29L95 34V65L66 73L56 68Z';
const engine='M7 45L23 33L61 28V68L30 82L7 76Z';
const dieselTrain=
  strut('M9 89L78 66M30 95L96 71',wood,4.5)+
  strut('M12 83L31 91M38 74L53 82M62 66L78 73M80 60L95 66',steel,3.5)+
  aP(coach,'#fff2cc')+fill('M65 58L94 50V60L65 68Z',red)+
  aP('M65 38L94 34V46L65 54Z',glass,4)+line('M75 38V50M85 36V48',3.5)+
  aP('M82 33L95 34V65L83 68L86 38Z',SH,3.5)+
  aP(engine,blue)+fill('M31 58L60 47V56L31 70L8 63V56Z','#ffdb79')+
  aP('M7 45L23 33L30 37V82L7 76Z','#459cf0',4.5)+
  pane('M11 46L23 38V50L11 56Z','M15 48L19 45')+
  pane('M35 39L47 35V45L35 49Z')+
  line('M52 38L57 36M52 45L57 43',3.5)+
  aP('M7 67L30 74L61 61V68L30 82L7 76Z',red,4)+
  C(18,61,4.5,'#ffed9a',3.5)+C(42,78,6,tire,4)+C(56,72,5,tire,4);

const bulletShell='M5 69Q13 62 24 53Q35 40 52 38L92 37Q96 37 96 43V69Q96 75 89 75H13Q6 75 5 69Z';
const bulletTrain=ln('M71 29H94M83 20H97M7 84H32',glass,3.5,4.5)+
  panel(bulletShell,white,85)+
  aP('M8 68Q33 63 44 56L96 55V65H59Q36 73 11 72Z','#2585f1',3.5)+
  pane('M32 48Q40 42 53 42L58 49L30 54Z','M41 47L48 45')+
  glassRow([64,78],42,9,9)+
  box(17,64,13,5,2,'#ffdf78',3.5)+
  aH('M42 67L52 63');

const tunnel='M6 92V49Q6 9 50 9Q94 9 94 49V92Z';
const metroFace='M20 79V43Q20 30 34 29H66Q80 30 80 43V79Q80 87 71 87H29Q20 87 20 79Z';
const metro=panel(tunnel,'#8973ca',78)+
  aP('M15 90V50Q15 19 50 19Q85 19 85 50V90Z','#24324b',4.5)+
  line('M6 53H15M13 31L21 35M29 14L32 23M71 14L68 23M87 31L79 35M85 53H94',3.5)+
  strut('M25 92L34 84M75 92L66 84',steel,4.5)+
  panel(metroFace,teal,65)+
  box(39,34,22,6,3,'#244965',3.5)+
  pane(aR(27,45,46,20,4),'M32 55L38 49')+line('M50 46V64')+
  C(32,75,5.5,'#fff7b3',4)+C(68,75,5.5,'#fff7b3',4)+
  box(44,78,12,8,2,steel,4);

const rowingHull='M5 54Q21 60 48 61Q76 61 95 51L89 66Q82 81 64 82H36Q18 82 9 67Z';
const rowboat=
  aP('M5 54Q24 45 51 47Q76 46 95 51Q79 65 49 67Q19 66 5 54Z',wood)+
  line('M27 53L31 61M66 52L66 60',4.5)+
  panel(rowingHull,teal,77)+
  aP('M13 66Q49 80 88 63L84 71Q54 86 20 75Z','#fff2b2',3.5)+
  strut('M33 64L72 24M64 64L28 25',wood,5)+
  aP('M68 27L74 15Q78 11 85 12Q88 18 84 23L74 32Z',orange,4.5)+
  aP('M25 30L15 24Q10 19 13 13Q19 11 24 15L32 25Z',yellow,4.5)+
  aH('M30 78H43');

const balloonShell='M50 4Q84 4 84 33Q84 50 63 71H37Q16 50 16 33Q16 4 50 4Z';
const balloon=strut('M37 67L41 82M63 67L59 82',steel,4)+
  aP(balloonShell,red)+
  aP('M50 4Q77 8 68 43Q64 60 58 71H42Q36 60 32 43Q23 8 50 4Z',yellow,4)+
  aP('M50 4Q60 13 56 43L53 71H47L44 43Q40 13 50 4Z','#ff9140',3.5)+
  aS(balloonShell,69)+box(35,79,30,16,5,wood,5)+
  line('M37 84H63M44 88V93M56 88V93',3.5)+aH('M24 30Q24 23 28 18');

const motorcycle=
  wheel(20,73,15)+wheel(80,73,15)+
  strut('M20 73L34 43L27 29H37',steel,5)+
  strut('M41 66H63L80 73',steel,6)+
  panel('M43 49Q50 45 54 49L69 64L64 73H42Q36 73 37 65Z',steel,55)+
  line('M44 56H53M42 62H55',3.5)+
  aP('M29 45Q34 32 47 32Q58 32 64 42L52 51H37Z',red,5)+
  aP('M58 37H76L89 48H62L54 45Z',tire,5)+
  aP('M67 49H88L92 54Q82 54 76 60L62 57Z',red,4.5)+
  aP('M7 63Q15 50 29 56L33 63L28 67Q19 61 9 69Z',red,4.5)+
  C(26,41,5.5,'#fff3a1',4)+
  box(52,69,23,7,3,steel,4)+aH('M38 39L46 37');

const vanBody='M5 59Q5 48 17 44L25 31Q27 26 35 26H86Q95 26 95 35V69Q95 76 88 76H12Q5 76 5 69Z';
const microbus=strut('M34 25V16H87V25M48 17V25M73 17V25',steel,4)+
  panel(vanBody,white,83)+
  pane('M17 46L29 32H37V48H16Z','M26 42L31 36')+
  glassRow([43,60,77],33,12,15)+
  fill('M6 56H94V65H6Z','#2685e8')+
  line('M40 50V72M73 50V72M48 53H57',3.5)+
  box(5,58,9,8,2,'#fff0a0',3.5)+box(89,58,6,8,2,red,3.5)+
  wheel(24,75,10)+wheel(78,75,10);

const heliBody='M5 55Q5 36 23 33H43Q54 33 62 48L82 49L87 37H95L93 60L61 62Q54 74 43 74H23Q5 74 5 55Z';
const helicopter=
  strut('M38 34V21M12 20H70',steel,5)+box(29,16,17,8,3,tire,4)+
  strut('M23 72L18 83M48 72L51 83M9 80Q10 85 17 85H60',steel,5)+
  panel(heliBody,orange,50)+
  pane('M12 54Q13 42 25 40H31V57H12Z','M17 49L23 44')+
  pane(aR(37,40,13,17,3))+line('M37 62H44',3.5)+
  C(89,51,8,yellow,4.5)+line('M84 56L94 46',4)+
  aH('M19 65H28');

add(
  ['a423842d-7108-48ea-8380-553a09d2d7d4','عربية إسعاف',`${ambulance}`],
  ['bc97bca2-48f4-4baf-b49c-1d42ce9321d5','عربية كارو',`${donkeyCart}`],
  ['9b9c948a-5ef1-4884-bc69-80c1c44844a9','عربية مطافي',`${fireEngine}`],
  ['62056974-2d64-4c63-b99f-ca3a7c4aac92','غواصة',`${submarine}`],
  ['4224da95-2a1b-4aba-bed0-e540f9c95e69','قطار',`${dieselTrain}`],
  ['4cf358df-3863-43e8-8bdd-d2d94a07b955','قطار سريع',`${bulletTrain}`],
  ['d5f5fff7-14d6-43f0-bdb9-0d00d700286e','مترو',`${metro}`],
  ['631ad67d-6484-476f-bf3c-fc482a7dc519','مركب',`${rowboat}`],
  ['d023f3e2-de16-4fa3-84ee-599de82042aa','منطاد',`${balloon}`],
  ['0cc4f823-2a40-4e2b-8500-9ec313b8964d','موتوسيكل',`${motorcycle}`],
  ['77af5be3-c32a-4e49-bad4-add4c78939d1','ميكروباص',`${microbus}`],
  ['85e7242d-7904-46b8-9a92-ae7db9471aac','هليكوبتر',`${helicopter}`]
);

const yachtHull='M5 59Q22 63 39 63H95L90 77Q87 82 77 82H43Q19 81 5 59Z';
const yachtWaves='M6 83Q17 76 28 83T50 83T72 83T94 83V93H6Z';
const yacht=
  strut('M65 24V15L75 17M57 21H73',steel,4)+
  aP('M43 39Q51 23 60 23H76Q84 23 87 39Z',white,5)+
  fill('M54 30H79L81 34H51Z','#377898')+
  aP('M35 48Q42 34 55 34H82Q89 34 91 47L94 64H25Z',white)+
  aP('M40 46Q46 39 57 39H80Q84 39 86 46H67L59 51H37Z','#244368',4)+
  aH('M48 46L54 42')+line('M61 40L58 48M74 40V46',3.5)+
  strut('M10 60V53L30 55L37 49',steel,3.5)+
  panel(yachtHull,white,78)+
  aP('M15 69Q30 73 46 73H91L88 79H42Q27 79 15 69Z',blue,3.5)+
  line('M58 67h5M73 67h5',4.5)+
  aP(yachtWaves,'#37c7f0',5)+aH('M12 86Q19 83 24 85M56 86Q63 83 68 85');

add(
  ['8fbc9869-6c3e-490b-bc0b-46fe85797f94','يخت',`${yacht}`]
);

}
