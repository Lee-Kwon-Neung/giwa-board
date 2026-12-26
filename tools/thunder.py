import bpy,sys,math,bmesh,os
from pathlib import Path
from math import sin,cos,pi
from mathutils import Vector as V
root=Path(__file__).resolve().parent.parent
sys.path.insert(0,str(root/'tools'))
import giwa_ink
bpy.ops.wm.read_factory_settings(use_empty=True)
navy='20244e'; blue='72bcff'; frost='99ebff'; ivory='fff2de'; gold='ffbc26'; black='211831'; red='e83b3f'
def xyz(p):return p[0],-p[2],p[1]
def begin():
    global verts,faces,meta
    verts=[];faces=[];meta=[]
def finish(name,offset):
    me=bpy.data.meshes.new(name)
    me.from_pydata(verts,[],faces)
    bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(me);bm.free()
    ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob)
    ob['giwa']=name;ob.location.x=offset
    ob.select_set(True)
    for f in me.polygons:f.use_smooth=True
    for b in sorted(set(a[0] for a in meta)):
        ob.vertex_groups.new(name='b%d'%b).add([i for i,a in enumerate(meta) if a[0]==b],1.,'REPLACE')
    col=me.color_attributes.new(name='paint',type='FLOAT_COLOR',domain='POINT')
    me.color_attributes.new(name='outline',type='FLOAT_COLOR',domain='POINT')
    for i,(b,c,k,ink,morph) in enumerate(meta):
        me.attributes['paint'].data[i].color=(*[a/255 for a in bytes.fromhex(c)],k/32)
        me.attributes['outline'].data[i].color=(ink,1,0,1)
    mat=bpy.data.materials.new(name);mat.use_nodes=True
    vc=mat.node_tree.nodes.new('ShaderNodeVertexColor');vc.layer_name='paint'
    mat.node_tree.links.new(vc.outputs[0],mat.node_tree.nodes.get('Principled BSDF').inputs[0]);me.materials.append(mat)
    if name.startswith('pal'):
        ob.shape_key_add(name='Basis')
        for key in ['Blink','Call','Focus','TrackX','TrackY']:
            kb=ob.shape_key_add(name=key)
            for i,(_,_,_,_,fn) in enumerate(meta):
                if key.startswith("Track") and meta[i][2]==27:kb.data[i].co+=V((.016,0,0) if key=="TrackX" else (0,0,.012))
                elif fn:kb.data[i].co+=V(xyz(fn(key,V((verts[i][0],verts[i][2],-verts[i][1])))))
    me.update()
    print(name,len(verts),len(faces))
def rings(b,c,rows,k=0,ink=.72,m=None):
    N=len(rows[0]);i=len(verts)
    for j,row in enumerate(rows):
        for p in row:verts.append(xyz(p));meta.append((b,c,k,ink,m))
        if j:
            for a in range(N):
                u=i+a;v=i+(a+1)%N
                faces.append((u-N,v-N,v,u))
        i+=N
    faces.extend([tuple(range(i-N*len(rows),i-N*(len(rows)-1))),tuple(reversed(range(i-N,i)))])
def ball(b,c,p,r,n=12,h=8,tilt=0,**kw):
    def point(a,d):
        x,y,z=cos(a)*cos(d)*r[0],sin(d)*r[1],sin(a)*cos(d)*r[2]
        return (p[0]+x*cos(tilt)-y*sin(tilt),p[1]+x*sin(tilt)+y*cos(tilt),p[2]+z)
    rings(b,c,[[point(i*2*pi/n,(j/h-.5)*3.105) for i in range(n)] for j in range(h+1)],**kw)
def lock(b,c,path,n=9,flat=1,**kw):
    pts=[V(p[:3]) for p in path];rows=[]
    z=(pts[-1]-pts[0]).normalized().orthogonal().normalized()
    for i,p in enumerate(pts):
        tangent=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
        y=tangent.cross(z).normalized();z=y.cross(tangent).normalized()
        rows.append([p+max(.0005,path[i][3])*(z*cos(j*2*pi/n)+y*flat*sin(j*2*pi/n)) for j in range(n)])
    rings(b,c,rows,**kw)
def hero():
    begin()
    hair='212955'
    ball(2,hair,(-.036,1.368,0),(.163,.143,.184),22,14,k=10)
    # Layered swept tufts and the lightning fringe. +X forward.
    for i in range(-3,4):
        a=i*.39;z=sin(a)*.144
        lock(15 if i%2 else 2,hair,[(.018,1.388,z*.52,.069),(-.043,1.487-abs(z)*.26,z,.069),(-.114,1.552-abs(z)*.47,z*1.4,.052),(-.202,1.59-abs(z)*.63,z*1.73,.023),(-.261,1.57-abs(z)*.73,z*1.92,0)],12,k=10)
    for s in (-1,1):
        for i in range(3):
            y=1.355-i*.068
            lock(15,hair,[(-.02,y+.044,s*.093,.07),(-.12,y+.02,s*.115,.072),(-.205,y+.027,s*.141,.045),(-.294+i*.023,y+.068-i*.05,s*.172,0)],k=10)
        lock(2,hair,[(.028,1.441,s*.10,.061),(.074,1.378,s*.144,.055),(.074,1.268,s*.147,.031),(.091,1.22,s*.13,0)],k=10)
        for i in range(2):
            z=s*(.060+.064*i)
            lock(2,hair,[(.014,1.47,z*.25,.056),(.105,1.462,z*.61,.061),(.15-i*.032,1.406,z,.046),(.174-i*.04,1.335-i*.034,z*1.2,0)],11,k=10)
        # shoe laces, ankle guards, reflective stripes and zipper teeth
        # One set of laces on the boot below keeps the silhouette clean.
        lock(1,'ff9230',[(.063,.823,s*.144,.004),(.126,.876,s*.093,.014),(.123,.910,s*.070,.001)],8)

    lock(2,gold,[(.028,1.52,.006,.024),(.131,1.491,.026,.048),(.166,1.423,-.016,.029),(.179,1.43,.017,.021),(.186,1.316,-.030,0)],10,k=10)
    lock(2,'fff098',[(.155,1.498,.041,.002),(.175,1.475,.023,.009),(.191,1.442,-.018,0)],6,ink=0)
    ball(1,navy,(.129,1.056,0),(.025,.047,.047))
    ball(1,gold,(.14,1.056,0),(.022,.037,.037),ink=.26)
    # Gold bolt badge and piping on the back. Visible from the chase camera.
    ball(1,navy,(-.122,.947,0),(.029,.102,.096),18,10)
    lock(1,gold,[(-.151,1.037,-.021,.002),(-.156,.94,.026,.026),(-.156,.958,-.017,.019),(-.149,.855,.025,.001)],8,ink=.25)
    for side in [-1,1]:
        lock(1,ivory,[(-.126,.888,side*.077,.006),(-.116,.93,side*.121,.012),(-.094,1.031,side*.146,.003)],8,ink=.23)
        lock(1,navy,[(.081,1.065,side*.115,.012),(.062,1.086,side*.151,.015),(.011,1.085,side*.198,.006)],8,ink=.4)
        for i in range(3):
            lock(5 if side<0 else 8,'ffbf94',[(.019-.018*i,.83,side*.556,.014),(.03-.018*i,.797,side*.611,.014),(.03-.018*i,.797,side*.628,.005)],7,ink=.28)
    # scarf knot
    ball(1,red,(-.094,1.11,.055),(.059,.054,.074))
    # Forehead flight goggles: nested convex lenses, caught light and a real strap.
    lock(2,'342438',[(.147,1.489,-.07,.024),(.183,1.493,0,.018),(.147,1.489,.07,.024)],10)
    for s in (-1,1):
        lock(2,'38263c',[(.127,1.472,.105*s,.036),(.042,1.431,.181*s,.034),(-.107,1.417,.171*s,.035),(-.203,1.407,.107*s,.033),(-.218,1.412,0,.032)],10)
        for dx,r,c in [(0,.078,'291b30'),(.012,.070,'ffe294'),(.019,.060,'703a27'),(.024,.053,'f58d25')]:
            ball(2,c,(.151+dx,1.501,s*.085),(.035,r*.94,r),20,11,ink=.39,k=28)
        ball(2,'fff2a7',(.207,1.484,s*.086),(.005,.014,.034),12,6,ink=0,k=28)
        ball(2,'fffcf2',(.206,1.526,s*.085-.014),(.007,.016,.012),10,6,ink=0,k=28)
        # fan of swept locks
        for j in range(3):
            lock(15,['273168','283776','212657'][j],[(0,1.46-j*.03,s*.067,.047),(-.063,1.539-j*.035,s*.163,.062),(-.114,1.572-j*.05,s*(.223+j*.014),.042),(-.143-j*.036,1.613-j*.092,s*(.267+j*.02),0)],11,k=10)
        # double-layer stand collar, rolled cuffs and arm stripe
        lock(1,navy,[(-.09,1.103,s*.053,.058),(-.081,1.159,s*.119,.049),(-.064,1.206,s*.142,.009)],12)
        lock(1,'5567ad',[(-.112,1.16,s*.077,.012),(-.059,1.195,s*.144,.01),(.005,1.16,s*.135,.004)],8)
        upper=3 if s<0 else 6
        lock(upper,'ffbd16',[(0,1.092,s*.127,.072),(0,1.064,s*.184,.105),(0,1.027,s*.234,.105),(0,1.004,s*.275,.084)],18,k=29)
        lock(upper,'202848',[(0,1.011,s*.26,.091),(0,.995,s*.295,.093),(0,.975,s*.312,.078)],16,k=29)
        lock(upper,'fff2bd',[(.05,1.12,s*.155,.009),(.054,1.139,s*.19,.011),(.063,1.095,s*.24,.005)],7)
        # articulated cargo shorts and taped seams
        thigh=9 if s<0 else 12
        lock(thigh,'29365d',[(0,.762,.081*s,.088),(0,.667,.09*s,.109),(-.013,.574,.108*s,.104),(.004,.504,.119*s,.113),(.009,.45,.116*s,.10)],16,k=29)
        lock(thigh,'182345',[(.01,.491,.117*s,.115),(.016,.449,.117*s,.114),(.016,.42,.117*s,.098)],16,k=29)
        lock(thigh,'6a85c3',[(0,.717,.182*s,.012),(0,.589,.214*s,.009),(.014,.45,.223*s,.011)],8)
        ball(thigh,navy,(0,.556,.219*s),(.081,.081,.029),12,8)
        ball(thigh,'3f527f',(0,.588,.238*s),(.081,.033,.014),12,7)
        ball(thigh,'ffcf76',(0,.571,.252*s),(.013,.013,.007),9,5,ink=.25)
        shin=10 if s<0 else 13
        # Kneecap follows the shin; a flexible gusset covers the flexed joint.
        ball(shin,navy,(.013,.4,.112*s),(.088,.083,.093),14,9,k=29)
        ball(shin,'455385',(.071,.406,.113*s),(.040,.066,.072),12,8,k=29)
        lock(shin,navy,[(.017,.422,s*.117,.085),(.016,.37,s*.114,.094),(.012,.316,s*.113,.084)],14,k=29)
        lock(shin,ivory,[(0,.147,s*.13,.062),(0,.229,s*.122,.064),(0,.248,s*.121,.071),(0,.275,s*.121,.06)],14)
        lock(shin,'d32c35',[(0,.227,s*.124,.065),(0,.238,s*.124,.065)],12,ink=.2)
        shoe=11 if s<0 else 14
        lock(shoe,'bd273b',[(0,.124,.128*s,.079),(-.012,.183,.128*s,.086),(-.011,.205,.128*s,.074)],14,k=29)
        for j in range(3):
            x=.028+j*.029
            lock(shoe,'fff9e6',[(x,.123-j*.014,.128*s-.067,.009),(x+.01,.201-j*.018,.128*s,.013),(x,.123-j*.014,.128*s+.067,.009)],8,ink=.27)
        lock(1,'fff8d8',[(.109,.836,s*.134,.009),(.125,.894,s*.087,.008),(.1,.911,s*.08,.003)],8)
    ball(2,gold,(-.234,1.421,0),(.013,.031,.041),10,6,k=28)
    lock(1,navy,[(0,.748,0,.143),(0,.8,0,.156),(0,.818,0,.142)],18,flat=.78,k=29)
    # Gleam on the compass clasp
    ball(1,'fffccc',(.162,1.071,-.009),(.005,.009,.008),9,6,ink=.14)
    finish('sol',-2)
def cub(stage):
    begin()
    big=stage>=2
    shade='3273c9' if big else blue
    sc=1.15 if big else 1
    y=1.285 if big else .662
    z=.202 if big else 0
    if stage>=3:
        sc=1.35 if stage==3 else 1.13
        y=2.286 if stage==3 else 1.849
        z=.059
        shade='435dbc' if stage==3 else 'f7f6ff'
    def orb(c,x,dy,d,rx,ry,rz,b=1,**kw):
        ball(b,c,(x*sc,y+dy*sc,z+d*sc),(rx*sc,ry*sc,rz*sc),**kw)
    def tip(c,ps,b=1,**kw):lock(b,c,[(x*sc,y+h*sc,z+d*sc,r*sc) for x,h,d,r in ps],**kw)
    orb(shade,0,0,0,.328,.275,.274,n=26,h=18)
    orb(ivory,0,-.119,.074,.301,.164,.217,n=22,h=12)
    for side in range(2):
        s=side*2-1
        ear=(11 if stage>2 else 8)+side
        def eye(key,p,sign=s):
            if key=='Blink':return (0,(y+.013*sc-p.y)*.96,0)
            if key=='Focus':return (0,((sign*p.x-.133*sc)*.36-.32*(p.y-y)),0)
            return (0,0,0)
        tip(shade,[(s*.159,.123,0,.121),(s*.224,.25,-.009,.119),(s*.293,.37,-.021,.066),(s*.336,.46,-.031,0)],ear,n=14,flat=.72)
        tip(navy,[(s*.18,.175,.069,.081),(s*.223,.26,.067,.083),(s*.313,.417,.004,0)],ear,flat=.48)
        tip('ff9b95',[(s*.18,.176,.093,.069),(s*.223,.257,.086,.063),(s*.297,.385,.024,0)],ear,flat=.5,ink=.25)
        for i in range(3):
            tip(ivory,[(s*.206,.139+i*.018,.085,.035),(s*(.24+.036*i),.265-i*.032,.115,0)],ear)
            tip(shade,[(s*.185,.035-i*.065,-.038,.12),(s*.316,.050-i*.083,-.064,.076),(s*(.429-i*.019),.13-i*.108,-.148,0)])
            tip(ivory,[(s*.19,-.092-i*.041,.142,.067),(s*.278,-.070-i*.056,.12,.064),(s*(.412-.026*i),-.014-i*.085,.088,0)])
            tip(navy,[(s*.011,.229-i*.053,.141+i*.048,.025),(s*.082,.236-i*.05,.123+i*.05,.024),(s*(.231-i*.027),.144-i*.031,.139+i*.036,0)],ink=0)
        for i in range(2):
            tip(navy,[(s*.294,-.076-i*.056,.181,.017),(s*.235,-.065-i*.055,.217,.020),(s*.151,-.094-i*.051,.269,0)],ink=.15)
        tilt=s*(.42 if big else .12)
        orb(black,s*.134,.022,.236,.107,.107,.034,tilt=tilt,m=eye,ink=.3,n=18)
        orb('fffbf2',s*.134,.011,.242,.1,.098,.035,tilt=tilt,m=eye,ink=0,n=18)
        for c,r,d,h_,w in [(black,.069,.268,.01,.086),('bf5c15',.060,.277,.005,.078),('ffbd29',.054,.284,-.018,.049),('ffed7d',.041,.287,-.037,.026),(black,.032,.291,.02,.059)]:
            orb(('39eaf9' if c=='ffbd29' else '198aba' if c=='bf5c15' else c) if stage==4 else c,s*.116,h_,d,r,w,.013,n=16,h=8,m=eye,ink=0,k=27)
        orb('ffffff',s*.092,.061,.306,.022,.025,.008,m=eye,ink=0,k=27)
        orb('ffffff',s*.147,-.024,.303,.009,.012,.005,m=eye,ink=0,k=27)
        tip(navy,[(s*.041,.073,.276,.009),(s*.137,.137,.233,.021),(s*.245,.153,.163,0)],m=eye,ink=.18)
    # Independent jaw and tongue, fixed upper fangs.
    def jaw(key,p):
        return (0,min(0,p.y-y+.147*sc)*1.85,.009) if key=='Call' else (0,0,0)
    orb('551f39',0,-.162,.278,.077,.028,.019,m=jaw,ink=.28)
    orb('f07978',0,-.173,.293,.043,.012,.005,m=jaw,ink=0)
    for s in (-1,1):
        orb(ivory,.051*s,-.116,.264,.091,.050,.043,ink=.27)
        tip('fff9ec',[(s*.057,-.14,.296,.014),(s*.050,-(.205 if big else .176),.297,0)],ink=.3)
    orb(navy,0,-.088,.304,.043,.023,.017,ink=.4)
    orb('ffffff',-.013,-.080,.32,.010,.005,.002,ink=0)
    tip(gold,[(0,.125,.257,.004),(-.034,.233,.245,.04),(.023,.225,.242,.036),(.073,.429 if big else .356,.18,0)],b=10,flat=.68,k=28)
    tip('fff49e',[(-.036,.212,.267,.003),(-.011,.249,.261,.011),(.06,.392 if big else .34,.196,0)],b=10,ink=0)
    # Pointed mane and split temple horns.
    for s in [-1,1]:
        if big:
            for i in range(6):
                c=['6edffe','dfe7ff','ffc22c'][stage-2]
                tip(c if i%2==0 else ('fff4a2' if stage==4 else shade),[(s*.153,.143-.042*i,-.079,.133),(s*.29,.224-.066*i,-.162,.121),(s*.42,.29-.094*i,-.268,.077),(s*(.48+.031*sin(i)),.467-.137*i,-.43,0)],n=11)
            for i in range(3):
                tip(ivory,[(s*.115,-.102-.019*i,.261,.004),(s*.261,-.081-.052*i,.30,.005),(s*.453,-.121-.063*i,.243,.001)],ink=.11)
        if stage>=3:
            tip(gold,[(s*.11,.179,.16,.069),(s*.196,.33,.099,.079),(s*.143,.352,.127,.042),(s*.235,.572,.021,0)],k=28)
            tip(ivory,[(s*.08,-.202,.087,.112),(s*.072,-.303,.139,.091),(s*.018,-.422,.228,0)])
    if stage>=3:
        if stage==4:
            tip('46f4ff',[(0,.108,.269,0),(0,.219,.273,.038),(0,.342,.201,0)],n=6,k=28)
        guardian(stage)
        return
    for i in range(3):
        for s in [-1,1]:
            tip(navy,[(0,.152-i*.081,-.212-i*.018,.033),(s*.104,.18-i*.082,-.198-i*.016,.032),(s*.222,.112-i*.064,-.164,0)],ink=.16)
            tip(ivory,[(s*.086,-.198,.14,.071),(s*.09,-.286,.174,.041),(s*(.049+i*.033),-.344+i*.026,.184,0)])
    # shoulder blades, haunches, cuffs and pads
    ball(0,shade,(0,.735 if big else .303,-.072),(.275,.43,.368) if big else (.206,.206,.18),18,12)
    if big:ball(0,shade,(0,.963,.07),(.282,.364,.264),16,10)
    ball(0,ivory,(0,.8 if big else .29,.205 if big else .098),(.18,.325,.151) if big else (.146,.159,.10))
    for i in range(2):
        s=2*i-1
        for front in [True,False]:
            b=(2 if front else 4)+i
            x=s*((.248 if front else .203) if big else (.162 if front else .115))
            d=(.31 if front else -.30) if big else (.137 if front else -.053)
            Y=(.136 if big else (.133 if front else .091))
            if big:
                lock(b,shade,[(x,1.04 if front else .8,d*.65,.10),(x,.81 if front else .65,d,.165),(x,.51,-.14 if front else -.40,.096),(x,.19,d,.096)],12)
                ball(b,navy,(x,.282,d*.62),(.126,.069,.132))
                ball(b,gold,(x,.255,d*.69),(.126,.034,.134))
            else:ball(b,shade,(x,.254 if front else .163,.01),(.094,.133,.094))
            scale=1.47 if big else 1.
            ball(b,shade,(x,Y,d),(.106*scale,.094*scale,.105*scale))
            if not big:ball(b,ivory,(x,Y-.018,d+.039),(.104,.078,.088),16,9,ink=.45)
            for j in (-1,0,1):
                X=x+j*.057*scale
                ball(b,ivory,(X,Y-.017,d+.055*scale),(.045*scale,.058*scale,.061*scale),9,6,ink=.48)
                if big:lock(b,'fff7dc',[(X,Y-.019,d+.092*scale,.022*scale),(X,Y-.064*scale,d+.149*scale,0)],7,ink=.45)
        if big:
            for j in range(4):
                lock(0,frost if j%2 else navy,[(s*.168,1.049-j*.09,-.03,.123),(s*.32,1.15-j*.109,-.256,.096),(s*(.54-j*.051),1.40-j*.164,-.49,0)])
    ball(0,red,(0,y-.283*sc,z),(.264*sc,.059*sc,.234*sc),18)
    ball(0,'922143',(0,y-.30*sc,z),(.239*sc,.059*sc,.207*sc))
    ball(0,gold,(0,y-.34*sc,z+.235*sc),(.051,.05,.032))
    for j in (-1,1):
        lock(7,red,[(0,y-.25,-.12,.052),(.11*j,y-.278,-.29,.058),(.17*j,y-.268,-.47,.043),(.256*j,y-.285,-.56,0)],flat=.38)
    Y=.75 if big else .26
    lock(6,shade,[(0,Y,-.13,.049),(.017,Y-.066,-.302,.056),(.08,Y-.071,-.41,.052),(.203,Y-.045,-.49,.05),(.29,Y+.02,-.509,.045),(.365,Y+.21,-.441,.034)])
    lock(6,navy,[(.08,Y-.071,-.41,.053),(.15,Y-.055,-.453,.056),(.184,Y-.05,-.48,.054)],ink=.2)
    if not big:
        for j in range(2):
            for s in [-1,1]:
                lock(0,navy,[(0,.385-.075*j,-.261,.012),(s*.079,.403-.075*j,-.245,.022),(s*.17,.356-.076*j,-.177,0)],ink=.18)
    lock(6,gold,[(.34,Y+.13,-.45,.02),(.48,Y+.31,-.42,.085),(.38,Y+.3,-.424,.056),(.53,Y+.549,-.38,0)],flat=.6)
    for j in range(2):
        s=2*j-1
        for l in range(2):
            Y=(.786-l*.126) if big else (.312-l*.064)
            X=.248 if big else .163
            ball(2+j,navy,(X*s,Y,.24 if big else .024),(.155,.045,.138) if big else (.094,.017,.094),12,6,ink=.18)
    finish('pal%d'%stage,stage*1.4-2)
def guardian(stage):
    last=stage==4
    coat='f6f5ff' if last else '3758bd'
    metal='283780' if last else '192952'
    light='aeffff' if last else 'ffbe30'
    level=1.53 if last else 1.95
    broad=.34 if last else .584
    # Chest taper, mantle and split armored skirt
    def torso(rows,c,b=0):
        rings(b,c,[[(cos(a*pi/12)*x,h,sin(a*pi/12)*d) for a in range(24)] for h,x,d in rows],k=29)
    torso([(.69,.237,.181),(.93,.277,.234),(level-.39,broad*.83,.29),(level-.12,broad+.079,.34),(level+.06,broad*.95,.29),(level+.15,.23,.23)],coat)
    torso([(.91,.309,.238),(.977,.32,.26),(1.115,.302,.25)],metal)
    torso([(.982,.331,.27),(1.02,.33,.269)],gold)
    ball(0,'351e38',(0,1.,.27),(.102,.102,.042))
    ball(0,gold,(0,1.,.303),(.08,.08,.038),k=28)
    for i in range(2):
        s=i*2-1;arm=2+i;leg=4+i
        for j in range(4):
            x=(.09+j*.084)*s
            lock(0,ivory if j%2 else 'e1e7ff',[(x,level+.132,.156,.125),(x,level-.076,.29,.101),(x*.69,level-.50+.069*j,.359-j*.025,0)],10)
        lock(0,metal,[(s*.41,level+.063,.08,.145),(s*.26,level-.183,.319,.089),(0,level-.32,.371,.04)],11)
        lock(0,gold,[(s*.419,level+.064,.18,.05),(s*.254,level-.146,.411,.038),(0,level-.274,.438,.02)],10,k=28)
        # shoulder shells, claw gauntlets, curled digits
        x=broad*s
        lock(arm,coat,[(x,level,.0,.198),(x*1.18,level-.393,0,.149),(x*1.12,level-.853,.157,.104)],14)
        ball(arm,metal,(x,level,0),(.268,.242,.293),16,11)
        for j in range(3):
            lock(arm,gold if j==0 else metal,[(x,level+.105-j*.11,.051,.176),(x+s*.242,level+.171-j*.15,0,.133),(x+s*(.433-j*.027),level+.32-j*.183,-.097,0)],9,k=28 if j==0 else 29)
        X=x*1.17
        for h,r,c in [(.398,.185,metal),(.451,.223,gold),(.556,.224,'f3a332' if not last else metal),(.668,.194,gold),(.724,.168,navy)]:
            lock(arm,c,[(X,level-h+.075,.064,r*.93),(X,level-h,.088,r),(X,level-h-.044,.099,r*.88)],14,k=28 if c==gold else 29)
        ball(arm,metal,(X,level-.766,.131),(.171,.172,.153))
        for j in range(4):
            t=X+s*(j-1.5)*.076
            lock(arm,gold,[(t,level-.701,.212,.047),(t,level-.8,.255,.052),(t,level-.864,.211,.042)],8,k=28)
            lock(arm,ivory,[(t,level-.84,.236,.034),(t,level-.932,.197,0)],7)
        # Greaves and padded toes
        x=(.15 if last else .26)*s
        lock(leg,coat,[(x,.907,0,.15),(x,.687,-.035,.175),(x,.45,.025,.127),(x,.119,0,.128)],15)
        lock(leg,metal,[(x,.53,.02,.149),(x,.31,.025,.167),(x,.154,.015,.142)],14)
        lock(leg,gold,[(x,.48,.02,.159),(x,.435,.018,.164)],14,k=28)
        ball(leg,metal,(x,.122,.075),(.169,.129,.221))
        for j in [-1,0,1]:
            ball(leg,ivory,(x+.086*j,.091,.226),(.065,.083,.105),10,7)
            lock(leg,gold,[(x+.086*j,.1,.294,.031),(x+.094*j,.033,.384,0)],8)
        if last:
            lock(0,navy,[(.131*s,1.,-.163,.133),(.32*s,.63,-.231,.102),(.49*s,.189,-.39,0)],flat=.52)
        for j in range(4):
            lock(7+i,'b8f6ff' if last else 'f2f2ff',[(s*.22,level-.08*j,-.28,.114),(s*.805,level+.19-.159*j,-.53,.176),(s*(1.53-.135*j),level+1.04-.327*j,-.827,0)],flat=.45)
            lock(7+i,'5488ed' if last else navy,[(s*.42,level+.065-.124*j,-.366,.056),(s*.924,level+.37-.201*j,-.489,.078),(s*(1.42-.14*j),level+.91-.318*j,-.768,0)])
        if last:
            ball(13+i,gold,(.50*s,.986,.152),(.216,.243,.205),14,9,k=28)
    lock(0,gold,[(0,level-.04,.357,0),(0,level-.24,.426,.121),(0,level-.44,.378,0)],6,k=28)
    lock(0,'50eeff',[(0,level-.086,.453,0),(0,level-.22,.505,.062),(0,level-.39,.449,0)],6,k=28)
    lock(6,coat,[(0,level-.586,-.162,.079),(.3,.735,-.623,.078),(.704,.668,-.568,.067),(.815,.946,-.369,.05)],10)
    lock(6,gold,[(.78,.894,-.41,.033),(.87,1.08,-.362,.074),(.78,1.04,-.386,.051),(.894,1.338,-.401,0)],7)
    r=1.22 if last else 1.47
    h=1.4 if last else 1.75
    b=15 if last else 9
    for j in range(16):
        a=pi*j/8
        def point(angle,rad,w):return (sin(angle)*rad,h+cos(angle)*rad,-.537,w)
        lock(b,gold,[point(a-.155,r,.038),point(a,r+.018,.048),point(a+.155,r,.027)],7,k=28)
        lock(b,light,[point(a,r*.89,0),point(a,r,.053),point(a,r*1.103,0)],6,k=28)
    if last:ball(9,'6cfcff',(0,2.28,-.147),(.109,.111,.105),k=28)
    finish('pal%d'%stage,3+4*(stage-3))
hero();cub(1);cub(2);cub(3);cub(4)
giwa_ink.export(bpy.context.scene.objects,root/'game/art/thunder.bin')
if '--' in sys.argv:bpy.ops.wm.save_as_mainfile(filepath=sys.argv[sys.argv.index('--')+1])
