// Original field cels for Sol & Jjirrit. Run with Node + @napi-rs/canvas.
// 9 camera keys (mirror the other seven), six acting rows. Anchor = centre.
const {createCanvas,Path2D}=require('@napi-rs/canvas'),fs=require('node:fs'),path=require('node:path')
const ink='#20203d',hair='#242957',lit='#414c86',skin='#ffdab1',cream='#fff8e9',blue='#71bcff',stripe='#26497e',gold='#ffbb30'
let c
function paint(p,f,l=ink,w=3){
 if(f){c.fillStyle=f;c.fill(p)}
 if(l){c.lineWidth=w;c.strokeStyle=l;c.stroke(p)}
}
const d=(s,...a)=>paint(new Path2D(s),...a)
function oval(x,y,a,b,...args){let p=new Path2D();p.ellipse(x,y,a,b,0,0,Math.PI*2);paint(p,...args)}
function at(x,y,X,Y,cb,r=0){c.save();c.translate(x,y);c.rotate(r);c.scale(X,Y);cb();c.restore()}
function eye(x,y,s,w,k,cat,near){
 at(x,y,s*w,cat?1.2:1,()=>{
 const strong=k==3, wide=k==4
 if(k==1||k==2){
 d(k==2?'M-15 3Q2 -18 18 1L22 -3':'M-15 0Q0 8 18 -2L21 -5',null,ink,4.6)
 }else{
 const p=new Path2D(strong?'M-15 -6 Q-3 -8 17 -20 Q23 16 1 17 Q-14 17 -15 -6Z':'M-16 2 Q-15 -20 2 -21 Q19 -22 18 0 Q17 17 1 18 Q-15 18 -16 2Z')
 paint(p,'#fffdf6',null);c.save();c.clip(p)
 const a=wide?9:13, u=near?3:-2
 oval(u,-1,a,19,ink,null);oval(u,1,a-2,15,'#aa5122',null)
 oval(u,7,a-2,9,'#ffb831',null);oval(u,-4,a*.61,14,ink,null)
 oval(u-4,-9,5,5,'#fff',null);oval(u+5,8,2.6,2.4,'#fffadd',null)
 c.restore()
 d(strong?'M-17 -8Q3 -8 21 -23L17 -12':'M-17 2Q-14 -26 7 -23Q16 -22 21 -15L17 -16L18 -5Q10 -29 -11 -11Z',ink,ink,2.2)
 d('M-9 15 Q1 21 12 14',null,'#653338',1.9)
 }
 if(!cat)d(strong?'M-16 -19L19 -32':'M-16 -28Q-3 -36 17 -31',null,hair,3.5)
 })
}
function smile(x,y,k,cat,w){
 at(x,y,w,cat?1.08:1,()=>{
 if(cat){oval(0,-8,6,3.7,ink,null);oval(-2,-9,2,1,'#fff',null)}
 if(k==2||k==4||k==5){
 at(0,0,k==4?.52:1,k==5?.6:1,()=>{
 d('M-18 -2 Q0 4 18 -3 Q14 19 1 19 Q-13 18 -18 -2Z','#702641',ink,2.6)
 d('M-10 11Q0 5 10 11Q1 23 -10 11','#ff8b82',null)
 d(cat?'M-15 -1L-9 6L-6 0M7 0L11 6L15 -1':'M-15 -1Q0 3 15 -2L12 2Q0 6 -12 2',cream,null)
 })
 }else d(cat?'M-21 -2Q-12 7 0 -3Q10 7 20 -2':k==3?'M-9 1Q0 -2 11 0':'M-13 0 Q0 8 15 -3',null,ink,2.9)
 })
}
function lens(x,y,w,r){
 at(x,y,w,1,()=>{
 oval(0,0,29,27,'#403044');oval(0,-1,25,24,'#ffcd56',ink,2)
 oval(0,0,20,19,'#a55123',ink,2)
 d('M-18 1Q0 -13 18 -6Q20 13 4 17Q-13 21 -18 1',gold,null)
 d('M-16 7Q0 0 16 6Q8 20 -7 15Z','#ffe68b',null)
 oval(-8,-10,7,5,'white',null);oval(3,-13,3,2,'white',null)
 },r)
}
function knot(i,kitty){
 const t=Math.sin(i*Math.PI/8)
 at(128+9*t,kitty?210:207,kitty?1:.79,kitty?.89:1,()=>{
 d('M-63 -9 Q-78 8 -59 23 Q-23 42 33 30 Q67 25 68 6 Q64 -11 45 -13Z','#b62842',ink,3.4)
 d('M-58 -4Q5 11 59 -6Q62 14 41 18Q-6 25 -48 12Z','#fa5045',null)
 d('M-51 18 Q-13 34 37 22 Q-26 29 -51 18','#ff7761',null)
 if(i<4){
  oval(54*t+(kitty?0:13),24,11,11,gold,ink,2.7)
  oval(54*t+(kitty?0:13)-3,20,4,4,'#fff9bf',null)
 }
 })
}
function sol(i,k){
 knot(i,false)
 let t=Math.sin(i*Math.PI/8), rear=i>=5, h=i/8
 at(128,0,i>4?-1:1,1,()=>{
 d('M-72 156Q-91 146 -111 124L-84 131 Q-103 111 -111 80L-79 96Q-94 64 -88 29Q-76 57 -53 64Q-57 35 -26 11L-29 46Q-8 16 49 7L16 42Q62 17 98 37L63 53Q91 48 115 66L83 79L96 130L80 155L88 180L62 174L66 194L-20 192L-62 205L-60 180L-95 188L-77 166L-108 163Z',hair,ink,4)
 d('M-99 94L-66 119L-80 65L-41 110L-45 74L-22 110L-19 143L-55 134L-86 143L-69 130Z',lit,null)
 d('M-24 70 Q-7 35 36 15L7 50L56 33L22 62L39 58L3 80Z',lit,null)
 d('M-4 56L21 28L-7 47L-2 42L-21 65Z','#7382bc',null)
 })
 if(rear){
 d('M52 139Q121 182 203 129L196 174L203 194L168 183L175 209L131 194L110 211L104 193L73 208L77 178L56 184Z',hair,ink,3)
 d('M41 114Q116 95 211 111L211 128Q124 115 45 133Z','#50394a')
 d('M64 101L84 83L75 98L112 82L100 99L145 91L135 103L199 99L173 108L81 111Z',lit,null)
 d('M78 130Q103 136 128 134L109 143L140 136L117 164L120 151L88 148L101 145Z',lit,null)
 d('M124 192L148 165L145 181L169 161L168 179L151 193L155 184Z','#171c41',null)
 let x=128-53*t;d('M'+x+' 105h28v24h-28Z',gold);d('M'+(x+5)+' 111h18v12h-18Z',hair,null)
 if(i==5){
 d('M169 130L205 114Q217 137 207 156L211 171Q202 199 174 199L177 186L161 176Z',skin)
 d('M168 132L206 119L194 146L190 131L177 159Z',hair)
 oval(164,165,15,18,skin);d('M158 160q7 -6 11 3',null,'#b16553',2)
 lens(201,95,.49,.11)
 }
 return
 }
 const e=128+59*t
 oval(54+28*t,164,18,21,'#f6ad8d');oval(200,164,16,21,skin)
 d('M46 139Q45 66 135 69Q216 65 208 154L'+(i===4?'207 163L218 171L206 176':'204 169')+' Q200 206 '+(133+44*t)+' 219 Q'+(115+42*t)+' 225 72 194Q54 183 46 139Z',skin,ink,3.6)
 d('M53 134Q74 179 96 192Q116 208 '+(155+24*t)+' 214Q125 230 74 193Q50 168 53 134','#faad89',null)
 oval(87+32*t,179,15,6,'#ffa08b',null);if(i<3)oval(176+18*t,179,12,6,'#ffa08b',null)
 if(i<3)eye(e+32-19*t,153,1,1-.58*t,k,false,false)
 eye(e-32+13*t,153,-1,1-.26*t,k,false,true)
 if(i<4)d('M'+e+' 169l4 2',null,'#a25242',2.2)
 smile(e,190,k,false,1-.34*t)
 at(128+24*t,0,1-.16*t,1,()=>{
 d('M-88 105L-77 176L-61 132L-61 158L-42 123L-36 139L-15 111L9 142L5 115L29 127L35 109L63 138L60 114L83 144L78 85L49 62L-52 57Z',hair,ink,3)
 d('M-41 84L-8 137L-7 114L24 139L9 98L-3 103L-18 73Z','#ffd33c',ink,2)
 d('M-24 85L-8 111L-6 99L11 118L3 97Z','#fff8b3',null)
 })
 if(i>0)d('M43 110Q49 160 71 182L69 144L88 169L83 103Z',hair)
 if(i>1){oval(85+23*t,163,16,20,skin);d('M101 163q8 -14 14 1',null,'#c56c5d',3)}
 d('M40 96Q110 74 204 85L205 102Q119 89 43 118Z','#583a43')
 if(i<4)lens(162+37*t,81,.99-.54*t,.15)
 lens(94+68*t,85,1-.19*t,-.18)
}
function cat(i,k){
 knot(i,true)
 const t=Math.sin(i*Math.PI/8),x=128+t*66
 for(let s of [-1,1]){
 const far=s===1, rear=i>4
 at(128+s*(60-29*t)+t*(rear?-16:16),106,s*(1-(far?.35:.09)*t),1,()=>{
 d('M-39 -12 Q-7 -78 43 -93 Q59 -41 26 10Z',blue,ink,4)
 if(!rear||i===5&&!far){
 d('M-22 -15 Q-6 -50 35 -79 Q42 -43 17 -2Z',stripe,ink,2)
 d('M-12 -17 Q-1 -46 30 -68 Q34 -42 14 -6Z','#ffaaaa',null)
 d('M-21 -17L-7 -46L-6 -32L13 -45L7 -28L25 -28L10 0Z',cream,ink,2)
 }
 },s*(k==1?.22:k==4?-.1:.02))
 }
 d('M43 141Q35 64 125 64Q217 62 214 145L234 130L221 161L242 160L218 183L228 198L199 193Q179 221 128 221Q75 222 55 193L26 202L35 184L13 161L36 163L17 132Z',blue,ink,4)
 d('M44 135Q50 93 85 83L78 101L98 94Q57 122 60 154Z','#b2eaff',null)
 d('M26 145L61 158L52 122L75 175L195 188L222 151L205 196Q127 243 49 187L25 172L49 175Z','#508ad8',null)
 if(i>=5){
 for(let j=0;j<3;j++)at(128-t*37,94+34*j,1-.13*j,1,()=>d('M-59 0Q-15 -8 0 4Q24 -8 59 0Q20 4 0 24Q-17 5 -59 0',stripe,null))
 if(i==5)d('M219 143L184 169L205 166L191 193L225 172L214 172L230 148Z',cream)
 else for(let s of [-1,1])at(128,0,s,1,()=>d('M66 193L98 179L93 191L104 193L77 204L80 197Z',cream,null))
 return
 }
 for(let s of [-1,1]){
 at(128,0,s,1,()=>{
 d('M51 166Q66 152 109 152L94 170L111 171L90 184L98 194L68 192L59 201L32 182Z',cream,ink,2.6)
 d('M42 142L94 151L61 163L90 175L55 177Z',stripe,null)
 })
 }
 oval(x-8*t,181,61-21*t,38,cream,null)
 at(x,0,1-.29*t,1,()=>{
 d('M-42 89L-9 99L-4 115L-20 106L-10 119Z M42 89L9 99L4 115L20 106L10 119Z',stripe,null)
 d('M-14 82L7 35L5 68L24 61L-3 114L-1 80Z',gold,ink,2.6)
 d('M-8 76L4 50L-1 71L14 67L1 82L4 74Z','#fffca6',null)
 })
 if(i<3)eye(x+32-16*t,139,1,1.19-.61*t,k,true,false)
 eye(x-32+7*t,139,-1,1.17-.32*t,k,true,true)
 smile(x,182,k,true,1.13-.55*t)
 oval(73+t*38,170,10,4,'#ffaca2',null)
 if(i<3)oval(183+12*t,170,10,4,'#ffaca2',null)
}
for(const [name,draw] of [['sol',sol],['jjirrit',cat]]){
 const size=192,sheet=createCanvas(9*size,6*size);c=sheet.getContext('2d');c.lineJoin=c.lineCap='round'
 for(let k=0;k<6;k++)for(let i=0;i<9;i++)at(i*size,k*size,size/256,size/256,()=>draw(i,k))
 fs.writeFileSync(path.join(__dirname,'../game/art/'+name+'_acting.png'),sheet.toBuffer('image/png'))
}
