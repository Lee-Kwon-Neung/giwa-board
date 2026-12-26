import bpy,sys,math,bmesh,os
from pathlib import Path
from math import sin,cos,pi
from mathutils import Vector as V
root=Path(__file__).resolve().parent.parent
sys.path.insert(0,str(root/'tools'))
import giwa_ink
bpy.ops.wm.read_factory_settings(use_empty=True)
navy='20244e'; blue='4789e6'; frost='99ebff'; ivory='fff2de'; gold='ffbc26'; black='211831'; red='e83b3f'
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
    if name in ('pal1','pal2'):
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
        for j in range(3):
            x=.04+.026*j
            lock(11 if s<0 else 14,ivory,[(x,.161-j*.009,s*.128-.05,.006),(x+.009,.183-j*.008,s*.128,.007),(x,.161-j*.009,s*.128+.05,.006)],6,ink=.24)
        lock(1,'ff9230',[(.063,.823,s*.144,.004),(.126,.876,s*.093,.014),(.123,.910,s*.070,.001)],8)
        for j in range(3):
            ball(1,ivory,(.133,.864+.028*j,s*.075),(.012,.007,.013),7,4,ink=.2)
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
    finish('sol',-2)
def cub(stage):
    begin()
    big=stage==2
    shade='3273c9' if big else blue
    sc=1.15 if big else 1
    y=1.285 if big else .662
    z=.202 if big else 0
    def orb(c,x,dy,d,rx,ry,rz,b=1,**kw):
        ball(b,c,(x*sc,y+dy*sc,z+d*sc),(rx*sc,ry*sc,rz*sc),**kw)
    def tip(c,ps,b=1,**kw):lock(b,c,[(x*sc,y+h*sc,z+d*sc,r*sc) for x,h,d,r in ps],**kw)
    orb(shade,0,0,0,.328,.275,.274,n=26,h=18)
    orb(ivory,0,-.119,.074,.301,.164,.217,n=22,h=12)
    for side in range(2):
        s=side*2-1
        ear=8+side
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
        tilt=s*(.38 if big else .19)
        orb(black,s*.134,.022,.236,.107,.107,.034,tilt=tilt,m=eye,ink=.3,n=18)
        orb('fffbf2',s*.134,.011,.242,.1,.098,.035,tilt=tilt,m=eye,ink=0,n=18)
        for c,r,d,h_,w in [(black,.069,.268,.01,.086),('bf5c15',.060,.277,.005,.078),('ffbd29',.054,.284,-.018,.049),('ffed7d',.041,.287,-.037,.026),(black,.032,.291,.02,.059)]:
            orb(c,s*.116,h_,d,r,w,.013,n=16,h=8,m=eye,ink=0,k=27)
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
    tip(gold,[(0,.125,.257,.004),(-.034,.233,.245,.04),(.023,.225,.242,.036),(.073,.429 if big else .356,.18,0)],b=10,flat=.68)
    tip('fff49e',[(-.036,.212,.267,.003),(-.011,.249,.261,.011),(.06,.392 if big else .34,.196,0)],b=10,ink=0)
    # shoulder blades, haunches, cuffs and pads
    ball(0,shade,(0,.735 if big else .303,-.072),(.275,.43,.368) if big else (.206,.206,.18),18,12)
    if big:ball(0,shade,(0,.963,.07),(.282,.364,.264),16,10)
    ball(0,ivory,(0,.8 if big else .29,.205 if big else .098),(.18,.325,.151) if big else (.146,.159,.10))
    for i in range(2):
        s=2*i-1
        for front in [True,False]:
            b=(2 if front else 4)+i
            x=s*((.248 if front else .203) if big else (.211 if front else .112))
            d=(.31 if front else -.30) if big else (.081 if front else .075)
            Y=(.136 if big else (.249 if front else .091))
            if big:
                lock(b,shade,[(x,1.04 if front else .8,d*.65,.10),(x,.81 if front else .65,d,.165),(x,.51,-.14 if front else -.40,.096),(x,.19,d,.096)],12)
                ball(b,navy,(x,.282,d*.62),(.126,.069,.132))
                ball(b,gold,(x,.255,d*.69),(.126,.034,.134))
            else:ball(b,shade,(x,.331 if front else .163,.01),(.092,.117,.094))
            scale=1.47 if big else 1.
            ball(b,shade,(x,Y,d),(.106*scale,.094*scale,.105*scale))
            for j in (-1,0,1):
                X=x+j*.057*scale
                ball(b,ivory,(X,Y-.017,d+.055*scale),(.045*scale,.058*scale,.061*scale),9,6,ink=.48)
                if big or front:lock(b,'fff7dc',[(X,Y-.019,d+.092*scale,.022*scale),(X,Y-.064*scale,d+.149*scale,0)],7,ink=.45)
        if big:
            for j in range(4):
                lock(0,frost if j%2 else navy,[(s*.168,1.049-j*.09,-.03,.123),(s*.32,1.15-j*.109,-.256,.096),(s*(.54-j*.051),1.40-j*.164,-.49,0)])
    ball(0,red,(0,y-.263*sc,z),(.272*sc,.077*sc,.236*sc),18)
    ball(0,'922143',(0,y-.30*sc,z),(.239*sc,.059*sc,.207*sc))
    ball(0,gold,(0,y-.31*sc,z+.224*sc),(.051,.05,.032))
    for j in (-1,1):lock(7,red,[(0,y-.25,-.12,.06),(.19*j,y-.24,-.34,.067),(.33*j,y-.20,-.62,.041),(.408*j,y-.24,-.71,0)],flat=.38)
    Y=.75 if big else .26
    lock(6,navy,[(0,Y,-.13,.044),(.05,Y-.084,-.41,.052),(.28,Y+.02,-.509,.045),(.365,Y+.21,-.441,.034)])
    lock(6,gold,[(.34,Y+.13,-.45,.02),(.48,Y+.31,-.42,.085),(.38,Y+.3,-.424,.056),(.53,Y+.549,-.38,0)],flat=.6)
    finish('pal%d'%stage,stage*1.4-2)
def armor(stage):
    begin()
    last=stage==4
    Y=1.57 if last else 1.99
    for i in range(2):
        s=i*2-1
        for j in range(4):
            x=s*((.32 if last else .58)+j*.087)
            lock(2+i,navy,[(x,Y-.13,-.07,.164),(x+s*.146,Y+.118-j*.092,-.17,.125),(x+s*.48,Y+.445-j*.103,-.29,0)],8,flat=.65)
            lock(2+i,gold if j%2==0 else frost,[(x,Y-.091,.075,.06),(x+s*.169,Y+.128-j*.092,-.046,.06),(x+s*.406,Y+.38-j*.103,-.218,0)],8,flat=.68)
        for j in range(5):
            h=Y+.06-.147*j
            lock(7+i,ivory if last else blue,[(.22*s,h,-.24,.131),(.83*s,h+.33,-.55,.173),((1.62-.16*j)*s,h+.96-.15*j,-.83,0)],flat=.5)
            lock(7+i,gold,[(.72*s,h+.24,-.42,.045),((1.50-.153*j)*s,h+.956-.157*j,-.719,0)])
    for j in range(8):
        a=pi*j/4
        x=sin(a)*(1.27 if last else 1.55);h=(1.4 if last else 1.75)+cos(a)*(1.27 if last else 1.55)
        lock(15 if last else 9,gold,[(x,h-.15,-.48,0),(x,h,-.48,.062),(x,h+.15,-.48,0)],6)
    finish('pal%d'%stage,3+4*(stage-3))
hero();cub(1);cub(2);armor(3);armor(4)
giwa_ink.export(bpy.context.scene.objects,root/'game/art/thunder.bin')
if '--' in sys.argv:bpy.ops.wm.save_as_mainfile(filepath=sys.argv[sys.argv.index('--')+1])
