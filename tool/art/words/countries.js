/* countries. */
{
const C=(x,y,r,f,w=5)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${f}" ${ST(w)}/>`;
let aN=0;
const aR=(x,y,w,h,r)=>`M${x+r} ${y}H${x+w-r}Q${x+w} ${y} ${x+w} ${y+r}V${y+h-r}Q${x+w} ${y+h} ${x+w-r} ${y+h}H${x+r}Q${x} ${y+h} ${x} ${y+h-r}V${y+r}Q${x} ${y} ${x+r} ${y}Z`;
const aP=(d,f,w)=>`<path d="${d}" fill="${f}" ${w?ST(w):O}/>`;
const aU=(ds,f)=>ds.map(d=>`<path d="${d}" fill="${K}" stroke="${K}" stroke-width="11" stroke-linejoin="round"/>`).join('')+ds.map(d=>`<path d="${d}" fill="${f}"/>`).join('');
const aS=(d,x0)=>{const id='qco'+aN++;return `<clipPath id="${id}"><path d="${d}"/></clipPath><path d="M${x0} -10Q${x0+5} 50 ${x0} 110H120V-10Z" fill="${SH}" clip-path="url(#${id})"/>`};
const aH=d=>`<path d="${d}" fill="none" stroke="${HI}" stroke-width="4" stroke-linecap="round"/>`;
const aDr=(x,y,s,c,w=4)=>`<path transform="translate(${x} ${y}) scale(${s})" d="M0 -10Q8 2 8 6A8 8 0 0 1 -8 6Q-8 2 0 -10Z" fill="${c}" ${ST(w/s)}/>`;
const aStar=(x,y,s,c)=>`<path transform="translate(${x} ${y}) scale(${s})" d="M0 -12Q2 -2 12 0Q2 2 0 12Q-2 2 -12 0Q-2 -2 0 -12Z" fill="${c}" ${ST(3.5/s)}/>`;
const aFlame=(x,y,s)=>`<g transform="translate(${x} ${y}) scale(${s})"><path d="M0 -16Q15 2 0 16Q-15 2 0 -16Z" fill="#fb923c" ${ST(4.5/s)}/><path d="M0 -2Q7 6 0 13Q-7 6 0 -2Z" fill="#fde047"/></g>`;
const aBub=(x,y,r)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="#e0f7ff" ${ST(4)}/>`;
const aCloud=cs=>cs.map(([x,y,r])=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${K}" stroke="${K}" stroke-width="11"/>`).join('')+cs.map(([x,y,r])=>`<circle cx="${x}" cy="${y}" r="${r}" fill="#fff"/>`).join('');

const red='#ed2939', white='#fff', inkBlack='#191b20', navy='#102d72';
const green='#009b50', blue='#1554bb', goldFlag='#ffca32';
const path=(d,fill,attrs='')=>`<path d="${d}" fill="${fill}" ${attrs}/>`;
const disk=(x,y,r,fill)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}"/>`;
const rect=(x,y,w,h,fill)=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${fill}"/>`;
const line=(d,color,width,extra='')=>path(d,'none',`stroke="${color}" stroke-width="${width}" ${extra}`);
const round='stroke-linecap="round" stroke-linejoin="round"';
const n=value=>+value.toFixed(3);

const left=14, right=96, top=19, bottom=77;
const height=bottom-top, mid=(top+bottom)/2, center=(left+right)/2;
const wave=(x,y)=>{
  const t=(x-left)/(right-left);
  return y+45*t*(1-t)*(2*t-1);
};
const slope=x=>{
  const t=(x-left)/(right-left);
  return 45*(-6*t*t+6*t-1)/(right-left);
};
// Map straight flag seams into one continuous cloth wave.
const move=(x,y)=>`M${n(x)} ${n(wave(x,y))}`;
const edge=(x,y,u,v)=>{
  const step=(u-x)/3;
  const a=wave(x,y), b=wave(u,v);
  return `C${n(x+step)} ${n(a+(v-y)/3+step*slope(x))} ${n(u-step)} ${n(b-(v-y)/3-step*slope(u))} ${n(u)} ${n(b)}`;
};
const panel=(points,fill)=>{
  const [x,y]=points[0];
  return path(move(x,y)+points.map(([fromX,fromY],i)=>{
    const [toX,toY]=points[(i+1)%points.length];
    return edge(fromX,fromY,toX,toY);
  }).join('')+'Z',fill);
};
const band=(y,v,fill,x=left,u=right)=>panel([[x,y],[u,y],[u,v],[x,v]],fill);
const stripes=(colors,weights=colors.map(()=>1))=>{
  const unit=height/weights.reduce((sum,weight)=>sum+weight,0);
  let y=top;
  return colors.map((fill,i)=>{
    const v=y+unit*weights[i];
    const stripe=band(y,v,fill);
    y=v;
    return stripe;
  }).join('');
};
const vertical=(colors,weights=colors.map(()=>1))=>{
  const unit=(right-left)/weights.reduce((sum,weight)=>sum+weight,0);
  let x=left;
  return colors.map((fill,i)=>{
    const end=x+unit*weights[i];
    const stripe=rect(x,8,end-x,80,fill);
    x=end;
    return stripe;
  }).join('');
};
const field=fill=>rect(9,8,92,80,fill);
const triangle=(x,fill)=>panel([[left,top],[x,mid],[left,bottom]],fill);
const place=(x,y,art)=>`<g transform="translate(${x} ${n(wave(x,y))})">${art}</g>`;
const points=(count,r,inner,angle=-90)=>Array.from({length:2*count},(_,i)=>{
  const a=(angle+i*180/count)*Math.PI/180;
  const radius=i%2?inner:r;
  return [n(radius*Math.cos(a)),n(radius*Math.sin(a))];
});
const polygon=ps=>'M'+ps.map(p=>p.join(' ')).join('L')+'Z';
const star=(x,y,count,r,fill,angle=-90,inner=r*.43)=>
  place(x,y,path(polygon(points(count,r,inner,angle)),fill));

const cloth=move(left,top)+edge(left,top,right,top)+`V${bottom}`+
  edge(right,bottom,left,bottom)+'Z';
const flag=content=>{
  const id='qco'+aN++;
  return aP(aR(6,14,9,76,4),'#e7a436')+line('M9.4 73V83',HI,2.5,round)+
    `<clipPath id="${id}">${path(cloth,white)}</clipPath><g clip-path="url(#${id})">`+
    content+path('M83 15Q90 47 83 83H100V15Z',SH)+
    '</g>'+
    path(cloth,'none',O)+C(10.5,12,7.5,'#ffc63b',6)+
    path('M12 7A5.5 5.5 0 0 1 13 17Q15 11 12 7Z',SH)+
    line('M8 11Q8.5 9.5 10 9',HI,2.5,round);
};

const jack=()=>{
  const x=55, y=48;
  const redSaltire=[
    [[left,top],[left+4,top],[34.5,33.5],[30,33.5]],
    [[x,top],[x,top+3],[34.5,36.5],[34.5,33.5]],
    [[x,y],[x-4,y],[34.5,33.5],[39,33.5]],
    [[left,y],[left,y-3],[34.5,30.5],[34.5,33.5]]
  ];
  return panel([[left,top],[left+6,top],[x,y-4],[x,y],[x-6,y],[left,top+4]],white)+
    panel([[x,top],[x,top+4],[left+6,y],[left,y],[left,y-4],[x-6,top]],white)+
    redSaltire.map(ps=>panel(ps,red)).join('')+
    band(29.3,37.7,white,left,x)+band(top,y,white,29.7,39.3)+
    band(31.2,35.8,red,left,x)+band(top,y,red,32.2,36.8);
};
const australia=field(navy)+jack()+star(34.5,62,7,10,white,-90,4.7)+
  [[74,30,7,5.6],[64,44,7,5.4],[84,42,7,5.4],[76,52,5,4.1],[74,65,7,5.8]]
    .map(([x,y,count,r])=>star(x,y,count,r,white,-90,r*.46)).join('');

const usa=stripes(Array.from({length:13},(_,i)=>i%2?white:red))+
  band(top,top+7*height/13,navy,left,51.8)+
  Array.from({length:9},(_,row)=>Array.from({length:row%2?5:6},(_,col)=>{
    const x=20.6+5.35*col+(row%2?2.675:0);
    return disk(x,wave(x,23.8+2.87*row),1.27,white);
  }).join('')).join('');

const spanishShield=place(40,mid,
  path('M-10 -5H10V2Q10 7 0 9Q-10 7 -10 2Z','#ac242b')+
  path('M-8 -3H0V1H-8ZM0 1H8Q8 5 0 7Z','#ffd05b')+
  path('M0 -3H8V1H0ZM-8 1H0V7Q-8 5 -8 1Z',white)+
  disk(0,1,2.2,navy)+
  path('M-9 -11L-5 -9L0 -13L5 -9L9 -11L7 -5H-7Z','#ac242b')+
  line('M-6 -6H6','#ffdf69',2.5,round)+
  line('M-13 -4V5M13 -4V5','#fff0bd',3.5,round)+
  line('M-14 -1H-12M12 -1H14','#ac242b',2.5,round));
const sun=place(center,mid,
  path(polygon(points(16,9,6.5)),'#d68a13')+disk(0,0,5.6,'#ffc62e'));

const brazil=field('#009a45')+
  panel([[22,mid],[55,25],[88,mid],[55,71]],'#ffdb31')+
  place(center,mid,
    disk(0,0,15,'#183a98')+
    path('M-14 -5C-5 -7 7 -3 14 5Q14 7 12 9C4 1-6 -2-15 -1Q-15 -3-14 -5Z',white)+
    [[-7,4],[-2,8],[4,6],[7,10],[1,-6]].map(([x,y])=>disk(x,y,1.3,white)).join(''));

const saudiEmblem=place(center,mid,
  path('M-2 8L-1 -8Q-7 -9 -11 -2Q-10 -11 -3 -12Q-10 -15 -17 -9Q-14 -18 -4 -16Q-6 -19 -10 -19Q-4 -22 0 -17Q4 -22 10 -19Q6 -19 4 -16Q14 -18 17 -9Q10 -15 3 -12Q10 -11 11 -2Q7 -9 1 -8L2 8Z',goldFlag)+
  [-1,1].map(side=>`<g transform="scale(${side} 1)">`+
    path('M-21 4Q-9 11 13 15L12 19Q-14 15 -21 4Z',goldFlag)+
    line('M11 13L10 20','#f3a526',2.5,round)+
    line('M13 17L19 19',goldFlag,3.5,round)+'</g>').join(''));

add(
['2c95ebb2-1dd0-44f4-97a1-127da4e0ca8a','أستراليا',`${flag(australia)}`],
['68143291-da36-44d1-87f3-944fc5fceb56','ألمانيا',`${flag(stripes([inkBlack,red,goldFlag]))}`],
['be0dacfe-0ed4-4dbe-a6b0-07a5c2c76e40','أمريكا',`${flag(usa)}`],
['5e3cc5aa-c086-4de1-a1dd-ac198fcd0935','إسبانيا',`${flag(stripes([red,'#ffc522',red],[1,2,1])+spanishShield)}`],
['83e7844b-667f-4baa-9709-a3392daf0cfa','إنجلترا',`${flag(field(white)+band(mid-5.5,mid+5.5,red)+rect(center-5.5,8,11,80,red))}`],
['5867c587-4b47-4920-890d-17be7a71c8fa','إيطاليا',`${flag(vertical([green,white,red]))}`],
['72d739ba-6530-4f61-a1d0-ea30b6afdb1f','الأرجنتين',`${flag(stripes(['#70bcec',white,'#70bcec'])+sun)}`],
['3f2bf416-d252-462a-b7e1-790cd6c86d23','الأردن',`${flag(stripes([inkBlack,white,green])+triangle(55,red)+star(28,mid,7,9.7,white,-90,4.65))}`],
['e1bb81bb-c489-491b-82ba-860deb453e60','الإمارات',`${flag(stripes([green,white,inkBlack])+rect(left,8,20.5,80,red))}`],
['f3c748b4-c8f2-43bf-a76b-6ff9a333f24c','البرازيل',`${flag(brazil)}`],
['5f460b19-2cb2-4af6-86d9-38ef0b1e6489','السعودية',`${flag(field('#006f42')+saudiEmblem)}`],
['67c5ec2c-59f7-4b36-bc8b-f8c57e42d552','السودان',`${flag(stripes([red,white,inkBlack])+triangle(42,green))}`]
);

const china=field('#e62221')+star(31,33,5,10.7,'#ffde37')+
  [[44,26],[50,32],[50,40],[44,46]].map(([x,y])=>{
    const angle=Math.atan2(33-y,31-x)*180/Math.PI;
    return star(x,y,5,3.9,'#ffde37',angle);
  }).join('');

// Keep the stripe seams nearly level around the straight inscription.
const iraq=field(inkBlack)+
  path('M14 12H96V57.667C69 60 41 55.3 14 57.667Z',white)+
  path('M14 12H96V38.333C69 40.7 41 36 14 38.333Z',red)+
  `<text x="55" y="52.8" text-anchor="middle" fill="#008442" font-family="B" font-size="15.4" font-weight="800" direction="rtl">الله أكبر</text>`;

const moroccoRed='#d9273d', moroccoGreen='#00834b';
const pentagram=points(5,17,0).filter((_,i)=>i%2===0);
const weave=pentagram.map((_,i)=>{
  const [x,y]=pentagram[i*2%5];
  const [u,v]=pentagram[(i+1)*2%5];
  return `M${n(x+(u-x)*.235)} ${n(y+(v-y)*.235)}L${n(x+(u-x)*.5)} ${n(y+(v-y)*.5)}`;
});
const morocco=field(moroccoRed)+place(center,mid,
  line(polygon([0,2,4,1,3].map(i=>pentagram[i])),moroccoGreen,3.5,round)+
  weave.map(d=>line(d,moroccoRed,5.3)+line(d,moroccoGreen,3.5)).join(''));

const wheel=place(center,mid,
  `<circle r="7.6" fill="none" stroke="${navy}" stroke-width="2"/>`+
  Array.from({length:24},(_,i)=>line('M0 -1.5V-7.3',navy,.62,`transform="rotate(${i*15})"`)).join('')+
  disk(0,0,1.5,navy));

// Two intersecting circular arcs form a crescent with a right-facing opening.
const crescent=(x,y,outer,inner,offset)=>{
  const tip=(outer*outer-inner*inner+offset*offset)/(2*offset);
  const rise=Math.sqrt(outer*outer-tip*tip);
  return place(x,y,path(`M${n(tip)} ${n(-rise)}A${outer} ${outer} 0 1 0 ${n(tip)} ${n(rise)}
    A${inner} ${inner} 0 1 1 ${n(tip)} ${n(-rise)}Z`,white));
};
const turkey=field('#e82433')+crescent(44,mid,15,12,4)+star(65,mid+wave(44,mid)-wave(65,mid),5,7.6,white,180);
const syria=stripes([green,white,inkBlack])+
  [33,55,77].map(x=>star(x,mid,5,7.15,red)).join('');

add(
['cd5527dd-2642-4533-9802-84c93c3a8376','الصين',`${flag(china)}`],
['f3889493-1109-442f-adbd-d874b7a858e9','العراق',`${flag(iraq)}`],
['61ca88a1-97b8-4589-83af-859370717db4','الكويت',`${flag(stripes([green,white,red])+panel([[left,top],[36,top+height/3],[36,bottom-height/3],[left,bottom]],inkBlack))}`],
['c24e1b19-da75-4bb0-87f1-ed28d812ed00','المغرب',`${flag(morocco)}`],
['71e02617-ce15-4d79-99ff-840e205ea8fa','الهند',`${flag(stripes(['#ff932e',white,'#128b44'])+wheel)}`],
['7eefa768-7e35-4a11-8a08-975ebf85dce3','اليابان',`${flag(field(white)+disk(center,mid,17.4,'#c91035'))}`],
['bd60663b-a5d7-439c-918c-dafa5ffd1699','اليمن',`${flag(stripes([red,white,inkBlack]))}`],
['8eac07e2-47ae-4194-b991-388f90c081a6','تركيا',`${flag(turkey)}`],
['c1180084-de2a-41e8-ad84-a1e9855469b9','روسيا',`${flag(stripes([white,blue,red]))}`],
['95178395-55f9-4ce0-b691-55c3c6148e31','سوريا',`${flag(syria)}`],
['17f75d2c-7c30-473e-9baa-5e2cfa54d984','فرنسا',`${flag(vertical(['#163886',white,red]))}`],
['53c96a1b-4e4f-4c13-906a-d8a2114601b9','فلسطين',`${flag(stripes([inkBlack,white,green])+triangle(55,red))}`]
);

const qatarTeeth=Array.from({length:9},(_,i)=>[
  [33,top+i*height/9],
  [43,top+(i+.5)*height/9]
]).flat();
const qatar=field('#8a1538')+panel([[left,top],...qatarTeeth,[33,bottom],[left,bottom]],white);

const mapleSide=[[-3.8,-12],[-7.5,-15],[-6,-5.4],[-8,-4.4],[-11.3,-8.2],[-12.7,-5.2],
  [-17,-6.1],[-15.5,-1],[-18.3,.3],[-10.3,7.5],[-11.5,11],[-1.9,9.2],[-1.6,17]];
const maple=polygon([[0,-21],...mapleSide,...mapleSide.map(([x,y])=>[-x,y]).reverse()]);
const canada=vertical([red,white,red],[1,2,1])+place(center,mid+1,path(maple,red));

// Viewed from the front with the hoist on the left: heaven, water, fire, earth.
const trigram=(x,y,angle,broken)=>place(x,y,
  `<g transform="rotate(${angle})">`+broken.map((split,i)=>{
    const dy=(i-1)*4.95;
    return split?rect(-8,dy-1.4,6.55,2.8,inkBlack)+rect(1.45,dy-1.4,6.55,2.8,inkBlack):
      rect(-8,dy-1.4,16,2.8,inkBlack);
  }).join('')+'</g>');
const korea=field(white)+
  place(center,mid,`<g transform="rotate(33.69)">`+
    disk(0,0,13.6,'#17499c')+
    path('M-13.6 0A13.6 13.6 0 0 1 13.6 0A6.8 6.8 0 0 0 0 0A6.8 6.8 0 0 1 -13.6 0Z','#db263e')+'</g>')+
  trigram(34,33,-56.31,[false,false,false])+trigram(76,33,56.31,[true,false,true])+
  trigram(34,63,56.31,[false,true,false])+trigram(76,63,-56.31,[true,true,true]);

const cedar=place(center,mid,
  path('M0 -14.5Q2 -10 8 -7L4 -6.5Q7 -3.5 12 -2.2L8 -1.2Q12 2 17 3.8L10 4.2Q12 6.1 19 8.6Q13 11 5 8.8L3 10.5L7 14.5H-7L-3 10.5L-5 8.8Q-13 11-19 8.6Q-12 6.1-10 4.2L-17 3.8Q-12 2-8-1.2L-12-2.2Q-7-3.5-4-6.5L-8-7Q-2-10 0-14.5Z','#00844a')+
  line('M-9 3Q-6 2-4 2M4 2Q6 2 9 3','#32ae65',2.5,round));

const libya=stripes([red,inkBlack,'#149747'],[1,2,1])+
  crescent(50,mid,11.2,9.4,2.8)+star(65,mid+wave(50,mid)-wave(65,mid),5,6.1,white,180);

const eagleGold='#edb83e', eagleDark='#996212';
const eagleOutline=`stroke="${eagleDark}" stroke-width="1.15" ${round}`;
const eagleWing=path('M-2 -3.8Q-7 -4.3 -11.1 -7.6L-10.4 1.6Q-10 5.5 -8.4 7.7L-7.4 6.6Q-6.6 8 -5.4 7.8L-4.8 6.7L-3.2 7.3L-1.8 3Z',eagleGold,eagleOutline)+
  line('M-9 -4.1Q-9 .8 -7.9 6.4M-7 -3L-6 6.2M-5 -2L-4.3 5.8',eagleDark,.9,round);
const eagle=place(center,mid,
  path('M-2.9 3.8H2.9L4.3 9.1Q0 10.5 -4.3 9.1Z','#dca027',eagleOutline)+
  line('M-1.25 6.5V9.5M1.25 6.5V9.5',eagleDark,.8,round)+
  eagleWing+`<g transform="scale(-1 1)">${eagleWing}</g>`+
  path('M-3.1 .9L-2.1 -5.1Q-1.4 -7.4 -3.2 -8.6L-4.9 -8.9L-6.3 -7.4Q-7 -10.2 -4.7 -10.65L-3 -11.8Q1.2 -13.6 2.65 -9.7L3.8 -4.6L3.1 5.2Q0 8.2 -3.1 5.2Z','#f2c64d',eagleOutline)+
  disk(-3.35,-10.25,.73,'#76490e')+
  path('M-4.2 -2.6Q0 -3.8 4.2 -2.6V1.8Q4 4.6 0 6.1Q-4 4.6 -4.2 1.8Z',white)+
  path('M-4.2 -2.6Q-3 -3 -1.4 -3.15V5.45Q-4 4.15 -4.2 1.8Z',red)+
  path('M4.2 -2.6Q3 -3 1.4 -3.15V5.45Q4 4.15 4.2 1.8Z',inkBlack)+
  path('M-4.2 -2.6Q0 -3.8 4.2 -2.6V1.8Q4 4.6 0 6.1Q-4 4.6 -4.2 1.8Z','none',eagleOutline)+
  line('M-3.6 7.3L-4.65 9.35H-5.9M3.6 7.3L4.65 10H5.9',eagleDark,1.3,round)+
  path('M-8.65 8.5L-6.4 9.25Q0 10.9 6.4 10L8.65 9.4L7.85 11L8.2 12.15L6.2 11.95Q0 12.9 -6.25 11.15L-8.2 11L-7.85 9.95Z','#f0bd43',eagleOutline));

add(
['7de350d9-e7af-4085-b16d-52d8abc0e80c','قطر',`${flag(qatar)}`],
['34161425-f2c0-49d5-aee1-3a09d23e9c97','كندا',`${flag(canada)}`],
['951b834d-4c70-4daf-ae6e-9e660347207b','كوريا الجنوبية',`${flag(korea)}`],
['545a768c-a41e-4248-8c2f-a0b5547519be','لبنان',`${flag(stripes([red,white,red],[1,2,1])+cedar)}`],
['9205bef8-5c80-4e5a-a7e2-dc6982efb216','ليبيا',`${flag(libya)}`],
['02588a7c-009e-4f97-a1cd-36ab32bcde64','مصر',`${flag(stripes([red,white,inkBlack],[1.25,2,1.25])+eagle)}`]
);


}
