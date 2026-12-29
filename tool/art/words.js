/* The picture of each word, by its id in public.characters: [id, name, ..., drawing].
   Footballers are a plain shirt: colours and number, no crest, sponsor or face.
   Islamic figures are objects only, never a person.
   A place is its best known sight; a product is the thing itself. Needs icons.js and crew.js. */
let kn=0;
const V=(c,xs,w)=>xs.map(x=>`<path d="M${x} 0h${w}v100h-${w}z" fill="${c}"/>`).join('');
const kit2=(main,sleeve,num,numc,extra='')=>{const id='kk'+kn++,P='M34 10L10 23L2 50L20 56L25 47V92H75V47L80 56L98 50L90 23L66 10Q50 24 34 10Z';return `<clipPath id="${id}"><path d="${P}"/></clipPath><path d="${P}" fill="${main}"/><g clip-path="url(#${id})">${extra}<path d="M0 41L22 49L18 62L-4 54ZM100 41L78 49L82 62L104 54Z" fill="${sleeve}"/><path d="M66 14h12v80H66z" fill="${SH}"/></g><path d="${P}" fill="none" ${O}/><path d="M34 10Q50 28 66 10" fill="none" ${ST(5)}/><text x="${num>9?49:50}" y="76" text-anchor="middle" font-family="B" font-weight="800" font-size="40" fill="${numc}" stroke="${K}" stroke-width="7" paint-order="stroke" stroke-linejoin="round">${num}</text>`};
const GLOVE=`<path d="M22 60V26a7 7 0 0114 0V14a7 7 0 0114 0v-3a7 7 0 0114 0v8a7 7 0 0114 0v30l5-8a7 7 0 0112 8L78 76H26Q22 70 22 60Z" fill="#22c55e" ${O}/><path d="M36 26v18M50 14v28M64 18v24" ${ST(5)}/><path d="M36 56h28v10H36z" fill="#fff" ${ST(4)}/><rect x="24" y="74" width="54" height="18" rx="5" fill="#fff" ${O}/><path d="M34 83h34" stroke="#22c55e" stroke-width="5" stroke-linecap="round"/>`;
const keeper=c=>`<g transform="translate(-8 -4) scale(.86)">${kit2(c,'#0b1622',1,'#fff')}</g><g transform="translate(52 44) scale(.56)">${GLOVE}</g>`;
const yoke=c=>`<path d="M0 0H100V24Q50 40 0 24Z" fill="${c}"/>`,hem=c=>`<path d="M0 82h100v12H0z" fill="${c}"/>`,arms=c=>`<path d="M-5 0H25V60H-5ZM75 0h30v60H75z" fill="${c}"/>`;
const barca=n=>kit2('#1f3f9e','#fbbf24',n,'#fbbf24',V('#a5164a',[8,33,58,83],12));
const spain=n=>kit2('#c8102e','#fbbf24',n,'#fbbf24',hem('#fbbf24'));
const brazil=n=>kit2('#ffd21f','#16a34a',n,'#22c55e',`<path d="M30 0Q50 34 70 0Z" fill="#16a34a"/>`);
const city=n=>kit2('#7cc7ee','#ffffff',n,'#fff',hem('#fff'));
const real=(n,a='#7c5cd6',c='#fbbf24')=>kit2('#ffffff',a,n,c,V(a,[27,70],3));
const milan=n=>kit2('#d8202f','#0b1622',n,'#fff',V('#16181d',[8,33,58,83],12));
const england=n=>kit2('#ffffff','#d8202f',n,'#ef4444',`<path d="M46 0h8v44h-8zM0 26h100v8H0z" fill="#d8202f"/>`);
const chelsea=n=>kit2('#1d4fd1','#ffffff',n,'#fff',`<path d="M10 23L2 50M90 23L98 50" stroke="#fff" stroke-width="8"/>`);
const FOOT=[
['38ce6106-f06f-4cc9-83da-b83435b80601','محمد صلاح',kit2('#d8202f','#fff',11,'#fff',hem('#fff'))],
['bb2e5981-6296-4313-9df4-88bebdf49b03','محمد أبو تريكة',kit2('#d8202f','#d8202f',22,'#fff',`<path d="M30 0Q50 40 70 0Z" fill="#fff"/>`+hem('#fff'))],
['7550e2d9-288d-4962-814e-18093cbfc5f3','محمود الخطيب',kit2('#d8202f','#fff',10,'#fff','<path d="M0 28h100v5H0z" fill="#fff"/>')],
['0d402ab7-4478-4a17-94e6-14cde44a6cf1','حسام حسن',kit2('#ffffff','#d8202f',9,'#ef4444',yoke('#d8202f')+hem('#0b1622'))],
['f54159ca-23be-4a2c-8366-42fcc17c0f16','محمد النني',kit2('#d8202f','#0b1622',17,'#fff',`<path d="M0 34h100v12H0z" fill="#fff"/>`)],
['15c20b95-d60d-470f-9045-cbfcd7967eee','عمر مرموش',city(7)],
['c1e59315-8ba0-4301-8e64-866fa363f85f','ليونيل ميسي',kit2('#fff','#74c2f2',10,'#fbbf24',V('#74c2f2',[27,49,71],12)+V('#74c2f2',[8,88],9))],
['57bf24b8-38d7-4a43-b52a-7b9fcb59a1b1','كريستيانو رونالدو',kit2('#c8102e','#16a34a',7,'#fbbf24',hem('#16a34a')+`<path d="M30 0Q50 40 70 0Z" fill="#16a34a"/>`)],
['6b10dd1c-9445-483a-9f23-310d82bb62c3','نيمار',brazil(10)],['e1b2c3d4-0005-4000-8000-000000000006','رونالدو البرازيلي',brazil(9)],['7ed3d5ef-82ed-4ef2-9bd3-b6cdd7958832','روبرتو كارلوس',brazil(6)],
['6c5a68cc-7011-4c23-aa24-ea96b7231570','رونالدينيو',barca(10)],['e1b2c3d4-0005-4000-8000-000000000003','بيدري',barca(8)],['ddb1666a-901c-4c86-9dfb-7fafd6f88f2f','تشافي',barca(6)],['e1b2c3d4-0005-4000-8000-000000000015','خافي هيرنانديز',barca(6)],['a93aecc5-5b25-419d-a25e-54133325cfcb','رافينيا',barca(11)],['e1b2c3d4-0005-4000-8000-000000000012','فيران توريس',barca(7)],
['089ec8e9-bdc6-4cb4-82b9-fc2fd02be199','إنييستا',spain(6)],['e1b2c3d4-0005-4000-8000-000000000002','يامال',spain(19)],
['aff76627-fe7e-4a44-a3b8-4d29940f7981','زين الدين زيدان',kit2('#2454c5','#ef4444',10,'#fff',`<path d="M0 34h100v6H0z" fill="#ef4444"/>`)],
['9079e375-95bd-4f21-be6b-21c4c6c90508','كيليان مبابي',kit2('#14224f','#ef4444',7,'#fff',V('#fff',[33],34)+V('#ef4444',[38],24))],
['e1b2c3d4-0005-4000-8000-000000000005','ثيري أنري',kit2('#d8202f','#fff',14,'#fff',arms('#fff'))],
['8000c50e-3d6f-40e2-b9b5-629739d4d4b4','بوكايو ساكا',kit2('#d8202f','#14224f',7,'#fff',arms('#fff')+hem('#14224f'))],
['7714e16c-3254-409d-ac61-1d910693ab07','أنطوان جريزمان',kit2('#ffffff','#1d4fd1',7,'#60a5fa',V('#d8202f',[8,33,58,83],12))],
['e1b2c3d4-0005-4000-8000-000000000007','بول بوغبا',kit2('#c8102e','#0b1622',6,'#fff',yoke('#0b1622'))],
['e1b2c3d4-0005-4000-8000-000000000020','وين روني',england(10)],['b733052b-5036-4d5f-95a0-cda6e051fab5','ديفيد بيكهام',england(7)],
['e1b2c3d4-0005-4000-8000-000000000018','ستيفن جيرارد',kit2('#b8101f','#fbbf24',8,'#fbbf24',V('#fbbf24',[27,70],3))],
['e1b2c3d4-0005-4000-8000-000000000014','فيرجيل فان دايك',kit2('#fb7a1e','#0b1622',4,'#fff',`<path d="M0 82h100v4H0z" fill="#fff"/><path d="M0 86h100v10H0z" fill="#1d4fd1"/>`)],
['ce1590fa-1c66-4d31-9962-8ec8e2d74b37','إيرلينج هالاند',city(9)],['e1b2c3d4-0005-4000-8000-000000000016','سيرجيو أغويرو',city(10)],['bf108ed2-6820-4bb3-8632-6bf94808ec91','رودري',city(16)],['275ac833-1287-46d0-af16-bc2e30e3d24c','كيفين دي بروين',city(17)],
['e1b2c3d4-0005-4000-8000-000000000019','ديدييه دروغبا',chelsea(11)],['e1b2c3d4-0005-4000-8000-000000000017','فرانك لامبارد',chelsea(8)],
['13212311-0688-4a4b-9940-baeec67f978f','جود بيلينجهام',real(5)],['e658b209-c033-462b-8b1b-375a6de4b00a','سيرجيو راموس',real(4)],['6406acff-2a8a-437c-a6f8-2e4ef693405e','فينيسيوس جونيور',real(7)],['96d0d78b-92e0-4dc5-8879-5a20f441fd9e','كريم بنزيما',real(9)],['e1b2c3d4-0005-4000-8000-000000000008','غاريث بيل',real(11)],
['65523e1d-cb0a-4993-9750-fcf36d72ebe7','لوكا مودريتش',kit2('#ffffff','#1d4fd1',10,'#60a5fa',Array.from({length:42},(_,i)=>(i%7+(i/7|0))%2?'':`<rect x="${i%7*15-2}" y="${(i/7|0)*17-2}" width="15" height="17" fill="#d8202f"/>`).join(''))],
['1a0db23c-7bff-41b9-990f-29f94e5078e2','روبرت ليفاندوفسكي',kit2('#ffffff','#d8202f',9,'#ef4444',`<path d="M0 60h100v40H0z" fill="#d8202f"/>`)],
['e1b2c3d4-0005-4000-8000-000000000009','توماس مولر',kit2('#c8102e','#fff',25,'#fff',V('#fff',[24,73],4)+hem('#1d4fd1'))],
['e1b2c3d4-0005-4000-8000-000000000011','شيفتشينكو',milan(7)],['e1b2c3d4-0005-4000-8000-000000000004','كاكا',milan(22)],
['e1b2c3d4-0005-4000-8000-000000000010','إبراهيموفيتش',kit2('#ffd21f','#1d4fd1',10,'#60a5fa',yoke('#1d4fd1'))],
['728d84a7-1c22-45fd-abdb-21d69a26252c','جانلويجي بوفون',keeper('#7c8ea3')],['e1b2c3d4-0005-4000-8000-000000000013','أليسون بيكر',keeper('#f59e0b')],
];
const SWORDS=`<path d="M22 8L74 70" ${ST(19)}/><path d="M22 8L74 70" stroke="#dbe4ee" stroke-width="9" stroke-linecap="round"/><path d="M62 78L84 60" ${ST(15)}/><path d="M62 78L84 60" stroke="#f5b83d" stroke-width="6" stroke-linecap="round"/><path d="M75 71L88 87" ${ST(15)}/><path d="M75 71L88 87" stroke="#7c2d12" stroke-width="6" stroke-linecap="round"/><circle cx="38" cy="62" r="29" fill="#16a34a" ${O}/><circle cx="38" cy="62" r="18" fill="#f5b83d" ${ST(4)}/><circle cx="38" cy="62" r="6" fill="${K}"/><path d="M50 37a29 29 0 010 50c8-16 8-34 0-50z" fill="${SH}"/>`,
OPEN_BOOK=`<path d="M50 36C38 26 20 25 6 30V84C20 79 38 80 50 90C62 80 80 79 94 84V30C80 25 62 26 50 36Z" fill="#7c2d12" ${O}/><path d="M50 36C40 27 26 26 14 29V75C26 72 40 74 50 82C60 74 74 72 86 75V29C74 26 60 27 50 36Z" fill="#fff7dd" ${ST(4)}/><path d="M50 36V82M22 42q10 -2 19 4M22 53q10 -2 19 4M22 64q10 -2 19 4" fill="none" ${ST(4)}/><path d="M60 72C62 50 72 22 92 4C98 26 86 48 66 58Z" fill="#38bdf8" ${ST(5)}/><path d="M60 74Q68 46 86 18" fill="none" ${ST(3.500)}/>`;
const ln=(d,c,w,o=10)=>`<path d="${d}" fill="none" ${ST(w+o)}/><path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
const steel='#dbe4ee',gold='#f5b83d',wood='#a8672f',paper='#fff7dd';
const sword=(x,y,r,s=1)=>`<g transform="translate(${x} ${y}) rotate(${r}) scale(${s})"><path d="M-7 14V-38Q-7 -50 0 -58Q7 -50 7 -38V14Z" fill="${steel}" ${ST(5)}/><path d="M0 -44V8" ${ST(2.5)} opacity=".35"/><rect x="-19" y="13" width="38" height="9" rx="4.500" fill="${gold}" ${ST(5)}/><path d="M-5 22H5V38H-5Z" fill="#7c2d12" ${ST(5)}/><circle cy="42" r="6.500" fill="${gold}" ${ST(4.5)}/></g>`;
const book=(x,y,w,h,c,r=0,in_='')=>`<g transform="translate(${x} ${y}) rotate(${r})"><path d="M${-w/2} ${-h/2+6}q0 -6 6 -6H${w/2}V${h/2}H${-w/2+6}q-6 0 -6 -6z" fill="${c}" ${O}/><path d="M${-w/2+4} ${h/2-6}q0 -6 6 -6H${w/2}V${h/2-1}H${-w/2+8}q-4 0 -4 -5z" fill="${paper}" ${ST(3.5)}/><path d="M${w/2-9} ${-h/2+3}h6v${h-16}h-6z" fill="${SH}"/>${in_}</g>`;
const flat=(x,y,w,h,c)=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="4" fill="${c}" ${ST(5)}/><path d="M${x+w-12} ${y+3}h9v${h-6}h-9z" fill="${paper}"/><path d="M${x+10} ${y+3}v${h-6}M${x+18} ${y+3}v${h-6}" stroke="${gold}" stroke-width="3"/>`;
const open=(y=0,c='#7c2d12')=>`<g transform="translate(0 ${y})"><path d="M50 40C38 30 20 29 6 34V88C20 83 38 84 50 94C62 84 80 83 94 88V34C80 29 62 30 50 40Z" fill="${c}" ${O}/><path d="M50 40C40 31 26 30 14 33V79C26 76 40 78 50 86C60 78 74 76 86 79V33C74 30 60 31 50 40Z" fill="${paper}" ${ST(4)}/><path d="M50 40V86M22 48q10 -2 19 4M22 60q10 -2 19 4M78 48q-10 -2 -19 4M78 60q-10 -2 -19 4" fill="none" ${ST(4)}/></g>`;
const palm=(x,y,s)=>`<g transform="translate(${x} ${y}) scale(${s})">${ln('M0 0Q6 -24 0 -46',wood,7,9)}<g fill="#22a55f" ${ST(5)}><path d="M0 -46Q-24 -62 -36 -38Q-18 -44 0 -46Z"/><path d="M0 -46Q24 -62 36 -38Q18 -44 0 -46Z"/><path d="M0 -46Q-22 -78 -36 -62Q-16 -58 0 -46Z"/><path d="M0 -46Q22 -78 36 -62Q16 -58 0 -46Z"/><path d="M0 -46Q-8 -80 4 -84Q12 -68 0 -46Z"/></g><circle cx="-6" cy="-40" r="5" fill="#b45309" ${ST(3)}/><circle cx="7" cy="-39" r="5" fill="#b45309" ${ST(3)}/></g>`;
const quill=(x,y,s,c='#38bdf8',r=0)=>`<g transform="translate(${x} ${y}) rotate(${r}) scale(${s})"><path d="M0 -10C2 -32 12 -60 32 -78C38 -56 26 -34 8 -24Z" fill="${c}" ${ST(5)}/><path d="M-2 6Q8 -24 26 -62" fill="none" ${ST(3.5)}/></g>`;
const FIG=[
['d924a231-7b7e-4d29-aee9-9a615549b7da','أبو بكر الصديق','جبل وغار','الغار في الهجرة',`<path d="M0 92L24 40L38 52L58 12L100 92Z" fill="#c08a4e" ${O}/><path d="M58 16L96 90H76L64 50Z" fill="${SH}"/><path d="M34 92V74q0 -16 16 -16t16 16v18z" fill="${K}"/><path d="M50 26l-7 14M20 62l-6 14" ${ST(4)} opacity=".45"/><circle cx="16" cy="20" r="11" fill="#fbbf24" ${ST(5)}/>`],
['cdaa03eb-1535-482d-b322-1a867cf52922','عمر بن الخطاب','ميزان','العدل',`${ln('M50 14V84',gold,7)}${ln('M16 26H84',gold,6)}<circle cx="50" cy="14" r="8" fill="${gold}" ${ST(5)}/><path d="M16 28L4 60M16 28L28 60M84 28L72 60M84 28L96 60" ${ST(3.5)}/><path d="M0 60H32Q30 76 16 76T0 60ZM68 60h32Q98 76 84 76T68 60Z" fill="#38bdf8" ${ST(5)}/><path d="M28 94q4 -14 22 -14t22 14z" fill="${gold}" ${O}/>`],
['73807939-8984-48fe-817f-864479b2c3ff','عثمان بن عفان','بير','بير رومة',`<path d="M18 62V24M82 62V24" ${ST(13)}/><path d="M18 62V24M82 62V24" stroke="${wood}" stroke-width="5" stroke-linecap="round"/><path d="M4 28L50 4L96 28Z" fill="#c2410c" ${O}/><path d="M50 28V46" ${ST(4)}/><path d="M39 44h22l-3 18H42z" fill="#38bdf8" ${ST(5)}/><path d="M8 62H92V94H8Z" fill="#94a3b8" ${O}/><path d="M8 78H92M30 62v16M58 62v16M20 78v16M46 78v16M74 78v16" ${ST(3.5)}/><path d="M80 64h10v28H80z" fill="${SH}"/>`],
['cf862c1b-c868-4688-b099-b9764bd17fb2','علي بن أبي طالب','حصن وراية','راية خيبر',`<g transform="translate(0 14) scale(1 .85)"><path d="M4 94V20h14v9h12v-9h14v9h12v-9h14v9h12v-9h14v74z" fill="#cda066" ${O}/><path d="M24 94V66q0 -24 26 -24t26 24v28z" fill="${wood}" ${O}/><path d="M50 44v50M37 48v46M63 48v46" ${ST(3.5)}/><path d="M26 64h48M25 80h50" ${ST(9)}/><path d="M26 64h48M25 80h50" stroke="#94a3b8" stroke-width="3.500"/><circle cx="43" cy="72" r="3.500" fill="${gold}"/><circle cx="57" cy="72" r="3.500" fill="${gold}"/><path d="M84 24h9v68h-9z" fill="${SH}"/></g><path d="M50 24V-2" ${ST(6)}/><path d="M51 -2H80l-7 8 7 8H51z" fill="#fff" ${ST(5)}/>`],
['f1b2c3d4-0006-4000-8000-000000000004','عائشة بنت أبي بكر','كتب ومخطوطة','العلم والرواية',`${flat(8,74,84,18,'#7c3aed')}${flat(16,56,72,18,'#14b8a6')}${flat(10,38,76,18,'#ec4899')}<g transform="rotate(-8 50 24)"><rect x="20" y="16" width="60" height="16" fill="${paper}" ${ST(5)}/><rect x="12" y="12" width="12" height="24" rx="6" fill="${gold}" ${ST(5)}/><rect x="76" y="12" width="12" height="24" rx="6" fill="${gold}" ${ST(5)}/><path d="M44 14h10v20H44z" fill="#ef4444"/></g>`],
['f1b2c3d4-0006-4000-8000-000000000003','فاطمة الزهراء','نور','الزهراء يعني المنيرة',`<circle cx="50" cy="50" r="46" fill="#fde68a" opacity=".28"/><circle cx="50" cy="50" r="33" fill="#fde68a" opacity=".45"/>${[22.5,67.5,112.5,157.5,202.5,247.5,292.5,337.5].map(a=>`<path d="M50 6v-5" transform="rotate(${a} 50 50)" ${ST(11)}/><path d="M50 6v-5" transform="rotate(${a} 50 50)" stroke="#fbbf24" stroke-width="5" stroke-linecap="round"/>`).join('')}<path d="${Array.from({length:16},(_,i)=>{const t=i*Math.PI/8,r=i%2?26:36;return (i?"L":"M")+(50+r*Math.sin(t)).toFixed(1)+" "+(50-r*Math.cos(t)).toFixed(1)}).join("")}Z" fill="#fff" ${O}/><circle cx="50" cy="50" r="13" fill="#fbbf24" ${ST(5)}/>`],
['f1b2c3d4-0006-4000-8000-000000000005','حمزة بن عبد المطلب','سيفين متقاطعين','شجاعته في بدر',`${sword(38,56,40,.94)}${sword(62,56,-40,.94)}`],
['6b1c7ea4-b798-47e5-a95a-d893702c437c','خالد بن الوليد','سيف ودرع','سيف الله المسلول',SWORDS],
['646d8a48-8005-4879-8ab6-29672c6208d5','بلال بن رباح','مئذنة وصوت','أول مؤذن',`<path d="M50 14V8" ${ST(5)}/><path d="M53 -4a6.500 6.500 0 100 11 8 8 0 010-11z" fill="${gold}" ${ST(3)}/><path d="M41 32Q41 22 50 13Q59 22 59 32Z" fill="#16a34a" ${ST(5)}/><path d="M42 32h16v14H42z" fill="${paper}" ${ST(5)}/><path d="M34 46h32v8H34z" fill="${gold}" ${ST(5)}/><path d="M39 54h22v24H39z" fill="${paper}" ${ST(5)}/><path d="M55 57h4v18h-4z" fill="${SH}"/><path d="M32 78h36v16H32z" fill="${gold}" ${ST(5)}/><path d="M47 72V62q3 -5 6 0v10zM47.500 42v-5q2.500 -4 5 0v5z" fill="${K}"/>${ln('M24 28q-8 11 0 22M76 28q8 11 0 22',gold,4,8)}${ln('M11 20q-13 19 0 38M89 20q13 19 0 38',gold,4,8)}`],
['6425c822-f7e3-403e-a4af-43282ca9acaa','سلمان الفارسي','جاروف وخندق','فكرة الخندق',`<path d="M0 60H26L38 94H0ZM100 60H74L62 94h38Z" fill="#c08a4e" ${O}/><path d="M26 60L38 94H62L74 60Z" fill="#5b3a1a" ${ST(5)}/><path d="M6 72h12M84 78h10M10 84h14" ${ST(3.5)} opacity=".45"/><g transform="rotate(18 50 40)">${ln('M50 2V44',wood,6)}${ln('M40 2H60',wood,5)}<path d="M35 42H65V58Q62 76 50 82Q38 76 35 58Z" fill="${steel}" ${O}/><path d="M56 46h6v12q-2 10 -6 14z" fill="${SH}"/></g>`],
['054e4e75-1bc8-4684-bdba-bb8146ba166b','سعد بن أبي وقاص','قوس وسهم','أول من رمى بسهم',`${ln('M26 6Q86 26 80 80',wood,8)}<path d="M26 6L80 80" ${ST(3)}/>${ln('M14 84L80 24','#e2e8f0',5,8)}<path d="M94 10L88 34L72 18Z" fill="${steel}" ${ST(5)}/><path d="M22 76L6 78L4 92L18 94L28 84Z" fill="#ef4444" ${ST(5)}/>`],
['2b4a81a5-a3a2-4267-91d0-d2693be45c0f','الزبير بن العوام','سيف وشمس','معروف بالشجاعة',`<circle cx="50" cy="50" r="34" fill="#fbbf24" ${ST(5)}/>${[0,45,90,135,180,225,270,315].map(a=>`<path d="M50 5v5" transform="rotate(${a} 50 50)" ${ST(6)}/>`).join('')}${sword(50,56,0,.92)}`],
['1678edf2-7f94-4719-99bf-0ddf1b6b4fba','طلحة بن عبيد الله','درع وسهام','حمى النبي في أحد',`<path d="M50 14Q70 24 90 22C92 60 78 84 50 96C22 84 8 60 10 22Q30 24 50 14Z" fill="#2f7fe0" ${O}/><path d="M50 14Q70 24 90 22C92 60 78 84 50 96Z" fill="${SH}"/><path d="M50 27Q64 34 78 33C78 58 68 74 50 83C32 74 22 58 22 33Q36 34 50 27Z" fill="none" stroke="${gold}" stroke-width="5" stroke-linejoin="round"/>${[[30,64,-42],[70,34,38],[68,68,60]].map(([x,y,a])=>`<g transform="translate(${x} ${y}) rotate(${a})">${ln('M0 0V-32','#e2e8f0',4,8)}<path d="M0 -26L-9 -34V-44L0 -36L9 -44V-34Z" fill="#ef4444" ${ST(4)}/></g>`).join('')}`],
['c733b154-db9f-45a1-8e82-38eef211f681','عبد الرحمن بن عوف','كيس دنانير','تجارته وصدقاته',`<path d="M38 26L30 8Q40 14 50 8Q60 14 70 8L62 26Z" fill="#c98232" ${O}/><path d="M38 28H62C86 44 90 92 72 92H28C10 92 14 44 38 28Z" fill="#c98232" ${O}/><path d="M62 30C84 46 86 86 72 89H60C76 76 74 48 62 30Z" fill="${SH}"/><path d="M34 28H66" ${ST(12)}/><path d="M34 28H66" stroke="#ef4444" stroke-width="5" stroke-linecap="round"/><circle cx="48" cy="62" r="15" fill="${gold}" ${ST(5)}/><circle cx="48" cy="62" r="7" fill="none" ${ST(3)}/><ellipse cx="84" cy="88" rx="14" ry="7" fill="${gold}" ${ST(5)}/><ellipse cx="84" cy="80" rx="14" ry="7" fill="${gold}" ${ST(5)}/><ellipse cx="14" cy="89" rx="13" ry="7" fill="${gold}" ${ST(5)}/>`],
['fb5306aa-b880-48dc-af60-1aa50ceb9f85','أبو هريرة','قطة','معنى كنيته',`<path d="M22 44L20 12L42 28H58L80 12L78 44Q88 60 78 76Q66 92 50 92T22 76Q12 60 22 44Z" fill="#f59e0b" ${O}/><path d="M27 34L27 23L36 30ZM73 34V23L64 30Z" fill="#fbcfe8"/><path d="M50 30v11M39 31l3 9M61 31l-3 9" ${ST(4)}/><path d="M70 34Q86 58 74 76Q66 86 58 89Q76 64 70 34Z" fill="${SH}"/><path d="M30 56q6 -7 12 0M58 56q6 -7 12 0" fill="none" ${ST(5)}/><path d="M46 65h8l-4 5z" fill="${K}" ${ST(3)}/><path d="M50 70q-3 8 -10 5M50 70q3 8 10 5M24 66L6 62M24 73L8 78M76 66L94 62M76 73L92 78" fill="none" ${ST(3.5)}/>`],
['e43cb8af-2c83-4862-9aea-8b24128354ab','أنس بن مالك','إبريق وطشت','خادم الرسول',`${ln('M62 30Q92 26 82 50Q78 62 64 62',gold,5)}${ln('M36 52Q22 48 22 24L14 20',gold,6)}<path d="M42 12H60L56 34C70 44 70 66 60 72H42C32 66 32 44 46 34Z" fill="${gold}" ${O}/><path d="M56 36C66 46 66 64 58 70H52C60 60 60 46 54 36Z" fill="${SH}"/><path d="M38 10H64" ${ST(11)}/><path d="M38 10H64" stroke="#b7811a" stroke-width="4" stroke-linecap="round"/><path d="M11 28q-8 12 0 15q8 -3 0 -15z" fill="#38bdf8" ${ST(3.5)}/><path d="M4 74H92Q88 94 70 94H26Q8 94 4 74Z" fill="#94a3b8" ${O}/><path d="M14 78h68q-3 5 -8 5H22q-5 0 -8 -5z" fill="#38bdf8"/>`],
['f1b2c3d4-0006-4000-8000-000000000007','جابر بن عبد الله','قدر على النار','وليمة يوم الخندق',`<path d="M24 94Q18 80 30 74Q30 84 38 84Q34 70 50 64Q50 80 60 82Q66 80 66 72Q82 82 76 94Z" fill="#fb7a1e" ${ST(5)}/><path d="M12 30H88V46C88 68 74 74 50 74S12 68 12 46Z" fill="#475569" ${O}/><path d="M74 33h11v14c0 12-6 19-16 22 5-8 6-22 5-36z" fill="${SH}"/><path d="M6 28H94" ${ST(13)}/><path d="M6 28H94" stroke="#94a3b8" stroke-width="5" stroke-linecap="round"/><path d="M34 18q-6 -8 0 -16M50 18q-6 -8 0 -16M66 18q-6 -8 0 -16" fill="none" ${ST(5)} opacity=".55"/>`],
['668b7ba2-98b9-4909-b063-913df7e4b7c8','سعد بن معاذ','راية','راية الأنصار',`${ln('M20 6V94',wood,6)}<path d="M24 12Q46 2 62 14T96 14L86 34L96 56Q78 66 60 56T24 56Z" fill="#16a34a" ${O}/><path d="M78 18q8 1 14 -1L83 34L91 53q-7 3 -14 3z" fill="${SH}"/><path d="M34 24q12 -5 24 2t20 2M34 44q12 -5 24 2t20 2" fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round" opacity=".8"/><circle cx="20" cy="6" r="6" fill="${gold}" ${ST(4)}/>`],
['f1b2c3d4-0006-4000-8000-000000000006','معاذ بن جبل','رسالة مختومة','سفره معلم لليمن',`<path d="M22 18H78V80H22Z" fill="${paper}" ${O}/><path d="M12 10H88V24H12Z" fill="#f3d9a4" ${O}/><path d="M12 76H88V90H12Z" fill="#f3d9a4" ${O}/><path d="M34 36H66M34 48H66M34 60H48" ${ST(4.5)}/><path d="M56 62l-4 24l11 -7l11 7l-4 -24z" fill="#ef4444" ${ST(4)}/><circle cx="63" cy="60" r="12" fill="#ef4444" ${ST(5)}/><circle cx="63" cy="60" r="5" fill="${gold}"/>`],
['80451b68-01b6-4401-9a1f-cdd9fad1ab27','عبد الله بن عباس','كتاب على حامل','ترجمان القرآن',`<g transform="translate(0 -22)">${open()}</g><path d="M22 70L72 94M78 70L28 94" ${ST(15)}/><path d="M22 70L72 94M78 70L28 94" stroke="${wood}" stroke-width="7" stroke-linecap="round"/>`],
['75836334-ab69-4393-a454-2a83b82104c6','عمرو بن العاص','خيمة ونخلة','الفسطاط وفتح مصر',`${palm(82,86,.86)}<path d="M36 22V6" ${ST(5)}/><path d="M37 6h18l-5 6 5 6H37z" fill="#ef4444" ${ST(4)}/><path d="M36 22Q26 60 0 90H72Q46 60 36 22Z" fill="#f3d9a4" ${O}/><path d="M36 26Q44 62 68 88H54Q42 60 36 26Z" fill="${SH}"/><path d="M36 48L24 90H48Z" fill="${K}"/><path d="M-2 92H98" ${ST(6)}/>`],
['f1b2c3d4-0006-4000-8000-000000000015','عمر بن عبد العزيز','شمعة','قصة شمعة بيت المال',`<path d="M50 2Q68 24 50 36Q32 24 50 2Z" fill="#fb7a1e" ${ST(5)}/><path d="M50 16Q57 26 50 32Q43 26 50 16Z" fill="#fde68a"/><path d="M50 36v8" ${ST(4)}/><path d="M36 46q14 -7 28 0V80H36Z" fill="${paper}" ${O}/><path d="M36 47q14 9 28 0v8q-5 10 -9 0q-5 -5 -9 3q-6 8 -10 -3z" fill="#fff" ${ST(3.5)}/><path d="M14 78H86Q82 94 66 94H34Q18 94 14 78Z" fill="${gold}" ${O}/>${ln('M85 82q14 -2 10 -12',gold,4,8)}`],
['89a4cd82-c04f-493e-8d2a-5d0bcbdbe3eb','طارق بن زياد','مركب وجبل','جبل طارق والأندلس',`<path d="M46 74L64 22L78 34L100 74Z" fill="#94a3b8" ${O}/><path d="M64 26L78 36L98 72H78Z" fill="${SH}"/><path d="M34 60V8" ${ST(6)}/><path d="M38 10Q66 32 38 54Z" fill="${paper}" ${ST(5)}/><path d="M30 18Q10 38 30 54Z" fill="#ef4444" ${ST(5)}/><path d="M2 60H72L60 82H14Z" fill="${wood}" ${O}/><path d="M-2 88q13 -9 26 0t26 0t26 0t26 0" fill="none" ${ST(13)}/><path d="M-2 88q13 -9 26 0t26 0t26 0t26 0" fill="none" stroke="#38bdf8" stroke-width="6" stroke-linecap="round"/>`],
['76ba24d3-1ad3-49d7-b1ba-ac96417c67df','صلاح الدين الأيوبي','قلعة','بنى قلعة القاهرة',`<path d="M50 34V4" ${ST(6)}/><path d="M51 4H78l-7 8 7 8H51z" fill="#fbbf24" ${ST(5)}/><path d="M34 60V34h7v6h6v-6h7v6h6v-6h7v26z" fill="#cda066" ${O}/><path d="M22 92V62h56v30z" fill="#e2b36a" ${O}/><path d="M2 94V42h7v7h6v-7h7v7h6v-7h4v52zM68 94V42h4v7h6v-7h7v7h6v-7h7v52z" fill="#f0c884" ${O}/><path d="M88 52h7v40h-7zM24 52h5v40h-5z" fill="${SH}"/><path d="M39 94V78q11 -15 22 0v16z" fill="${K}"/><path d="M16 62v9M82 62v9M50 46v7" ${ST(6)}/>`],
['f1b2c3d4-0006-4000-8000-000000000016','نور الدين زنكي','منبر','منبر الأقصى',`<path d="M8 94V80h12V68h12V56h12V44h12V94Z" fill="${wood}" ${O}/><path d="M56 94V22H90V94Z" fill="${wood}" ${O}/><path d="M54 22Q56 10 73 2Q90 10 92 22Z" fill="${gold}" ${O}/><path d="M63 62V38q10 -14 20 0v24z" fill="${K}"/><path d="M62 72h22v14H62z" fill="none" stroke="${gold}" stroke-width="4"/><path d="M8 72L46 34" ${ST(10)}/><path d="M8 72L46 34" stroke="${gold}" stroke-width="4" stroke-linecap="round"/><path d="M32 74h14v12H32z" fill="none" stroke="${gold}" stroke-width="4"/>`],
['f1b2c3d4-0006-4000-8000-000000000018','هارون الرشيد','قصر بغداد','عصر بغداد الذهبي',`<path d="M16 22V2M84 22V2" ${ST(5)}/><path d="M17 2h16l-5 6 5 6H17zM83 2H67l5 6-5 6h16z" fill="#ef4444" ${ST(4)}/><path d="M4 92V24h6v6h6v-6h6v6h6v62zM96 92V24h-6v6h-6v-6h-6v6h-6v62z" fill="#e2b36a" ${O}/><path d="M28 92V40H72V92Z" fill="#f3d9a4" ${O}/><path d="M26 40h48V30H26z" fill="#14b8a6" ${O}/><path d="M34 92V64q16 -26 32 0v28z" fill="#14b8a6" ${ST(5)}/><path d="M41 92V70q9 -15 18 0v22z" fill="${K}"/><path d="M16 46v10M84 46v10M16 70v8M84 70v8" ${ST(7)}/><path d="M89 34h4v56h-4z" fill="${SH}"/><path d="M-1 94H101" ${ST(7)}/>`],
['f1b2c3d4-0006-4000-8000-000000000017','محمد الفاتح','مدفع','فتح القسطنطينية',`<g transform="rotate(-20 50 50)"><path d="M10 36Q2 50 10 66H84V36Z" fill="#64748b" ${O}/><path d="M80 32H94V70H80Z" fill="#94a3b8" ${O}/><path d="M34 36v30M58 36v30" ${ST(5)}/><path d="M12 56H78V63H12Z" fill="${SH}"/></g><path d="M10 88L46 58L76 88Z" fill="${wood}" ${O}/><circle cx="40" cy="78" r="17" fill="${gold}" ${O}/><path d="M40 63v30M25 78h30M30 68l20 20M50 68L30 88" ${ST(3.5)}/><circle cx="40" cy="78" r="5" fill="${K}"/><circle cx="84" cy="86" r="9" fill="${K}"/>`],
['f1b2c3d4-0006-4000-8000-000000000011','الإمام أبو حنيفة','لفة قماش','كان تاجر قماش',`<path d="M22 24H84V72Q76 82 68 72T52 72T36 72T22 74Z" fill="#ec4899" ${O}/><path d="M70 28h11v44q-6 5 -11 0z" fill="${SH}"/><path d="M26 54H82" stroke="${gold}" stroke-width="6"/><path d="M34 38l5 5 5 -5 5 5 5 -5 5 5 5 -5 5 5" fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/><path d="M4 8H96" ${ST(14)}/><path d="M4 8H96" stroke="${wood}" stroke-width="6" stroke-linecap="round"/><rect x="14" y="-1" width="72" height="28" rx="13" fill="#f472b6" ${O}/><path d="M24 7h50" stroke="${HI}" stroke-width="5" stroke-linecap="round"/><path d="M8 86H92" ${ST(12)}/><path d="M8 86H92" stroke="${gold}" stroke-width="5" stroke-linecap="round"/><path d="M24 81v5M38 81v5M52 81v5M66 81v5M80 81v5" ${ST(3)}/>`],
['d6a53861-a28f-41c3-8f66-f2acf333df17','الإمام مالك','كتاب ونخلة','الموطأ وأهل المدينة',`${palm(72,76,.84)}${book(36,64,54,58,'#16a34a',-6,`<path d="M-14 -14h22M-14 -4h22" stroke="${gold}" stroke-width="5" stroke-linecap="round"/>`)}`],
['f1b2c3d4-0006-4000-8000-000000000012','مالك بن أنس','كتاب ونخلة','نفس الإمام مالك',`${palm(72,76,.84)}${book(36,64,54,58,'#16a34a',-6,`<path d="M-14 -14h22M-14 -4h22" stroke="${gold}" stroke-width="5" stroke-linecap="round"/>`)}`],
['9ff12487-4599-400e-b1f0-4f48cce14104','الإمام الشافعي','كتاب وهدف سهام','كان رامي ماهر',`${book(38,58,58,66,'#1d4fd1',-5,`<path d="M-16 -16h24M-16 -6h24" stroke="${gold}" stroke-width="5" stroke-linecap="round"/>`)}<circle cx="70" cy="66" r="25" fill="#ef4444" ${O}/><circle cx="70" cy="66" r="15" fill="#fff" ${ST(4)}/><circle cx="70" cy="66" r="6" fill="#ef4444" ${ST(3)}/>${ln('M70 66L90 28','#e2e8f0',4,7)}<path d="M86 34L84 20L94 12L100 26Z" fill="#fbbf24" ${ST(4)}/>`],
['d9bba8c5-c045-4830-9c4a-d43abc620368','الإمام أحمد بن حنبل','محبرة وريشة','ملازم المحبرة',`${quill(54,46,.6,'#22c55e')}<path d="M36 46H66V56H36Z" fill="${gold}" ${O}/><path d="M32 56H70C86 62 90 92 78 92H24C12 92 16 62 32 56Z" fill="#1d4fd1" ${O}/><path d="M70 58C84 64 85 86 76 89H64C76 80 76 66 70 58Z" fill="${SH}"/><path d="M26 74q6 -8 14 -9" stroke="${HI}" stroke-width="5" stroke-linecap="round" fill="none"/>`],
['c640c2a2-8e74-4289-a5e1-b5b3998dbf6d','الإمام البخاري','كتاب وريشة','صحيح البخاري',OPEN_BOOK],
['579594a9-235d-44b6-9530-fd9c15f77337','الإمام مسلم','كتاب بختم نجمة','صحيح مسلم',book(50,50,72,86,'#0f766e',0,`<rect x="-24" y="-34" width="48" height="54" rx="6" fill="none" stroke="${gold}" stroke-width="4"/><path d="M0 -26l5.500 11 12 1.800-8.700 8.400 2 12L0 1.500l-10.800 5.700 2-12-8.700-8.400 12-1.800z" fill="${gold}" ${ST(4)}/>`)],
['f1b2c3d4-0006-4000-8000-000000000013','الإمام الغزالي','كتاب وشروق','إحياء علوم الدين',`<circle cx="50" cy="36" r="20" fill="#fbbf24" ${ST(5)}/>${[-72,-36,0,36,72].map(a=>`<g transform="rotate(${a} 50 36)"><path d="M50 8V2" ${ST(10)}/><path d="M50 8V2" stroke="#fbbf24" stroke-width="4" stroke-linecap="round"/></g>`).join('')}${open(4,'#7c3aed')}`],
['9da702b6-8e1e-4d6d-b9c8-a04d9adaa9be','النووي','كتاب ونبات','رياض الصالحين',`${ln('M50 48Q48 28 50 12','#22a55f',5,8)}<path d="M50 34Q28 36 24 14Q46 12 50 34ZM51 28Q70 30 78 8Q56 6 51 28Z" fill="#22c55e" ${ST(5)}/><circle cx="50" cy="10" r="7" fill="#f472b6" ${ST(4)}/>${open(4,'#15803d')}`],
['19f1dbd6-4727-4132-a57a-64cd2adecba6','ابن تيمية','مجلدات كتير','كتر مؤلفاته',`${[[6,30,18,'#ef4444'],[26,18,18,'#1d4fd1'],[46,34,16,'#16a34a']].map(([x,y,w,c])=>`<rect x="${x}" y="${y}" width="${w}" height="${88-y}" rx="3" fill="${c}" ${ST(5)}/><path d="M${x+3} ${y+12}h${w-6}M${x+3} 76h${w-6}" stroke="${gold}" stroke-width="4"/>`).join('')}<g transform="rotate(16 82 88)"><rect x="66" y="26" width="18" height="62" rx="3" fill="#7c3aed" ${ST(5)}/><path d="M69 38h12M69 76h12" stroke="${gold}" stroke-width="4"/></g><path d="M0 92H100" ${ST(13)}/><path d="M0 92H100" stroke="${wood}" stroke-width="5" stroke-linecap="round"/>`],
['24342fad-04ec-415c-a337-22fe4fde5736','ابن القيم','هون وأعشاب','الطب النبوي',`<path d="M34 42Q14 34 16 10Q38 14 40 40ZM44 38Q38 14 54 2Q64 20 52 40Z" fill="#22c55e" ${ST(5)}/>${ln('M60 46L84 8',wood,9)}<path d="M12 42H88C86 64 76 76 66 80H34C24 76 14 64 12 42Z" fill="${gold}" ${O}/><path d="M72 45H84C82 62 74 72 65 77H56C68 70 72 58 72 45Z" fill="${SH}"/><path d="M28 90Q50 72 72 90V94H28Z" fill="${gold}" ${O}/>`],
['f1b2c3d4-0006-4000-8000-000000000010','ابن حجر العسقلاني','كتاب ومفتاح','فتح الباري',`${book(42,46,64,78,'#b45309',-4,`<rect x="-20" y="-28" width="40" height="42" rx="6" fill="none" stroke="${gold}" stroke-width="4"/>`)}<g transform="translate(66 64) rotate(40)">${ln('M0 -4V34M0 22H12M0 34H12',gold,6,8)}<circle cy="-14" r="13" fill="none" ${ST(15)}/><circle cy="-14" r="13" fill="none" stroke="${gold}" stroke-width="6"/></g>`],
['f1b2c3d4-0006-4000-8000-000000000014','ابن رشد','أقواس قرطبة','ابن قرطبة',`${[27,73].map(x=>`<path d="M${x-23} 46a23 25 0 0146 0h-13a10 12 0 00-20 0z" fill="#fff" ${ST(5)}/>`).join('')}${[27,73].map(x=>[[-23,46,-10,46,-13,38,-21,36],[-16,28,-8,37,-3,34,-7,22],[4,21,2,34,8,37,15,27],[21,36,11,41,10,46,23,46]].map(p=>`<path d="M${x+p[0]} ${p[1]}L${x+p[2]} ${p[3]}L${x+p[4]} ${p[5]}L${x+p[6]} ${p[7]}Z" fill="#dc2626" ${ST(2.5)}/>`).join('')).join('')}${[[2,14],[43,14],[84,14]].map(([x,w])=>`<path d="M${x-3} 46h${w+6}v9h-${w+6}z" fill="${gold}" ${ST(5)}/><path d="M${x} 55h${w}v33h-${w}z" fill="#e2e8f0" ${ST(5)}/><path d="M${x+w-5} 57h4v29h-4z" fill="${SH}"/>`).join('')}<path d="M-2 92H102" ${ST(12)}/><path d="M-2 92H102" stroke="#e2b36a" stroke-width="5" stroke-linecap="round"/>`],
];
const WORDS=[...FOOT,...FIG];
const add=(...words)=>WORDS.push(...words);
/* Places. */
{
const p=(d,f,w=6,x='')=>`<path d="${d}" fill="${f}" ${ST(w)} ${x}/>`,sh=d=>`<path d="${d}" fill="${SH}"/>`,l=(d,w=4,c=K)=>`<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
const c=(x,y,r,f,w=5)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${f}" ${ST(w)}/>`,b=(x,y,w,h,f,r=2,o=5)=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${f}" ${ST(o)}/>`;
const sun=(x,y,r=12)=>c(x,y,r,'#fbbf24'),sea=(y=80,f='#38bdf8')=>p(`M0 ${y}q12.500 -9 25 0t25 0t25 0t25 0V97H0z`,f)+l(`M14 ${y+9}q6 -4 12 0M56 ${y+9}q6 -4 12 0`,3.5,'#e0f7ff');
const cres=(x,y,s=1)=>`<g transform="translate(${x} ${y-3}) scale(${s})"><path d="M0 12V6" ${ST(5)}/><path d="M4 -8A9 9 0 104 8A8 8 0 014 -8Z" fill="none" ${ST(9)}/><path d="M4 -8A9 9 0 104 8A8 8 0 014 -8Z" fill="#fbbf24" stroke="#fbbf24" stroke-width="2.500" stroke-linejoin="round"/></g>`;
const palm=(x,y,s=1)=>`<g transform="translate(${x} ${y}) scale(${s})">${l('M0 0Q0 -18 5 -34',13)}${l('M0 0Q0 -18 5 -34',6,'#c98249')}${['M5 -36Q-10 -48 -22 -34','M5 -36Q-8 -34 -13 -18','M5 -36Q18 -34 22 -18','M5 -36Q20 -48 32 -34','M5 -36Q4 -50 14 -58'].map(d=>l(d,13)).join('')}${['M5 -36Q-10 -48 -22 -34','M5 -36Q-8 -34 -13 -18','M5 -36Q18 -34 22 -18','M5 -36Q20 -48 32 -34','M5 -36Q4 -50 14 -58'].map(d=>l(d,6.5,'#22c55e')).join('')}</g>`;
const win=(xs,ys,w=5,h=7,f='#0b1622')=>xs.map(x=>ys.map(y=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="1.500" fill="${f}"/>`).join('')).join('');
const min=(x,y,h,f,cap='#fbbf24',w=9)=>p(`M${x-w/2} ${y}V${y-h}h${w}V${y}z`,f,4.5)+b(x-w/2-3,y-h*.62,w+6,5,f,1,4)+p(`M${x-w/2-1} ${y-h}Q${x} ${y-h-16} ${x+w/2+1} ${y-h}z`,cap,4.5);
add(
['c1b2c3d4-0003-4000-8000-000000000005','أبو ظبي','جامع أبيض بقباب',min(9,88,56,'#fff')+min(91,88,56,'#fff')+p('M18 88V60h64v28z','#fff')+p('M20 60C14 46 28 44 30 36C32 44 44 46 40 60zM60 60C56 46 68 44 70 36C72 44 86 46 80 60z','#f1f5f9',5)+p('M32 60C22 36 46 32 50 14C54 32 78 36 68 60z','#fff')+sh('M54 27C60 36 74 40 66 57H58C62 46 60 36 54 27z')+cres(50,6,.8)+p('M42 88V74q8 -11 16 0v14z','#38bdf8',5)+p('M24 88V76q5 -7 10 0v12zM66 88V76q5 -7 10 0v12z','#fbbf24',4)+l('M2 90H98',7)],
['c1b2c3d4-0003-4000-8000-000000000004','أسوان','مركب شراعي في النيل',sun(16,18)+p('M56 72Q60 50 74 48Q92 46 100 72z','#d9924a')+sh('M82 49Q96 52 100 70H88z')+palm(82,52,.78)+l('M40 72V10',7)+p('M40 8Q72 34 66 66Q54 60 40 62z','#fff')+sh('M56 25Q70 44 65 62L56 60z')+p('M12 68H72Q66 84 56 84H26Q16 82 12 68z','#a8672f')+sea(84)],
['c1b2c3d4-0003-4000-8000-000000000006','إسطنبول','قبب ومئذنتين رفيعين',min(8,88,66,'#e2e8f0','#64748b',7)+min(92,88,66,'#e2e8f0','#64748b',7)+p('M17 88V64h66v24z','#e8c9a0')+p('M17 64Q18 48 34 48H66Q82 48 83 64z','#94a3b8',5)+p('M28 50Q28 22 50 22T72 50z','#94a3b8')+sh('M58 25Q70 32 69 47H60Q62 34 58 25z')+cres(50,13,.85)+win([31,40,49,58],[52],4,6)+p('M43 88V76q7 -10 14 0v12z','#7c2d12',5)+p('M24 88V78q4 -6 8 0v10zM68 88V78q4 -6 8 0v10z','#38bdf8',4)+l('M-2 90H102',7)],
['57686c9d-8e30-4a75-8455-36ca0434337c','الأهرامات','أهرامات الجيزة',`<circle cx="78" cy="22" r="14" fill="#fbbf24" ${ST(5)}/><path d="M44 88L72 42L98 88Z" fill="#e89a3c" ${O}/><path d="M2 88L38 20L74 88Z" fill="#fcc65f" ${O}/><path d="M38 24L70 86H50Z" fill="${SH}"/><path d="M27 48h9M19 64h13M42 64h6M11 78h9M32 78h10" ${ST(3.500)} opacity=".5"/>`],
['ce6eeab7-c4d4-417f-ad19-5f1bc2b3ee45','الإسكندرية','قلعة قايتباي والبحر',sun(88,14,9)+p('M8 78V46h84v32z','#f3d9a4')+p('M4 80V38q9 -8 18 0v42zM78 80V38q9 -8 18 0v42z','#e8c078')+p('M28 60V24h5v-7h8v7h5v-7h8v7h5v-7h8v7h5v36z','#fcedc4')+sh('M62 27h7v32h-7zM86 38h7v38h-7z')+c(50,38,7,'#7dd3fc',4)+p('M42 78V64q8 -10 16 0v14z','#7c2d12',5)+win([10,84],[48,60],5,7)+sea(78,'#0ea5e9')],
['c1b2c3d4-0003-4000-8000-000000000015','البحر الميت','ملح ومية وشمس',sun(74,22,14)+l('M74 0v-3M94 8l3 -3M98 24h4M54 8l-3 -3',5,'#fbbf24')+p('M0 52Q16 30 32 42Q46 22 62 40Q78 34 100 52V62H0z','#d99a5b')+p('M0 54q12.500 -8 25 0t25 0t25 0t25 0V96H0z','#2dd4bf')+p('M4 92L10 72L22 64L32 74L38 92z','#fff',5)+p('M30 94L38 78L50 70L62 80L66 94z','#f1f5f9',5)+p('M66 92L72 78L82 74L92 82L95 92z','#fff',5)+l('M22 66L20 78L10 90M50 72L48 84L40 92M82 76L81 86',3,'#94a3b8')],
['c1b2c3d4-0003-4000-8000-000000000020','الجزائر','مقام الشهيد',p('M36 92C34 60 44 30 50 2C56 30 66 60 64 92C58 80 58 60 50 40C42 60 42 80 36 92z','#cbd5e1')+p('M10 92C28 76 42 46 48 6C46 50 36 78 28 92z','#f1f5f9')+p('M90 92C72 76 58 46 52 6C54 50 64 78 72 92z','#f1f5f9')+sh('M88 91C74 78 62 54 55 24C60 54 70 78 80 91z')+c(50,58,9,'#22c55e',4.5)+b(2,90,96,8,'#ef4444',3)],
['c1b2c3d4-0003-4000-8000-000000000017','الخرطوم','ملتقى النيلين',p('M4 12Q4 4 12 4H88Q96 4 96 12V88Q96 96 88 96H12Q4 96 4 88z','#4ade80')+p('M7 7H28Q32 34 50 46Q46 60 46 93H34Q32 62 28 52Q12 40 7 24z','#38bdf8',4.5)+p('M93 7H72Q68 34 50 46Q46 60 46 93H62Q64 62 72 52Q88 40 93 24z','#e8f0f5',4.5)+l('M17 18Q22 34 34 44M39 66v14',3.5,'#e0f7ff')+l('M83 18Q78 34 66 44M55 66v14',3.5,'#94a3b8')+b(10,66,10,16,'#fbbf24',2,4)+b(22,74,8,8,'#fff',2,4)+palm(79,88,.62)],
['6bf44f8e-93cd-4dd7-8118-404ede991704','الرياض','برج المملكة وبرج الفيصلية',b(4,64,16,26,'#fcd9a0')+p('M58 90L74 12L90 90z','#94a3b8')+sh('M76 26L87 88H78z')+c(74,34,7,'#fbbf24',4.5)+l('M66 58h16M63 72h22M74 12V2',4)+p('M18 90Q26 50 20 6Q34 12 48 6Q42 50 50 90z','#38bdf8')+p('M26 13Q34 16 42 13Q40 30 34 34Q28 30 26 13z','#12365f',4.5)+sh('M41 32Q40 60 46 87H38Q36 58 37 35z')+l('M28 46v36',4,'#e0f7ff')+l('M0 92H100',7)],
['ef712457-9473-4c1b-aada-5b2965898004','القاهرة','برج القاهرة والنيل',`<path d="M0 88q25 -10 50 0t50 0v8H0z" fill="#38bdf8" ${ST(5)}/><path d="M50 14V-2" ${ST(5)}/><path d="M37 88Q46 60 44 32h12Q54 60 63 88Z" fill="#f7e3b5" ${O}/><path d="M45 40l10 9M55 40l-10 9M45 52l11 10M55 52l-11 10M43 66l15 11M57 66l-15 11" ${ST(2.5)}/><path d="M43 34C32 32 26 24 25 13Q33 15 37 20Q38 10 44 6Q48 9 50 14Q52 9 56 6Q62 10 63 20Q67 15 75 13C74 24 68 32 57 34Z" fill="#fb7a1e" ${ST(5)}/><path d="M4 86V62h16v22zM80 84V54h16v32z" fill="#7dd3fc" ${ST(5)}/><path d="M12 69v6M88 62v6M88 73v5" ${ST(4)}/>`],
['691ce7f5-a562-4a79-84c6-ef0715f5061b','القدس','قبة الصخرة',p('M4 90V60H96V90z','#38bdf8')+b(0,52,100,10,'#fff')+p('M28 52V42h44v10z','#0ea5e9',5)+p('M26 42Q24 12 50 10Q76 12 74 42z','#fbbf24')+sh('M56 13Q73 20 71 39H61Q65 24 56 13z')+l('M35 34Q35 22 43 18',4,'#fff7dd')+cres(50,1,.8)+[14,32,68,86].map(x=>p(`M${x-5} 88V74q5 -8 10 0v14z`,'#fbbf24',4)).join('')+p('M41 90V74q9 -12 18 0v16z','#7c2d12',5)+l('M0 92H100',7)],
['32f03e69-0bd0-4e72-b675-644c13960a5e','الكعبة المشرفة','الكعبة',p('M12 26L54 14L92 24V80L52 94L12 82z','#1e293b')+`<path d="M12 26L54 14L92 24L52 38z" fill="#475569" ${ST(5)}/>`+p('M12 40L52 53L92 38V50L52 66L12 53z','#fbbf24',4.5)+l('M52 38V94',5)+p('M66 89V68L80 63V84z','#fbbf24',4)+l('M20 49l8 2.500M36 54l8 2.500M62 56l8 -3M78 50l8 -3',3)+l('M20 32v0M22 64v12M36 68v12',3.5,'#475569')],
['09f342e6-2fc9-4cbb-9304-79a0823fa121','المتحف المصري','متحف وقناع توت عنخ آمون',p('M4 90V44H96V90z','#fb8f7a')+b(0,36,100,10,'#fecdc3')+p('M22 38Q24 6 50 4Q76 6 78 38z','#fb8f7a')+sh('M60 9Q74 18 74 34H64Q68 20 60 9zM82 48h11v40H82z')+p('M32 88V48Q32 22 50 20Q68 22 68 48V88z','#fff7dd',5)+p('M36 82Q34 44 38 36Q50 24 62 36Q66 44 64 82H57V62H43V82z','#fbbf24',4)+l('M37 48h6M36 57h6M36 66h6M58 48h6M59 57h6M59 66h6',3.5,'#1d4fd1')+p('M42 40Q50 34 58 40V54Q50 66 42 54z','#fcd34d',3.5)+l('M45 46h2M53 46h2M47.500 54h5',3)+b(47,62,6,14,'#1d4fd1',2,3)+win([12,82],[56,70],8,9,'#7c2d12')+l('M0 92H100',7)],
['2e75f0ea-8230-4e43-87f0-edf225610450','المدينة المنورة','القبة الخضرا',p('M22 90V62H96V90z','#f7ecd2')+b(18,55,82,9,'#fff')+p('M40 55Q34 22 60 18Q86 22 80 55z','#16a34a')+sh('M66 21Q82 28 77 52H68Q72 32 66 21z')+l('M47 44Q47 32 54 28',4,'#bbf7d0')+cres(60,8,.85)+min(12,90,64,'#fff','#94a3b8',11)+p('M50 90V76q9 -12 18 0v14z','#7c2d12',5)+p('M30 88V78q5 -7 10 0v10zM78 88V78q5 -7 10 0v10z','#fbbf24',4)+l('M0 92H100',7)],
['d68acd61-9e66-4204-8e53-4f84157affef','باريس','قوس النصر',p('M10 90V20H90V90H66V62Q66 44 50 44T34 62V90z','#f3e3c3')+b(4,12,92,12,'#fff7e6')+sh('M78 27h9v61h-9z')+l('M12 36H88',4)+b(16,44,11,16,'#e0c896',2,4)+b(73,44,11,16,'#e0c896',2,4)+l('M50 12V-14',5)+p('M50 -14h10V2H50z','#1d4fd1',3.5)+p('M60 -14h8V2h-8z','#fff',3.5)+p('M68 -14h10V2H68z','#ef4444',3.5)+l('M0 92H100',7)],
['e10769b0-d4e3-40ea-8c47-28c3dccbceb4','برج إيفل','البرج الحديد',p('M46 4h8L58 34Q62 66 84 92H66Q62 74 50 74T34 92H16Q38 66 42 34z','#c98a4b')+sh('M52 6L56 34Q60 66 80 90H70Q56 62 52 6z')+b(36,34,28,7,'#e8b070',2,4.5)+b(28,58,44,8,'#e8b070',2,4.5)+l('M44 44l12 11M56 44l-12 11M46 16l8 12M54 16l-8 12',3)+l('M50 4V-8',5)+l('M6 94H94',7)],
['99ffe8b0-ea42-4643-8e2a-528f434cf859','برج خليفة','أعلى برج في الدنيا',b(4,66,14,24,'#94a3b8')+b(82,58,14,32,'#94a3b8')+l('M50 6V-14',6)+p('M22 92V64h8V46h7V28h6V10h5V2h4v8h5v18h6v18h7v18h8v28z','#bae6fd')+sh('M54 12h2v18h6v18h7v18h8v24H60z')+l('M37 48v40M50 14v74M63 48v40',3.5)+l('M30 66h7M63 66h7M43 30h14',3.5)+l('M0 94H100',7)],
['386d9eb2-a8f0-4454-ba61-85a0bc915223','برشلونة','بيت جاودي الملوّن',p('M12 92V56Q12 50 18 50H66Q72 50 72 56V92z','#f0d3a1')+p('M6 54Q8 30 24 34Q32 18 46 28Q62 22 78 54Q66 60 58 53T40 54T22 54T6 54z','#fb7a1e')+[[20,45,'#38bdf8'],[33,38,'#fde047'],[46,40,'#ec4899'],[57,44,'#4ade80'],[36,49,'#fff'],[67,49,'#38bdf8']].map(([x,y,f])=>c(x,y,4.5,f,3)).join('')+p('M74 92V22h16v70z','#fff',5)+[0,1,2,3,4,5,6].map(i=>`<path d="M${i%2?82:76} ${26+i*9}h6v9h-6z" fill="#38bdf8"/>`).join('')+p('M71 24Q82 -4 93 24z','#38bdf8',5)+l('M82 8V-2',4)+p('M34 92V74q8 -10 16 0v18z','#7c2d12',5)+c(24,70,5,'#7dd3fc',4)+c(60,70,5,'#7dd3fc',4)+l('M0 93H100',7)],
['c1b2c3d4-0003-4000-8000-000000000018','بغداد','قبة نصب الشهيد',p('M6 82Q-2 40 42 8Q50 44 40 82z','#14b8a6')+p('M60 82Q46 44 58 8Q102 40 94 82z','#2dd4bf')+sh('M70 20Q98 44 91 79H80Q88 46 70 20z')+l('M18 66Q16 46 30 30',4.5,'#ccfbf1')+l('M50 82V50',5)+p('M50 46h14v16H50z','#fff',4)+`<path d="M52 48h10v4H52z" fill="#ef4444"/><path d="M52 56h10v4H52z" fill="#0b1622"/>`+p('M0 82H100V94H0z','#e2e8f0')],
['c1b2c3d4-0003-4000-8000-000000000009','بيروت','صخرة الروشة',sun(80,14,10)+p('M14 84L18 44Q14 22 30 18Q48 10 66 20Q80 24 76 46L80 84H60Q62 60 48 58T36 84z','#d9a066')+sh('M62 21Q76 26 72 46L76 82H66Q66 50 56 44Q66 34 62 21z')+p('M18 30Q14 14 32 14Q48 4 64 14Q80 16 76 32Q66 26 58 30T38 28T18 30z','#22c55e',5)+l('M26 50v14M70 52v12',3.5)+p('M86 84L88 62Q94 56 98 64L100 84z','#d9a066',5)+sea(82,'#0ea5e9')],
['c1b2c3d4-0003-4000-8000-000000000019','تونس','بيت أبيض وباب أزرق',p('M8 92V36Q8 12 50 10T92 36V92z','#fff')+sh('M80 24Q89 30 89 38V89H80z')+p('M26 92V48Q26 26 50 24T74 48V92z','#fcd9a0',5)+p('M32 92V50Q32 32 50 31T68 50V92z','#1d6fe0',5)+l('M50 33V90',4)+[[40,46],[60,46],[39,58],[61,58],[39,70],[61,70],[39,82],[61,82]].map(([x,y])=>`<circle cx="${x}" cy="${y}" r="2.800" fill="#0b1622"/>`).join('')+c(45,64,2.5,'#fbbf24',3)+p('M10 92l2 -14h10l2 14z','#fb7a1e',4)+c(12,70,6,'#ec4899',4)+c(22,70,6,'#ec4899',4)+l('M0 93H100',7)],
['4982ca31-36fc-4f64-be20-ccc2693b897a','دبي','برج العرب',sun(20,20,11)+l('M38 6V84',7)+p('M38 8Q86 34 80 84H38z','#fff')+sh('M66 32Q82 54 77 82H68Q72 54 66 32z')+l('M38 26Q54 30 65 40M38 44Q58 46 72 54M38 62Q60 63 77 68',4,'#38bdf8')+l('M38 8Q86 34 80 84H38z',6)+p('M20 30h18v7H26z','#fbbf24',4)+p('M22 84h66v-6H22z','#fcd9a0',5)+sea(84,'#0ea5e9')],
['4d529b8b-2736-4a8c-911d-1f4679cd7bc8','روما','الكولوسيوم',p('M4 88V34Q14 26 30 23V14Q62 6 82 16Q96 22 96 38V88z','#f0c98d')+p('M30 23Q18 26 4 34V40Q50 26 96 40V34Q92 20 78 15Q56 8 30 14z','#e0ab62',5)+sh('M84 40Q93 42 93 44V86H84z')+l('M4 60Q50 48 96 60',4.5)+[12,28,44,60,76].map((x,i)=>{const y=[60,56,54,56,59][i];return p(`M${x} ${y-3}V${y-13}q5 -7 10 0v10z`,'#7c2d12',3.5)+p(`M${x} 87V${y+13}q5 -7 10 0V87z`,'#7c2d12',3.5)}).join('')+l('M0 91H100',7)],
['f37cdf98-8a3a-4377-9088-67dd66c82f53','سيدني','دار الأوبرا',p('M10 72Q14 40 40 28Q46 50 34 72z','#fff')+p('M28 72Q34 26 66 10Q74 44 56 72z','#f8fafc')+p('M52 72Q56 40 82 28Q90 50 76 72z','#fff')+sh('M80 31Q87 50 73 70H66Q80 52 80 31zM65 14Q71 42 54 70H48Q64 44 65 14z')+l('M38 70Q48 42 64 16',3.5)+l('M60 70Q66 48 80 33M18 70Q24 48 38 34',3.5)+p('M4 72H96L90 84H10z','#f3c58a')+sea(84,'#0ea5e9')],
['c1b2c3d4-0003-4000-8000-000000000008','صنعاء','بيوت طين بزخارف بيضا',p('M56 92V34H92V92z','#c98249')+p('M8 92V22H52V92z','#b0683a')+sh('M42 25h7v64h-7zM83 37h6v52h-6z')+l('M8 24l5.500 -7l5.500 7l5.500 -7l5.500 7l5.500 -7l5.500 7l5.500 -7l5.500 7',4.5,'#fff')+l('M56 36l6 -6l6 6l6 -6l6 6l6 -6l6 6',4.5,'#fff')+l('M11 46H49M11 68H49M59 58H89',4,'#fff')+[[16,40],[32,40],[16,62],[32,62]].map(([x,y])=>p(`M${x} ${y}v-6q5 -8 10 0v6z`,'#fde047',3.5)+l(`M${x-2} ${y-7}q7 -11 14 0`,3,'#fff')).join('')+[[63,52],[76,52]].map(([x,y])=>p(`M${x} ${y}v-5q4 -7 8 0v5z`,'#4ade80',3.5)).join('')+p('M24 92V80q6 -8 12 0v12z','#7c2d12',4)+p('M69 92V76q6 -8 12 0v16z','#7c2d12',4)+l('M0 93H100',7)],
['227f73c0-6cbe-44d7-a9ba-09a6647d3d86','طوكيو','برج طوكيو وورد الكرز',p('M46 6h8L58 36Q62 66 80 92H66Q60 74 50 74T34 92H20Q38 66 42 36z','#ef4444')+p('M43.500 22h13L58 34H42zM38 48h24L64 58H35z','#fff',4.5)+b(38,34,24,8,'#fff',2,4.5)+sh('M54 14L56 34Q60 66 77 90H69Q58 62 54 14z')+l('M50 6V-8',5)+l('M-10 30Q10 32 26 14M6 30L18 40',10)+l('M-10 30Q10 32 26 14M6 30L18 40',4,'#c98249')+[[2,24],[14,18],[26,14],[18,40],[8,38],[90,60],[88,20]].map(([x,y])=>c(x,y,6,'#f9a8d4',4)+`<circle cx="${x}" cy="${y}" r="1.800" fill="#ec4899"/>`).join('')+l('M8 94H92',7)],
['c1b2c3d4-0003-4000-8000-000000000010','عمان','بيوت على جبل وعمدان رومانية',p('M0 92Q10 44 34 38T100 60V92z','#d9a066')+[[8,72,18,18],[28,60,18,16],[30,76,20,16],[52,74,18,18],[72,70,20,20]].map(([x,y,w,h],i)=>b(x,y,w,h,['#fff','#fcedc4','#fff','#fcedc4','#fff'][i],2,4.5)+win([x+w/2-3],[y+6],6,6)).join('')+p('M52 62V22h9v40zM74 62V22h9v40z','#fff7e6',5)+b(48,14,17,9,'#f3d9a4',2,4.5)+b(70,14,17,9,'#f3d9a4',2,4.5)+b(46,4,43,10,'#fff7e6',2,5)+b(46,60,43,7,'#f3d9a4',2,4.5)+sun(16,18,11)+l('M0 94H100',7)],
['3c691cc0-3577-49de-99ec-7a0de8267e02','لندن','ساعة بيج بن',b(70,58,28,34,'#e0b877')+l('M70 58l4.500 -8l4.500 8l5 -8l5 8l4.500 -8l4.500 8',4.5)+p('M26 92V26H62V92z','#f0cf94')+p('M22 28V22H66V28z','#e0b877',5)+p('M28 22L44 -10L60 22z','#1f9d6b')+l('M44 -10V-16',4)+sh('M52 32h7v58h-7z')+c(44,42,13,'#fff',5)+l('M44 34v8l6 4',4)+l('M35 64v22M44 64v22M53 64v22',4)+win([76,87],[68,80],5,6)+l('M0 94H100',7)],
['2c76ac04-5247-4327-8c73-66c6fe21d69e','مدريد','استاد مدريد',l('M14 40V6M86 40V6',6)+b(4,0,20,11,'#fde047',2,4.5)+b(76,0,20,11,'#fde047',2,4.5)+p('M2 50Q2 26 50 26T98 50V68Q98 92 50 92T2 68z','#cbd5e1')+sh('M80 33Q95 38 95 50V68Q94 78 78 85z')+`<ellipse cx="50" cy="48" rx="38" ry="15" fill="#7c5cd6" ${ST(5)}/><ellipse cx="50" cy="50" rx="25" ry="8.500" fill="#22c55e" ${ST(4)}/>`+l('M50 42v16',3,'#fff')+l('M8 70L22 82M22 66L36 87M40 68L50 90M60 68L50 90M78 66L64 87M92 70L78 82',3.5)],
['b996e908-30c9-4446-9abe-a4646ae4c57d','مكة','برج الساعة والحرم',`<g transform="translate(5 11) scale(.9)">`+b(6,46,18,46,'#e8c078')+b(76,46,18,46,'#e8c078')+b(20,56,60,36,'#f3d9a4')+p('M34 60V24H66V60z','#f7e3b5')+p('M38 24L50 -2L62 24z','#16a34a',5)+cres(51,-9,.85)+c(50,42,12.500,'#fff',5)+l('M50 35v7l5 3',4,'#16a34a')+sh('M59 27h5v30h-5zM87 49h5v40h-5z')+win([11],[54,66,78],7,6)+win([81],[54,66,78],7,6)+p('M34 92V68H66V92z','#1e293b',5)+p('M34 73H66V80H34z','#fbbf24',3.5)+l('M0 94H100',7)+'</g>'],
['c1b2c3d4-0003-4000-8000-000000000014','ميلانو','عاصمة الموضة',p('M8 38h50l5 36q0 8 -8 8H11q-8 0 -8 -8z','#ec4899')+l('M20 40V28q0 -14 13 -14t13 14v12',13)+l('M20 40V28q0 -14 13 -14t13 14v12',4.5,'#f9a8d4')+sh('M48 41h7l5 33q0 5 -5 5h-6z')+p('M5 50H61L62 60H4z','#be185d',4)+c(33,56,6,'#fbbf24',4)+p('M52 92Q56 86 68 84Q80 78 88 46Q90 40 97 44Q100 60 95 70V94H90V76Q82 90 70 94H54q-3 0 -2 -2z','#ef4444',5.5)+sh('M88 60Q92 58 94 50Q96 60 92 70Q84 86 72 90Q84 78 88 60z')],
['09f8947a-c1a4-4b18-a881-50b9d1afc465','نيويورك','شعلة الحرية وناطحات سحاب',b(56,34,18,58,'#fbbf24')+b(76,50,20,42,'#fb923c')+p('M59 34L65 12L71 34z','#fcd34d',5)+l('M65 12V0',4)+win([60,66.500],[42,53,64,75],4,6)+win([81,88],[58,69,80],4,6)+p('M20 92L24 52H40L44 92z','#5eead4')+sh('M34 54h5l3 36h-7z')+p('M12 40H52L46 52H18z','#5eead4',5)+p('M18 40V34H46V40z','#2dd4bf',4.5)+p('M32 34Q14 26 24 10Q26 16 30 16Q28 2 38 -6Q38 4 44 10Q54 24 32 34z','#fbbf24',5)+p('M32 31Q24 26 31 16Q40 24 32 31z','#ef4444',3)+l('M0 94H100',7)],
)}
/* Daily products. */
add(
['4128b4b3-354e-487a-a04c-009c8cd6a2fd','شامبو','bottle, foam',`<path d="M30 34h26v10H30z" fill="#fff" ${ST(5)}/><path d="M34 34V20h20l-4 14z" fill="#fff" ${ST(5)}/><path d="M28 42h30c9 0 12 7 12 16v28c0 6-4 9-9 9H25c-6 0-9-3-9-9V58c0-9 3-16 12-16z" fill="#7c3aed" ${O}/><path d="M58 45c7 1 9 7 9 13v27c0 4-3 6-6 6h-5z" fill="${SH}"/><path d="M27 62q7 -9 13 0t13 0M27 76q7 -9 13 0t13 0" fill="none" stroke="#fde68a" stroke-width="6" stroke-linecap="round"/><g fill="#e0f7ff" ${ST(4)}><circle cx="66" cy="20" r="12"/><circle cx="84" cy="28" r="10"/><circle cx="78" cy="10" r="9"/></g><circle cx="92" cy="50" r="5" fill="#e0f7ff" ${ST(3)}/>`],
);
{
let aN=0;
const aR=(x,y,w,h,r)=>`M${x+r} ${y}H${x+w-r}Q${x+w} ${y} ${x+w} ${y+r}V${y+h-r}Q${x+w} ${y+h} ${x+w-r} ${y+h}H${x+r}Q${x} ${y+h} ${x} ${y+h-r}V${y+r}Q${x} ${y} ${x+r} ${y}Z`;
const aP=(d,f,w)=>`<path d="${d}" fill="${f}" ${w?ST(w):O}/>`;
const aU=(ds,f)=>ds.map(d=>`<path d="${d}" fill="${K}" stroke="${K}" stroke-width="11" stroke-linejoin="round"/>`).join('')+ds.map(d=>`<path d="${d}" fill="${f}"/>`).join('');
const aS=(d,x0)=>{const id='a'+aN++;return `<clipPath id="${id}"><path d="${d}"/></clipPath><path d="M${x0} -10Q${x0+5} 50 ${x0} 110H120V-10Z" fill="${SH}" clip-path="url(#${id})"/>`};
const aH=d=>`<path d="${d}" fill="none" stroke="${HI}" stroke-width="4" stroke-linecap="round"/>`;
const aDr=(x,y,s,c,w=4)=>`<path transform="translate(${x} ${y}) scale(${s})" d="M0 -10Q8 2 8 6A8 8 0 0 1 -8 6Q-8 2 0 -10Z" fill="${c}" ${ST(w/s)}/>`;
const aStar=(x,y,s,c)=>`<path transform="translate(${x} ${y}) scale(${s})" d="M0 -12Q2 -2 12 0Q2 2 0 12Q-2 2 -12 0Q-2 -2 0 -12Z" fill="${c}" ${ST(3.5/s)}/>`;
const aFlame=(x,y,s)=>`<g transform="translate(${x} ${y}) scale(${s})"><path d="M0 -16Q15 2 0 16Q-15 2 0 -16Z" fill="#fb923c" ${ST(4.5/s)}/><path d="M0 -2Q7 6 0 13Q-7 6 0 -2Z" fill="#fde047"/></g>`;
const aBub=(x,y,r)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="#e0f7ff" ${ST(4)}/>`;
const aCloud=cs=>cs.map(([x,y,r])=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${K}" stroke="${K}" stroke-width="11"/>`).join('')+cs.map(([x,y,r])=>`<circle cx="${x}" cy="${y}" r="${r}" fill="#fff"/>`).join('');

/* sponge */
const spA=aR(8,52,84,36,11),spB=aR(8,22,84,42,11);
const sponge=aP(spA,'#22c55e')+aP(spB,'#fde047')+
[[24,38,5,4],[46,50,6,4.5],[66,36,4.5,3.5],[78,52,5,4],[34,56,3.5,3]].map(([x,y,a,b])=>`<ellipse cx="${x}" cy="${y}" rx="${a}" ry="${b}" fill="#eab308" ${ST(3)}/>`).join('')+
`<path d="M20 76h0M38 79h0M56 75h0M74 78h0M84 72h0" stroke="#15803d" stroke-width="5" stroke-linecap="round"/>`+
aS(spA+spB,76)+aH('M18 34H38')+aBub(66,14,11)+aBub(84,10,6)+aBub(30,12,7);

/* battery */
const batD=aR(26,18,48,74,10);
const battery=aP(aR(40,4,20,18,5),'#cbd5e1')+aP(batD,'#22c55e')+`<path d="M26 38H74" fill="none" ${ST(4.5)}/>`+aS(batD,62)+
aP('M58 42L40 64H50L45 86L64 58H54Z','#fde047',4.5)+aH('M34 48V84');

/* thermos */
const thB=aR(26,36,48,58,11),thL=aR(28,20,44,20,7);
const thermos=ln('M40 17Q33 12 40 7Q46 2 40 -3','#fff',4)+ln('M60 17Q53 12 60 7Q66 2 60 -3','#fff',4)+
ln('M74 48Q92 48 90 64Q88 80 74 78','#1e3a8a',6)+aP(thB,'#60a5fa')+`<path d="M26 60H74V70H26Z" fill="#cbd5e1" ${ST(4)}/>`+aP(thL,'#ef4444')+aS(thB+thL,62)+aH('M34 46V54');

/* bucket */
const bkD='M14 38H86L77 90Q76 94 71 94H29Q24 94 23 90Z';
const bucket=ln('M17 38Q50 -6 83 38','#94a3b8',5)+aP(bkD,'#fb923c')+aS(bkD,70)+
`<ellipse cx="50" cy="38" rx="36" ry="9" fill="#9a3412" ${O}/><ellipse cx="50" cy="38" rx="29" ry="5.500" fill="#38bdf8" ${ST(3.5)}/>`+aDr(40,27,.8,'#38bdf8',4.5)+aDr(60,26,.9,'#38bdf8',4.5)+aH('M24 58L28 82');

/* suitcase */
const scD=aR(12,28,76,58,12);
const suitcase=`<circle cx="28" cy="92" r="6" fill="#475569" ${ST(4)}/><circle cx="72" cy="92" r="6" fill="#475569" ${ST(4)}/>`+ln('M36 30V18Q36 10 44 10H56Q64 10 64 18V30','#94a3b8',5)+
aP(scD,'#0d9488')+aP(aR(26,28,10,58,0),'#0f766e',4)+aP(aR(64,28,10,58,0),'#0f766e',4)+aS(scD,76)+aP(aR(42,40,16,12,3),gold,4)+aH('M19 44V70');

/* water bottle */
const wbD='M43 16H57V24Q75 32 75 50V86Q75 94 67 94H33Q25 94 25 86V50Q25 32 43 24Z';
const wbId='a'+aN++;
const bottle=aP(wbD,'#dff4ff')+`<clipPath id="${wbId}"><path d="${wbD}"/></clipPath><g clip-path="url(#${wbId})"><path d="M20 48Q30 42 40 48T60 48T80 48V100H20Z" fill="#38bdf8" ${ST(3.5)}/><path d="M20 66Q50 76 80 66M20 80Q50 90 80 80" fill="none" ${ST(3.5)}/></g>`+
`<path d="${wbD}" fill="none" ${O}/>`+aS(wbD,62)+aP(aR(40,3,20,14,3),'#2563eb')+`<path d="M41 22H59" ${ST(4)}/>`+aH('M33 54V80');

/* dish soap */
const dsD='M6 46Q6 30 24 30Q42 30 42 46V88Q42 94 36 94H12Q6 94 6 88Z';
const dish=aP(aR(20,18,10,16,2),'#9ca3af',4)+aP(aR(12,6,34,13,5),'#e5e7eb',4)+aP(dsD,'#a3e635')+aS(dsD,30)+aP(aR(11,54,26,26,7),'#fff',4)+aDr(24,67,1.1,'#38bdf8',3.5)+aH('M12 44V50')+
`<circle cx="72" cy="64" r="28" fill="#f8fafc" ${O}/><circle cx="72" cy="64" r="17" fill="#dbeafe" ${ST(3.5)}/>`+aStar(88,28,1.1,gold)+aStar(56,32,.6,gold);

/* step ladder */
const lx=y=>36-12*(y-8)/86;
const ladder=[26,46,66,86].map(y=>ln(`M${lx(y)} ${y}H${100-lx(y)}`,steel,7)).join('')+
ln('M24 94L36 8',gold,10)+ln('M76 94L64 8',gold,10)+`<path d="M77.500 92L66 10" fill="none" stroke="${SH}" stroke-width="4.500"/>`+
aP(aR(26,2,48,12,6),'#f97316')+aP(aR(14,90,20,8,3),'#475569',4.5)+aP(aR(66,90,20,8,3),'#475569',4.5);

/* phone charger */
const phD=aR(58,6,36,72,9);
const charger=ln('M38 46C52 46 42 94 76 92V84','#fff',5)+aP(aR(0,34,14,8,2),'#cbd5e1',4)+aP(aR(0,50,14,8,2),'#cbd5e1',4)+aP(aR(8,28,32,36,7),'#fff')+
aP(aR(70,74,12,14,3),'#cbd5e1',4)+aP(phD,'#6366f1')+aS(phD,82)+aP(aR(64,14,24,52,3),'#e0e7ff',3.5)+aP('M79 22L69 42H75L72 58L85 38H78Z','#22c55e',3.5);

/* tape */
const rollD='M8 38a32 32 0 1 0 64 0a32 32 0 1 0 -64 0Z';
const tape=aP('M6 94V68Q6 60 14 60H48L90 78Q96 81 96 87V94Z','#14b8a6')+aP('M48 47L96 66L93 78L48 59Z','#fde68a',5)+
`<path d="M95 66L99 70L94 72L99 75L93 78Z" fill="${steel}" ${ST(3)}/>`+aP(rollD,'#fcd34d')+aS(rollD,56)+`<circle cx="40" cy="38" r="22" fill="none" ${ST(3)}/><circle cx="40" cy="38" r="12" fill="${paper}" ${ST(4)}/>`+aH('M20 24Q24 17 32 13');

/* candle in glass jar */
const jarD='M24 44H76V84Q76 94 66 94H34Q24 94 24 84Z';
const candle=aP(jarD,'#bfe6fb')+aP(aR(31,54,38,34,4),paper,4)+aP(aR(20,36,60,12,6),'#bfe6fb')+aS(jarD,64)+`<path d="M50 54V30" ${ST(4.5)}/>`+
`<path d="M50 3Q65 19 50 33Q35 19 50 3Z" fill="#fb923c" ${O}/><path d="M50 16Q57 24 50 30Q43 24 50 16Z" fill="#fde047"/>`+aH('M31 62V84');

/* soap bar */
const sbD=aR(6,46,84,40,16);
const soap=aP(sbD,'#f472b6')+aS(sbD,70)+`<path d="${aR(22,57,52,18,8)}" fill="#fbcfe8" ${ST(3.5)}/>`+aH('M16 54H30')+aBub(24,34,11)+aBub(52,22,15)+aBub(82,38,11)+aBub(90,14,6)+aBub(10,18,5);

/* hand soap pump */
const hsD=aR(30,40,56,54,14);
const hsp=aP(aR(50,32,16,12,3),'#cbd5e1',4)+aP(aR(54,20,8,14,2),'#9ca3af',4)+aP(hsD,'#a78bfa')+aS(hsD,70)+aU([aR(14,9,38,9,4.500),aR(44,6,26,16,5)],'#e5e7eb')+
aP(aR(40,56,36,24,8),'#fff',4)+aDr(58,68,.9,'#7c3aed',3.5)+aDr(20,32,.95,'#38bdf8')+aH('M37 50V84');

/* fire extinguisher */
const feD=aR(30,32,40,62,14);
const extinguisher=ln('M42 28Q6 22 10 62','#1f2937',6)+aP(aR(3,58,14,16,4),'#64748b',4.5)+aP(aR(41,22,18,14,3),'#475569',4.5)+aP(feD,'#ef4444')+aS(feD,60)+
aP(aR(35,12,30,12,4),'#334155',4.5)+aP(aR(22,3,54,9,4.500),'#cbd5e1',4.5)+aP(aR(36,52,28,26,6),'#fff',4)+aFlame(50,65,.62)+aH('M34 42V48');

/* wet wipes */
const wpD='M10 58Q10 50 20 50H80Q90 50 90 58V84Q90 94 80 94H20Q10 94 10 84Z';
const wipes=`<path d="M34 50V26Q32 12 42 14Q48 4 56 12Q66 6 68 20Q72 30 66 38V50Z" fill="#fff" ${O}/><path d="M50 16Q52 28 48 46" fill="none" ${ST(3)}/>`+
aP(wpD,'#22d3ee')+aS(wpD,76)+aP(aR(32,46,36,10,5),'#fff',5)+aP(aR(24,62,52,24,10),'#fff',4)+aDr(50,74,1,'#38bdf8',3.5)+aDr(16,30,1,'#38bdf8')+aDr(86,26,.9,'#38bdf8')+aDr(88,8,.6,'#38bdf8');
/* food box */
const fbD='M12 40H88L82 86Q81 94 72 94H28Q19 94 18 86Z',fbL=aR(8,22,84,22,9);
const fbId='a'+aN++;
const foodbox=aP(fbD,'#dff6ff')+`<clipPath id="${fbId}"><path d="${fbD}"/></clipPath><g clip-path="url(#${fbId})"><circle cx="34" cy="72" r="14" fill="#ef4444" ${ST(4)}/><circle cx="60" cy="76" r="13" fill="#fb923c" ${ST(4)}/><circle cx="48" cy="58" r="11" fill="#22c55e" ${ST(4)}/></g><path d="${fbD}" fill="none" ${O}/>`+
aP(aR(3,28,10,16,4),'#6d28d9',4.5)+aP(aR(87,28,10,16,4),'#6d28d9',4.5)+aP(fbL,'#8b5cf6')+aS(fbD+fbL,74)+aH('M22 30H44');

/* matchbox */
const slD=aR(2,50,54,42,7);
const matchbox=[60,72,84].map(x=>ln(`M${x} 64V40`,'#fde68a',5)).join('')+
[60,72].map(x=>`<circle cx="${x}" cy="36" r="6.500" fill="#ef4444" ${ST(4)}/>`).join('')+`<circle cx="84" cy="36" r="6.500" fill="#7f1d1d" ${ST(4)}/>`+aFlame(84,14,.95)+
aP(aR(34,60,62,32,6),'#d9a35f')+`<path d="M38 68H92" ${ST(3.5)}/>`+aP(slD,'#ef4444')+aS(slD,42)+
aP('M2 74H56V85Q56 92 49 92H9Q2 92 2 85Z','#7c2d12',4)+`<path d="M12 83h0M24 86h0M36 82h0M46 86h0" stroke="#fde68a" stroke-width="3.500" stroke-linecap="round"/>`;

/* face wash */
const fwD='M19 30H31L42 46V86H8V46Z';
const facewash=aP(aR(18,20,14,12,3),'#fff',4.5)+aP(fwD,'#fb7185')+aS(fwD,30)+`<path d="M9 60Q25 54 41 60V70Q25 64 9 70Z" fill="#fff" ${ST(3.5)}/>`+aP(aR(5,84,40,10,3),'#fb7185',4.5)+`<path d="M13 89H37" ${ST(3)}/>`+
aCloud([[13,15,8],[25,9,10],[37,15,8],[25,19,8]])+`<circle cx="9" cy="3" r="3" fill="#fff" ${ST(3)}/><circle cx="43" cy="5" r="3.500" fill="#fff" ${ST(3)}/>`+
aP(aR(68,58,12,34,6),gold)+`<circle cx="74" cy="40" r="22" fill="${gold}" ${O}/><circle cx="74" cy="40" r="15" fill="#bae6fd" ${ST(3.5)}/>`+aH('M64 36Q67 29 74 27');

/* toothbrush */
const tbH=aR(4,38,60,24,12);
const tooth=`<g transform="rotate(-32 50 50)">`+aU([tbH,aR(56,45,16,10,3),aR(66,38,32,24,12)],'#fb923c')+`<clipPath id="a${aN}"><path d="${tbH}"/></clipPath><rect x="0" y="52" width="100" height="12" fill="${SH}" clip-path="url(#a${aN++})"/>`+
`<path d="M18 50h0M27 50h0M36 50h0" stroke="${K}" stroke-width="4.500" stroke-linecap="round"/>`+aH('M16 44H42')+
[0,1,2,3].map(i=>`<rect x="${68+7.500*i}" y="22" width="7.500" height="22" rx="2.500" fill="${i%2?'#38bdf8':'#fff'}" ${ST(3.5)}/>`).join('')+ln('M68 21Q76 9 84 21T98 21','#fff',7)+`<path d="M70 20Q76 13 84 21T97 20" fill="none" stroke="#34d399" stroke-width="3" stroke-linecap="round"/></g>`;
/* kitchen cloth */
const clD='M18 18Q50 10 82 18L86 88Q68 96 50 88T14 88Z';
const clId='a'+aN++;
const cloth=aP(aR(43,8,14,20,6),'#ef4444',4.5)+`<clipPath id="${clId}"><path d="${clD}"/></clipPath><path d="${clD}" fill="#fff"/><g clip-path="url(#${clId})">`+
[20,36,52,68,84].map(x=>`<path d="M${x} 0h8v100h-8z" fill="#fca5a5"/>`).join('')+[22,38,54,70,86].map(y=>`<path d="M0 ${y}h100v8H0z" fill="#fca5a5"/>`).join('')+
[20,36,52,68,84].map(x=>[22,38,54,70,86].map(y=>`<path d="M${x} ${y}h8v8h-8z" fill="#ef4444"/>`).join('')).join('')+`</g><path d="${clD}" fill="none" ${O}/>`+aS(clD,72)+
ln('M50 18V4Q50 -4 58 -2','#cbd5e1',4);

/* rubber gloves */
const aGlove=(sh)=>{const ls=[['M12 44V20',10],['M25 44V12',10],['M38 44V18',10],['M51 44V30',10],['M13 62L2 44',10]],palm='M7 40H56V66Q56 76 50 80H13Q7 76 7 66Z',cuff='M10 78H53L59 96H4Z';
return ls.map(([d,w])=>`<path d="${d}" fill="none" stroke="${K}" stroke-width="${w+11}" stroke-linecap="round"/>`).join('')+`<path d="${palm}" fill="${K}" stroke="${K}" stroke-width="11" stroke-linejoin="round"/><path d="${cuff}" fill="${K}" stroke="${K}" stroke-width="11" stroke-linejoin="round"/>`+
ls.map(([d,w])=>`<path d="${d}" fill="none" stroke="#fde047" stroke-width="${w}" stroke-linecap="round"/>`).join('')+`<path d="${palm}" fill="#fde047"/><path d="${cuff}" fill="#fde047"/>`+
`<path d="M18.500 44V28M31.500 44V24M44.500 44V28" fill="none" ${ST(3)}/>`+`<path d="M5.500 85H57.500L58.500 92H4.500Z" fill="#f472b6" ${ST(3.5)}/>`+(sh?`<path d="M7 40H17V80H13Q7 76 7 66Z" fill="${SH}"/>`:'');};
const gloves=`<g transform="translate(7 12) rotate(-5) scale(.76)">${aGlove(0)}</g><g transform="translate(93 14) rotate(5) scale(-.76 .76)">${aGlove(1)}</g>`;

/* pencil */
const pencil=`<g transform="rotate(145 50 50)">`+aP(aR(2,38,16,24,8),'#f472b6')+aP('M16 38H28V62H16Z','#cbd5e1')+`<path d="M20 42V58M24 42V58" ${ST(3)}/>`+aP('M28 38H72V62H28Z','#3b82f6')+`<path d="M30 41H70V48H30Z" fill="${SH}"/>`+`<path d="M28 50H72" ${ST(3)}/>`+aH('M34 56H62')+
aP('M72 38L98 50L72 62Z','#f3d9a4')+`<path d="M91 46.800L98 50L91 53.200Z" fill="${K}"/></g>`;

add(
['8f67d55c-7fc3-4ff2-ab2d-8d4485025167','إسفنجة','kitchen sponge, yellow with green side, foam',sponge],
['836ad62a-2049-4813-a104-f3b2d9228eae','بطارية','battery with a bolt',battery],
['d1b2c3d4-0004-4000-8000-000000000010','ترمس','thermos flask with its cup lid, steam',thermos],
['8600cb27-9ee5-47ca-8e06-4dc271dd1609','جردل','bucket with handle, water',bucket],
['d1b2c3d4-0004-4000-8000-000000000018','حقيبة','travel suitcase',suitcase],
['77b0a718-15c0-459d-8467-296574df0cb7','زجاجة ماء','water bottle',bottle],
['e602f373-e662-4e06-a79a-1c4f81f5edb4','سائل غسيل أطباق','dish soap: squeeze bottle beside a clean plate with a sparkle',dish],
['d1b2c3d4-0004-4000-8000-000000000016','سلم','step ladder',ladder],
['bccf23dd-73a6-4f8d-aa2a-283faf3341d2','شاحن موبايل','phone charger: plug, cable, phone',charger],
['d1b2c3d4-0004-4000-8000-000000000001','شريط لاصق','roll of sticky tape on a dispenser',tape],
['d1b2c3d4-0004-4000-8000-000000000007','شمعة','candle in a glass jar',candle],
['75c3116d-fc0a-468c-945f-617718dbc679','صابون','soap bar with bubbles',soap],
['048d8c1a-d4c8-4ac6-a435-360254afa0c2','صابون سائل لليد','hand soap pump bottle with a drop',hsp],
['d1b2c3d4-0004-4000-8000-000000000014','طفاية حريق','fire extinguisher',extinguisher],
['39439c92-2108-43b7-a928-7ecfd660e571','عبوة مناديل مبللة','flat pack of wet wipes, one wipe coming out, drops',wipes],
['e0083098-ea48-43fc-8626-05f2070d6f5c','علبة حفظ طعام','clear food box with coloured lid and food inside',foodbox],
['d1b2c3d4-0004-4000-8000-000000000006','علبة كبريت','open matchbox, one lit match',matchbox],
['dc43c2c3-7b69-4240-be28-36ef5139bb13','غسول وجه','face wash tube with foam and a small round mirror',facewash],
['33420596-79bb-47d2-9680-7292b03ef0f5','فرشاة أسنان','toothbrush with paste',tooth],
['f32906f6-ff14-4e1a-a394-697283e5ef23','فوطة مطبخ','checked kitchen cloth on a hook',cloth],
['c8512ce1-e1bd-4a1d-8d39-0936c0968eea','قفازات تنظيف','pair of rubber cleaning gloves',gloves],
['d1b2c3d4-0004-4000-8000-000000000003','قلم رصاص','pencil',pencil]
)
}
{
const flower=(x,y,R,c,cc='#fde047')=>`<g>${[0,72,144,216,288].map(a=>`<circle cx="${(x+R*.55*Math.sin(a*Math.PI/180)).toFixed(1)}" cy="${(y-R*.55*Math.cos(a*Math.PI/180)).toFixed(1)}" r="${(R*.45).toFixed(1)}" fill="${c}" ${ST(3.5)}/>`).join('')}<circle cx="${x}" cy="${y}" r="${(R*.3).toFixed(1)}" fill="${cc}" ${ST(3)}/></g>`;
const star=(x,y,r,c='#fff')=>`<path d="M${x} ${y-r}Q${x+r*.2} ${y-r*.2} ${x+r} ${y}Q${x+r*.2} ${y+r*.2} ${x} ${y+r}Q${x-r*.2} ${y+r*.2} ${x-r} ${y}Q${x-r*.2} ${y-r*.2} ${x} ${y-r}Z" fill="${c}" ${ST(3)}/>`;
const puff=(x,y,r)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="#fff" ${ST(4)}/>`;
add(
['dd08439f-bed4-4c4c-87cb-5b60f81cab1d','كريم حلاقة','shaving cream can with foam and a razor',`
<g transform="translate(-4.5 0) scale(1.15 1)"><path d="M12 40Q12 34 18 34H42Q48 34 48 40V88Q48 94 42 94H18Q12 94 12 88Z" fill="#3b82f6" ${O}/>
<path d="M12 62H48V76H12Z" fill="#fff" ${ST(4)}/>
<path d="M40 36Q48 36 48 42V88Q48 94 42 94H36Q42 90 42 84Z" fill="${SH}"/>
<rect x="24" y="26" width="12" height="10" rx="3" fill="#94a3b8" ${ST(5)}/>
<path d="M10 28Q2 18 14 13Q18 3 30 7Q42 1 48 13Q58 18 50 28Z" fill="#fff" ${O}/>
</g>
<rect x="70" y="46" width="12" height="46" rx="6" fill="#22c55e" ${O}/>
<rect x="74" y="34" width="8" height="14" fill="#94a3b8" ${ST(5)}/>
<path d="M58 30Q58 24 64 24H88Q94 24 94 30V38Q94 42 88 42H64Q58 42 58 38Z" fill="#cbd5e1" ${O}/>
<path d="M77 48H82V88Q82 92 77 92Z" fill="${SH}"/>
<path d="M64 22Q60 12 70 12Q74 5 82 11Q92 11 88 22Z" fill="#fff" ${ST(5)}/>
`],
['cedd3c1d-1f0a-4645-8e19-b22b42fe6335','كريم مرطب','open round cream jar with a swirl',`
<path d="M12 52V78Q12 92 28 92H72Q88 92 88 78V52Z" fill="#f472b6" ${O}/>
<path d="M72 56H88V78Q88 92 72 92Q80 84 80 70Z" fill="${SH}"/>
<ellipse cx="50" cy="52" rx="38" ry="11" fill="#fce7f3" ${O}/>
<ellipse cx="50" cy="48" rx="28" ry="8" fill="#fff" ${ST(5)}/>
<path d="M26 46Q26 36 50 36T74 46Q74 54 50 54T26 46Z" fill="#fff" ${ST(5)}/>
<path d="M34 36Q34 27 50 27T66 36Q66 43 50 43T34 36Z" fill="#fff" ${ST(5)}/>
<path d="M41 27Q41 20 50 20T59 27Q59 33 50 33T41 27Z" fill="#fff" ${ST(5)}/>
<path d="M46 20Q48 10 54 8Q54 16 56 21Z" fill="#fff" ${ST(5)}/>
<path d="M60 38Q70 40 72 46Q68 50 62 50Z" fill="${SH}"/>
<path d="M22 66V78" stroke="${HI}" stroke-width="5" stroke-linecap="round"/>
`],
['d1b2c3d4-0004-4000-8000-000000000005','كيس تسوق','paper shopping bag with things showing',`
<path d="M36 40Q36 10 50 10T64 40" fill="none" ${ST(15)}/><path d="M36 40Q36 10 50 10T64 40" fill="none" stroke="#fde68a" stroke-width="5" stroke-linecap="round"/>
<g transform="rotate(-20 26 40)"><rect x="17" y="2" width="18" height="46" rx="9" fill="#e8b266" ${O}/><path d="M20 14L32 20M20 26L32 32" ${ST(4)}/></g>
<path d="M66 40Q56 20 66 8Q72 18 76 10Q90 20 86 40Z" fill="#22c55e" ${O}/>
<path d="M76 20V36" ${ST(3.5)}/>
<path d="M10 36H90V92H10Z" fill="#d9a05b" ${O}/>
<path d="M72 39H87V89H72Z" fill="${SH}"/>
<path d="M10 36L22 48H78L90 36" fill="none" ${ST(4)} opacity=".5"/>
<circle cx="38" cy="66" r="11" fill="#ef4444" ${ST(5)}/>
<path d="M30 62Q31 58 35 57" stroke="${HI}" stroke-width="4" fill="none" stroke-linecap="round"/>
`],
['5241aac3-f384-4355-b439-6a416e21f8aa','كيس قمامة','tied black rubbish bag',`
<path d="M42 26L32 6Q43 12 50 20Q57 12 68 6L58 26Z" fill="#374151" ${O}/>
<path d="M42 28Q8 36 8 66Q8 92 34 92H66Q92 92 92 66Q92 36 58 28Z" fill="#374151" ${O}/>
<path d="M68 32Q90 42 88 68Q86 86 70 90Q80 70 74 48Z" fill="${SH}"/>
<rect x="38" y="24" width="24" height="9" rx="4.500" fill="#f5b83d" ${ST(5)}/>
<path d="M26 56Q32 70 28 82M44 62Q48 74 44 86M58 56Q62 66 58 76" fill="none" stroke="#0b1622" stroke-width="3.500" stroke-linecap="round" opacity=".5"/>
<path d="M20 52Q22 46 28 42" stroke="${HI}" stroke-width="5" fill="none" stroke-linecap="round"/>
`],
['ae42e8fc-9ebe-4428-909b-4d741bb564f1','لمبة','light bulb, lit',`
<g stroke-linecap="round">${[[0,1],[180,1],[38,1],[142,1],[-38,1],[-142,1]].map(([a])=>{const r=a*Math.PI/180,x1=50+39*Math.cos(r),y1=34-39*Math.sin(r),x2=50+48*Math.cos(r),y2=34-48*Math.sin(r);return `<path d="M${x1.toFixed(1)} ${y1.toFixed(1)}L${x2.toFixed(1)} ${y2.toFixed(1)}" ${ST(10)}/><path d="M${x1.toFixed(1)} ${y1.toFixed(1)}L${x2.toFixed(1)} ${y2.toFixed(1)}" stroke="#fbbf24" stroke-width="4" stroke-linecap="round"/>`}).join('')}</g>
<path d="M50 8C26 8 16 28 24 46C29 56 36 58 36 68H64C64 58 71 56 76 46C84 28 74 8 50 8Z" fill="#fde047" ${O}/>
<path d="M68 14C80 22 78 40 70 52C66 58 62 60 62 66H64C64 58 71 56 76 46C84 28 78 16 68 14Z" fill="${SH}"/>
<path d="M42 68V54L46 46L50 54L54 46L58 54V68" fill="none" stroke="#f97316" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M30 24Q34 16 42 14" stroke="#fff" stroke-width="5" fill="none" stroke-linecap="round" opacity=".7"/>
<rect x="34" y="66" width="32" height="10" rx="3" fill="#94a3b8" ${ST(5)}/>
<rect x="36" y="76" width="28" height="10" rx="3" fill="#94a3b8" ${ST(5)}/>
<path d="M60 68H66V86H60Z" fill="${SH}"/>
<path d="M40 86H60Q58 95 50 95T40 86Z" fill="#475569" ${ST(5)}/>
`],
['d1b2c3d4-0004-4000-8000-000000000017','مروحة','electric desk fan',`
<path d="M44 70H56V86H44Z" fill="#94a3b8" ${ST(5)}/>
<path d="M22 94Q22 82 36 82H64Q78 82 78 94Z" fill="#0ea5e9" ${O}/>
<circle cx="50" cy="38" r="33" fill="#e0f2fe" ${O}/>
<path d="M70 10A33 33 0 0 1 70 66C80 48 80 28 70 10Z" fill="${SH}"/>
<circle cx="50" cy="38" r="25" fill="none" stroke="#0b1622" stroke-width="3"/>
${[0,90,180,270].map(a=>`<path d="M50 38C42 26 44 12 54 13C61 15 59 29 50 38Z" fill="#fb923c" ${ST(4.5)} transform="rotate(${a} 50 38)"/>`).join('')}
<circle cx="50" cy="38" r="7" fill="#fde047" ${ST(4.5)}/>
<path d="M24 24Q28 16 36 12" stroke="${HI}" stroke-width="4.500" fill="none" stroke-linecap="round"/>
`],
['e57504be-bb14-4ed3-bee5-bcb05de846d7','مزيل عرق','roll-on deodorant with its ball and cap beside',`
<circle cx="32" cy="18" r="12" fill="#e2e8f0" ${O}/>
<path d="M26 12Q28 9 32 9" stroke="#fff" stroke-width="4" fill="none" stroke-linecap="round"/>
<path d="M10 54Q10 40 24 38H42Q56 40 56 54V82Q56 92 46 92H20Q10 92 10 82Z" fill="#2dd4bf" ${O}/>
<path d="M44 40Q56 42 56 54V82Q56 92 46 92Q50 80 50 62Z" fill="${SH}"/>
<rect x="21" y="28" width="24" height="12" rx="4" fill="#fff" ${ST(5)}/>
<path d="M33 52Q41 62 33 70Q25 62 33 52Z" fill="#fff" ${ST(4.500)}/>
<path d="M68 52Q68 44 79 44T90 52V88Q90 94 84 94H74Q68 94 68 88Z" fill="#f1f5f9" ${O}/>
<path d="M82 46Q90 46 90 54V88Q90 94 84 94Q86 80 86 62Z" fill="${SH}"/>
<path d="M68 62H90M68 72H90M68 82H90" ${ST(3.500)}/>
`],
['50a0ddf9-c9e2-4aea-831a-f5f6a366aedd','مسحوق غسيل','box of washing powder with a scoop',`
<path d="M14 36L20 14H58L64 36Z" fill="#fca5a5" ${O}/>
<path d="M12 36Q14 22 38 22Q60 22 64 36Z" fill="#fff" ${ST(5)}/>
<path d="M8 36H68V92H8Z" fill="#ef4444" ${O}/>
<path d="M56 38H65V89H56Z" fill="${SH}"/>
<circle cx="26" cy="54" r="8" fill="#fff" ${ST(4)}/><circle cx="46" cy="66" r="6" fill="#fff" ${ST(4)}/><circle cx="28" cy="76" r="5" fill="#fff" ${ST(4)}/>
<path d="M18 46Q20 42 24 41" stroke="${HI}" stroke-width="0" fill="none"/>
${ln('M92 62Q106 62 100 46','#fb923c',5,8)}
<path d="M62 62H94Q94 92 78 92Q62 92 62 62Z" fill="#fde047" ${O}/>
<path d="M64 62Q66 50 78 50Q90 50 92 62Z" fill="#fff" ${ST(4.500)}/>
<path d="M86 64H92Q92 86 80 90Q86 80 86 64Z" fill="${SH}"/>
`],
['a573e155-7660-4ba9-a1bb-19815ecfc243','مشبك غسيل','clothes peg on a line',`
<path d="M22 52H78V80Q70 88 62 80Q54 88 46 80Q38 88 30 80Q26 84 22 80Z" fill="#fde68a" ${O}/>
<path d="M68 54H76V78Q72 82 68 78Z" fill="${SH}"/>
${ln('M-2 52H102','#cbd5e1',4,8)}
<path d="M33 8H49V72H39L35 38Z" fill="#e0a050" ${O}/>
<path d="M67 8H51V72H61L65 38Z" fill="#e0a050" ${O}/>
<path d="M51 12H65V70H61L56 40Z" fill="${SH}"/>
<circle cx="50" cy="30" r="8" fill="#94a3b8" ${ST(5)}/>
<path d="M39 14V26" stroke="${HI}" stroke-width="4" stroke-linecap="round"/>
`],['652cee19-c66c-454c-8572-06c989ee4b65','مطهر','disinfectant spray bottle with a green shield',`
<path d="M28 30H48V44H28Z" fill="#e2e8f0" ${ST(5)}/>
<path d="M14 56Q14 44 26 42H48Q60 44 60 56V84Q60 94 50 94H24Q14 94 14 84Z" fill="#60a5fa" ${O}/>
<path d="M48 44Q60 46 60 56V84Q60 94 50 94Q54 80 54 60Z" fill="${SH}"/>
<path d="M22 12H62Q70 12 70 20V32H22Z" fill="#f8fafc" ${O}/>
<path d="M68 15H78V26H68Z" fill="#94a3b8" ${ST(5)}/>
<path d="M50 34Q66 34 66 50L61 52Q60 42 50 41Z" fill="#ef4444" ${ST(5)}/>
<path d="M37 53L52 58V69C52 77 46 82 37 86C28 82 22 77 22 69V58Z" fill="#22c55e" ${ST(5)}/>
<path d="M30 69L36 75L45 63" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>
<circle cx="88" cy="16" r="4.500" fill="#bae6fd" ${ST(3.500)}/><circle cx="92" cy="30" r="4.500" fill="#bae6fd" ${ST(3.500)}/><circle cx="82" cy="40" r="3.500" fill="#bae6fd" ${ST(3)}/>
<path d="M28 20H40" stroke="${HI}" stroke-width="4" stroke-linecap="round"/>
`],
['e3da84b7-358f-4f83-9b88-17851751e55b','معجون أسنان','toothpaste tube with paste',`
<g transform="rotate(-32 50 56)">
<path d="M4 38H14V74H4Z" fill="#94a3b8" ${ST(5)}/><path d="M7 44V68" ${ST(3)}/>
<path d="M14 36H56Q68 38 70 50L72 54V62L70 66Q68 76 56 76H14Z" fill="#fff" ${O}/>
<path d="M30 36H44V76H30Z" fill="#38bdf8" ${ST(4.500)}/>
<path d="M56 38Q68 40 70 52V62Q68 74 56 74Z" fill="${SH}"/>
<path d="M72 49H82V63H72Z" fill="#94a3b8" ${ST(5)}/>
${ln('M82 56Q98 56 96 44Q94 34 82 36Q72 38 74 26Q76 16 90 18','#fff',9,8)}
<path d="M18 42H26" stroke="${HI}" stroke-width="0"/>
</g>
`],
['0818421b-94ae-41e9-bd50-cd2042943b41','معطر جو','air freshener aerosol with flowers in the spray',`
<path d="M14 44Q14 34 24 32H40Q50 34 50 44V88Q50 94 44 94H20Q14 94 14 88Z" fill="#a78bfa" ${O}/>
<path d="M40 34Q50 36 50 44V88Q50 94 44 94Q46 80 46 60Z" fill="${SH}"/>
<path d="M14 62H50V76H14Z" fill="#fff" ${ST(4.500)}/>
<rect x="22" y="14" width="20" height="20" rx="5" fill="#f9a8d4" ${O}/>
<path d="M42 18H50V26H42Z" fill="#94a3b8" ${ST(4.500)}/>
<circle cx="60" cy="24" r="3" fill="#fff" ${ST(3)}/>
${flower(72,12,12,'#f472b6')}${flower(86,36,12,'#fde047','#fb923c')}${flower(64,48,11,'#fb923c','#fff')}
<circle cx="76" cy="62" r="3.500" fill="#bae6fd" ${ST(3)}/><circle cx="90" cy="56" r="3" fill="#bae6fd" ${ST(3)}/><circle cx="80" cy="76" r="3" fill="#bae6fd" ${ST(3)}/>
<path d="M20 40V54" stroke="${HI}" stroke-width="4.500" stroke-linecap="round"/>
`],
['d1b2c3d4-0004-4000-8000-000000000015','مفتاح ربط','spanner with a nut',`
<g transform="rotate(40 50 50)">
<path fill-rule="evenodd" d="M36 4Q26 6 26 20Q26 34 40 40L42 84Q42 94 50 94Q58 94 58 84L60 40Q74 34 74 20Q74 6 64 4L60 4L60 22L40 22L40 4ZM50 80a5 5 0 1 0 .01 0Z" fill="#cbd5e1" ${O}/>
<path d="M62 40Q74 34 74 20Q74 8 66 5Q70 14 66 28L58 38L58 84Q58 94 50 94Q56 90 56 82Z" fill="${SH}"/>
<path d="M61 14L55.500 23.500H44.500L39 14L44.500 4.500H55.500Z" fill="#f5b83d" ${ST(5)}/>
<circle cx="50" cy="14" r="4" fill="${K}"/>
</g>
`],
['d1b2c3d4-0004-4000-8000-000000000002','مقص','scissors',`
<g><path d="M50 50L58 66" ${ST(14)}/>
<ellipse cx="71" cy="76" rx="14" ry="17" fill="none" ${ST(17)}/><ellipse cx="71" cy="76" rx="14" ry="17" fill="none" stroke="#ef4444" stroke-width="6"/>
<path d="M50 50L58 66" stroke="#ef4444" stroke-width="7" stroke-linecap="round"/>
<path d="M44 54L32 4Q42 8 58 48Z" fill="#e2e8f0" ${O}/>
<path d="M44 54L32 4" stroke="#fff" stroke-width="0"/></g>
<g transform="translate(100 0) scale(-1 1)"><path d="M50 50L58 66" ${ST(14)}/>
<ellipse cx="71" cy="76" rx="14" ry="17" fill="none" ${ST(17)}/><ellipse cx="71" cy="76" rx="14" ry="17" fill="none" stroke="#ef4444" stroke-width="6"/>
<path d="M50 50L58 66" stroke="#ef4444" stroke-width="7" stroke-linecap="round"/>
<path d="M44 54L32 4Q42 8 58 48Z" fill="#cbd5e1" ${O}/></g>
<path d="M78 66Q86 80 78 90" fill="none" stroke="${SH}" stroke-width="7" stroke-linecap="round"/>
<circle cx="50" cy="52" r="6" fill="#f5b83d" ${ST(4.500)}/>
`],
['d1b2c3d4-0004-4000-8000-000000000009','مكواة ملابس','clothes iron with steam',`
<path d="M24 40Q24 18 46 16H64Q74 16 74 26V40H62V28H50Q38 30 38 40Z" fill="#ef4444" ${O}/>
<path d="M10 72Q10 42 40 40H62Q80 40 88 72Z" fill="#a78bfa" ${O}/>
<path d="M60 42Q78 44 86 70L74 70Q70 52 60 42Z" fill="${SH}"/>
<path d="M6 72H90Q96 72 94 80Q92 88 84 88H12Q6 88 6 80Z" fill="#cbd5e1" ${O}/>
<circle cx="32" cy="56" r="7" fill="#fde047" ${ST(4.500)}/>
<path d="M18 52Q20 46 26 44" stroke="${HI}" stroke-width="4.500" fill="none" stroke-linecap="round"/>
${puff(88,38,7)}${puff(94,24,8)}${puff(84,10,7)}
`],
['8a2759c2-9e3e-416d-a0fc-74e1ddd76286','ممسحة','mop with strings in a small bucket',`
${ln('M70 2L52 36','#a8672f',6,8)}
<path d="M22 62H78L72 94H28Z" fill="#3b82f6" ${O}/>
<path d="M66 64H76L70 92H60Z" fill="${SH}"/>
<path d="M12 56H88V68H12Z" fill="#60a5fa" ${O}/>
<path d="M42 34H58Q78 42 78 70Q74 78 70 72Q66 80 60 72Q56 80 50 72Q44 80 40 72Q34 80 30 72Q24 78 22 70Q22 42 42 34Z" fill="#fde68a" ${O}/>
<path d="M60 40Q76 46 76 68Q72 72 70 70Q72 52 60 40Z" fill="${SH}"/>
<path d="M32 50V66M42 44V68M52 44V70M62 46V68" fill="none" ${ST(3)} opacity=".5"/>
<rect x="38" y="30" width="26" height="9" rx="3" fill="#94a3b8" ${ST(5)}/>
`],['bb4cfb4c-3486-44db-b96f-dfd8f91d3d41','مناديل','tissue box with a tissue',`
<path d="M36 36Q30 22 40 14Q44 4 54 8Q66 8 62 20Q72 26 66 36Z" fill="#fff" ${O}/>
<path d="M54 20Q56 28 52 36" fill="none" ${ST(3.500)} opacity=".5"/>
<path d="M8 44H80V92H8Z" fill="#84cc16" ${O}/>
<path d="M8 44L22 30H98L80 44Z" fill="#d9f99d" ${O}/>
<path d="M80 44L98 30V76L80 92Z" fill="#84cc16" ${O}/>
<path d="M80 44L98 30V76L80 92Z" fill="${SH}"/>
<ellipse cx="54" cy="37" rx="22" ry="4" fill="${K}"/>
<path d="M36 38Q32 24 42 16Q46 6 56 10Q66 10 62 22Q70 28 64 38Z" fill="#fff" ${ST(5)}/>
<circle cx="24" cy="68" r="7" fill="#fff" ${ST(4)}/><circle cx="46" cy="76" r="5" fill="#fff" ${ST(4)}/><circle cx="62" cy="62" r="5" fill="#fff" ${ST(4)}/>
`],
['07e33944-ee9d-4f09-b4a7-de5041847796','منشفة','bath towel rolled, soft stripes',`
<g transform="translate(-8 -9) scale(1.15)"><path d="M26 30H80Q92 30 92 56T80 82H26Z" fill="#22d3ee"/>
<path d="M50 30H58V82H50ZM64 30H69V82H64Z" fill="#fff"/>
<path d="M26 30H80Q92 30 92 56T80 82H26Z" fill="none" ${O}/>
<path d="M78 32Q90 36 90 56T78 80Q84 56 78 32Z" fill="${SH}"/>
<ellipse cx="26" cy="56" rx="16" ry="26" fill="#a5f3fc" ${O}/>
<path d="M28 56Q32 56 32 51Q32 44 25 44Q15 44 15 56Q15 68 28 68" fill="none" ${ST(4)}/>
<path d="M44 36V44" stroke="${HI}" stroke-width="4" stroke-linecap="round"/></g>
`],['15f7e4e9-2e4b-45a9-8302-3e8772570f7d','منظف أرضيات','big handled jug of floor cleaner on shiny tiles',`
<path d="M6 76H94L106 98H-6Z" fill="#bae6fd" ${ST(5)}/>
<path d="M33 76L28 98M50 76V98M67 76L72 98M0 88H100" fill="none" ${ST(3)} opacity=".5"/>
${star(14,90,7)}${star(92,92,5)}
<path d="M70 38Q94 38 90 58Q86 76 70 74" fill="none" ${ST(16)}/><path d="M70 38Q94 38 90 58Q86 76 70 74" fill="none" stroke="#fb923c" stroke-width="6" stroke-linecap="round"/>
<path d="M22 44Q22 30 36 30H56Q70 30 70 44V78Q70 88 60 88H32Q22 88 22 78Z" fill="#fb923c" ${O}/>
<path d="M56 32Q70 34 70 46V78Q70 88 60 88Q64 70 64 50Z" fill="${SH}"/>
<rect x="34" y="14" width="24" height="16" rx="4" fill="#3b82f6" ${O}/>
<rect x="30" y="28" width="32" height="8" rx="3" fill="#2563eb" ${ST(4.500)}/>
<rect x="28" y="50" width="34" height="24" rx="6" fill="#fff" ${ST(4.500)}/>
${star(45,62,8,'#fde047')}
<path d="M27 42V46" stroke="${HI}" stroke-width="4.500" stroke-linecap="round"/>
`],
['01eb31d9-3805-492c-a2a2-d1956d66ddfa','ورق تواليت','toilet roll',`
<path d="M30 84H88Q98 84 96 92Q94 98 84 96H36Z" fill="#fff" ${O}/>
<path d="M18 22V78Q18 90 44 90Q70 90 70 78V22Z" fill="#fff" ${O}/>
<path d="M56 28V88Q70 86 70 78V22Z" fill="${SH}"/>
<ellipse cx="44" cy="22" rx="26" ry="11" fill="#fff" ${O}/>
<ellipse cx="44" cy="22" rx="10" ry="4.500" fill="#c08a4e" ${ST(4)}/>
<path d="M24 46Q32 52 40 46M24 62Q32 68 40 62" fill="none" ${ST(3.500)} opacity=".4"/>
<path d="M24 32Q28 36 32 36" stroke="${HI}" stroke-width="0" fill="none"/>
`]
)
}
