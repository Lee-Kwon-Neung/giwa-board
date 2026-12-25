#!/usr/bin/env python3
"""주인공 얼굴 네 칸: 보통, 깜빡임, 외침, 신남. python tools/face.py (Pillow 필요)"""
from PIL import Image, ImageDraw
import os
S=4; N=256; W=N*S; INK=(28,16,30,255)
out=Image.new('RGBA',(N*4,N))
def line(d,p,w,c=INK):
    p=[(x*W,y*W) for x,y in p]; d.line(p,fill=c,width=int(w*W),joint='curve')
    for x,y in p: r=w*W/2; d.ellipse([x-r,y-r,x+r,y+r],fill=c)
def poly(d,p,c): d.polygon([(x*W,y*W) for x,y in p],fill=c)
for k in range(4):
    im=Image.new('RGBA',(W,W)); d=ImageDraw.Draw(im)
    for s in (-1,1):
        X=lambda q:.5+s*q
        if k==1: line(d,[(X(.11),.475),(X(.19),.505),(X(.29),.48)],.02)
        elif k==3: line(d,[(X(.1),.5),(X(.19),.435),(X(.3),.49)],.024)
        else:
            top=.385 if k!=2 else .36; bot=.555 if k!=2 else .57
            poly(d,[(X(.1),top+.035),(X(.2),top),(X(.3),top+.01),(X(.305),bot-.05),(X(.22),bot),(X(.125),bot-.015)],(255,253,246,255))
            cx=X(.2); r=.052 if k!=2 else .036; cy=.475
            d.ellipse([(cx-r)*W,(cy-r*1.35)*W,(cx+r)*W,(cy+r*1.35)*W],fill=(178,98,38,255)); d.ellipse([(cx-r*.55)*W,(cy-r*.75)*W,(cx+r*.55)*W,(cy+r*.75)*W],fill=INK); q=.017
            d.ellipse([(cx+.012)*W,(cy-.05)*W,(cx+.012+q*1.6)*W,(cy-.05+q*1.6)*W],fill=(255,255,255,255))
            line(d,[(X(.085),top+.05),(X(.19),top-.002),(X(.3),top+.008),(X(.335),top+.05)],.026); line(d,[(X(.14),bot),(X(.24),bot-.002)],.009)
        b=[(X(.075),.335),(X(.2),.275),(X(.33),.29)] if k!=2 else [(X(.07),.345),(X(.2),.25),(X(.32),.225)]
        line(d,b,.03,(38,46,78,255))
    line(d,[(.493,.635),(.512,.645)],.011)
    if k==2: poly(d,[(.4,.7),(.6,.7),(.57,.83),(.5,.86),(.43,.83)],INK); poly(d,[(.45,.8),(.5,.775),(.55,.8),(.53,.83),(.47,.83)],(226,96,84,255)); poly(d,[(.42,.71),(.58,.71),(.57,.735),(.43,.735)],(255,253,246,255))
    elif k==3: poly(d,[(.385,.69),(.5,.715),(.615,.69),(.58,.79),(.5,.82),(.42,.79)],INK); poly(d,[(.4,.7),(.5,.722),(.6,.7),(.59,.735),(.5,.752),(.41,.735)],(255,253,246,255))
    else: line(d,[(.4,.715),(.47,.738),(.56,.725),(.62,.69)],.015)
    # 콧등에 붙인 반창고
    b=[(.415,.555),(.585,.535),(.59,.585),(.42,.605)]; poly(d,b,(248,226,180,255)); line(d,b+b[:1],.008); line(d,[(.465,.55),(.47,.6)],.005); line(d,[(.535,.541),(.54,.591)],.005)
    out.paste(im.resize((N,N),Image.LANCZOS),(k*N,0))
out.save(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','game','art','face.png'))
