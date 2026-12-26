"""From repo root: python3 agents/assets/forest_plate.py OUTPUT.png (Pillow).
Original 2D silhouette studies only. Each row shares a metre scale.
"""
import math
import random
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

rng = random.Random(732)
u = rng.uniform
S = 3
paper = Image.new('RGB', (1600*S, 900*S), '#10191d')
d = ImageDraw.Draw(paper)
ink = '#152125'
gold = '#e7c888'


def line(points, color=ink, width=1):
    d.line([(x*S,y*S) for x,y in points], color, max(1,round(width*S)), joint='curve')


def poly(points, color=ink):
    d.polygon([(x*S,y*S) for x,y in points], color)


def text(x,y,value,size,body=False):
    name = 'Cormorant-Medium' if body else 'Cinzel-Bold'
    font = ImageFont.truetype('references/fonts/'+name+'.ttf', size*S)
    d.text((x*S,y*S),value,fill='#eee6d1' if body else gold,font=font,anchor='lm')


def field(top,ground):
    for y in range(top,ground+1):
        t = (y-top)/(ground-top)
        v = int(76+104*t**.7)
        line([(38,y),(1562,y)],(v-16,v+8,v+13),1.1)
    for x in range(38,1562,2):
        for _ in range(3):
            h = u(1,8)
            line([(x,ground),(x+u(-4,4),ground-h)],ink,.7)
    for x in (546,1054):
        line([(x,top),(x,ground)],'#435558',.7)


def traveller(x,y,h):
    def local(a,b): return x+a*h,y-b*h
    poly([local(a,b) for a,b in [(-.18,.23),(-.12,.76),(-.065,.82),(-.06,.95),(0,1),(.071,.94),(.075,.82),(.13,.75),(.16,.25)]], '#392823')
    for s in (-1,1):
        line([local(.05*s,.4),local(.082*s,0)],'#392823',h*.072)
    line([local(-.15,.35),local(-.12,.76),local(-.06,.82),local(-.06,.95),local(0,1)],gold,1.3)


def twig(x,y,angle,length,w,depth):
    for i in range(5):
        angle += u(-.44,.44)
        X,Y = x+math.cos(angle)*length/5,y+math.sin(angle)*length/5
        line([(x,y),(X,Y)],ink,w*(1-i*.16))
        if depth and i in (1,3,4):
            twig(X,Y,angle+rng.choice([-1,1])*u(.38,1.1),length*u(.28,.56),w*.35,depth-1)
        x,y = X,Y


def pine(x,h,wide=False,dead=False):
    y = 460
    r = 16 if wide else 8
    def spine(t): return x+(12 if wide else -5)*math.sin(t*6)+t*(32 if dead else 0)
    for i in range(100):
        t = i/100
        line([(spine(t),y-h*t),(spine(t+.01),y-h*(t+.01))],ink,r*2*(1-t)**.77+1)
    for s in (-1,1):
        poly([(x,y-r*4),(x+s*r*1.5,y-10),(x+s*r*4,y),(x,y)])
        for _ in range(15):
            t = u(.1,.77)
            twig(spine(t),y-h*t,s*u(-.85,.27)+(math.pi if s<0 else 0),u(9,79 if dead else 29),u(1,5),3 if dead else 1)
        if dead: continue
        for i in range(58):
            t = u(.53 if wide else .22,1)
            a,b = spine(t),y-h*t
            reach = (172 if wide else 84)*min(1,((1-t)*3)**.68)*u(.42,1)
            rise = reach*(u(.13,.42) if wide else u(-.51,.04))
            for j in range(25):
                q = j/24
                X,Y = spine(t)+s*q*reach,y-h*t-rise*q+reach*.11*math.sin(q*math.pi)
                line([(a,b),(X,Y)],ink,reach*.044*(1-q)+.5)
                if q>.13 and rng.random()<.81:
                    for _ in range(6):
                        L = u(3,22)*min(1,reach/25)
                        dx,dy = s*L*u(.1,1.1),L*u(-1,.25) if wide else L*u(-.35,1.4)
                        poly([(X,Y),(X+dx,Y+dy),(X+s*3,Y+3)])
                        for k in range(6):
                            f = u(.2,1)
                            p,v = X+dx*f,Y+dy*f
                            line([(p,v),(p+u(-3,4),v+u(-4,6))],ink,.6)
                a,b = X,Y


def brush(x,height,thorn):
    for i in range(95):
        a = x+u(-95,95)
        b = 810
        drift = u(-87,87)
        h = height*u(.26,1)*(1-abs(a-x)*.002)
        bend = u(-52,52)
        start = a
        color = rng.choice(['#2f2626','#453332','#1b2022']) if thorn else ink
        for j in range(1,20):
            t = j/19
            X = start+drift*t+bend*math.sin(t*3.14)+u(-2,2)
            Y = 810-h*math.sin(t*(2.38 if thorn else 1.65))+u(-3,3)
            line([(a,b),(X,Y)],color,4-3.5*t)
            sign = rng.choice([-1,1])
            if thorn:
                poly([(a,b),(a+sign*u(4,13),b-u(3,12)),(X,Y)],color)
                if j%5==0: twig(a,b,-1.55+sign*.8,u(13,37),1.7,1)
            else:
                for _ in range(9):
                    p,v = a+u(-12,12),b+u(-9,9)
                    c = rng.choice(['#354540','#243631','#192927','#53624a'])
                    poly([(p,v),(p-3,v-6),(p+sign*9,v-u(7,14)),(p+4,v-2)],c)
            a,b = X,Y


def windfall():
    poly([(83,810),(122,780),(125,725),(135,748),(143,701),(148,736),(159,722),(168,751),(180,734),(184,784),(215,810)])
    for _ in range(24):
        x = u(126,179)
        line([(x,782),(x+u(-5,5),u(716,750))],'#58463a',u(.5,2))
    poly([(185,779),(201,728),(223,741),(208,725),(440,781),(460,810),(322,810)])
    for _ in range(14):
        x = u(240,428)
        twig(x,737+(x-240)*.23,u(-1.9,-.1),u(17,72),u(2,8),2)
    for _ in range(150):
        x = u(222,434)
        y = 730+(x-222)*.23+u(-4,7)
        line([(x,y),(x+u(1,12),y+u(0,5))],rng.choice(['#374539','#677251']),u(1,4))


text(38,41,'The Dark Forest',35)
text(546,42,'I    /    Crown and deadwood',24,True)
text(1220,42,'Gold edge   /   1.8 m traveller',23,True)
field(80,460)
field(582,810)
pine(287,354)
pine(800,368,True)
pine(1280,284,dead=True)
windfall()
brush(795,94,False)
brush(1305,189,True)
# Trim leaf sprays at the ground plane, clear of the captions.
d.rectangle((0,811*S,1600*S,900*S),fill='#10191d')
for x in (436,991,1487): traveller(x,460,18)
for x in (490,1002,1521): traveller(x,810,126)
for i,(title,note) in enumerate([
    ('A    /    Spire pine','35 m     •     Narrow trunks along the pursuit route'),
    ('B    /    Vault pine','37 m     •     High, spreading cover over clearings'),
    ('C    /    The snag','28 m     •     A bare landmark above the mist'),
    ('D    /    Windfall','Split stump and fallen bole     •     Low edge'),
    ('E    /    Holly bank','Waist-high cover     •     Sightline stays open'),
    ('F    /    Thorn brake','Interlocked canes     •     Closed route')]):
    x,y = 53+i%3*508,492 if i<3 else 841
    text(x,y,title,22)
    text(x,y+30,note,22,True)
text(546,558,'II    /    Ground obstacles at seven times the scale',21,True)
output = Path(sys.argv[1])
output.parent.mkdir(parents=True,exist_ok=True)
paper.resize((1600,900),Image.Resampling.LANCZOS).save(output)
