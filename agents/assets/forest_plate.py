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
    for x in ((546,1054) if top == 80 else (419,800,1181)):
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
    if thorn:
        poly([(x-151,810),(x-151,725),(x-60,678),(x+62,705),(x+151,690),(x+151,810)],'#100f15')
        for i in range(44):
            a = x+u(-150,150)
            tip = a+u(-38,38)
            y = u(601,690)
            poly([(a-11,760),(tip,y),(a+10,753)],'#130f17')
            poly([(a,721),(tip+u(-31,31),y+11),(a+5,735)],'#100e14')
    for i in range(140 if thorn else 70):
        a = x+(u(-145,145) if thorn else rng.choice([-81,66])+u(-32,32))
        b = 810
        drift = u(-32,32) if thorn else u(-17,17)
        h = height*u(.26,1)*(1-abs(a-x)*.002)
        bend = u(-21,21) if thorn else u(-11,11)
        start = a
        color = rng.choice(['#170f17','#2a1e20','#0c1013']) if thorn else ink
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
# Reuse transparent studies for the projected fog comparison.
def study(fn):
    global d
    layer = Image.new('RGBA', (500*S,811*S))
    d = ImageDraw.Draw(layer)
    fn()
    d = ImageDraw.Draw(paper)
    return layer.crop((0,576*S,500*S,811*S))


def bracken():
    line([(123,807),(187,786),(245,790),(365,804)],'#392c22',10)
    for i in range(78):
        x = u(155,335)
        reach = u(-76,76)
        height = u(46,93)
        color = rng.choice(['#283833','#47523a','#23332c','#696442','#364935'])
        prev = (x,810)
        for j in range(1,21):
            t = j/20
            a,b = x+reach*t**1.6,810-height*math.sin(t*1.96)
            line([prev,(a,b)],color,1.6-t)
            if j>4:
                for sign in (-1,1):
                    w = sign*(1-t)*u(10,22)
                    poly([(a,b),(a+w,b-6+reach*w*.006),(a+reach*.04,b-3)],color)
            prev = a,b


layers = [study(windfall),study(lambda: brush(250,60,False)),
          study(lambda: brush(250,177,True)),study(bracken)]
for i,layer in enumerate(layers):
    if not i:
        layer = layer.resize((390*S,round(235*.78*S)))
    paper.paste(layer,((222+381*i)*S-layer.width//2,811*S-layer.height),layer)
# Uneven spire grouping behind the specimen.
for x,h in [(103,234),(151,195),(375,263)]:
    layer = Image.new('RGBA',paper.size)
    d = ImageDraw.Draw(layer)
    pine(x,h)
    layer = layer.crop(((x-88)*S,80*S,(x+88)*S,460*S))
    mask = layer.getchannel('A').point(lambda v: v*.38)
    paper.paste(layer,((x-88)*S,80*S),mask)
d = ImageDraw.Draw(paper)
# Trim leaf sprays at the ground plane, clear of the captions.
d.rectangle((0,811*S,1600*S,900*S),fill='#10191d')
for x in (436,991,1487): traveller(x,460,18)
for x in (396,766,1521): traveller(x,810,126)
for i,(title,note) in enumerate([
    ('A    /    Spire pine','35 m     •     Narrow trunks along the pursuit route'),
    ('B    /    Vault pine','37 m     •     High, spreading cover over clearings'),
    ('C    /    The snag','28 m     •     A bare landmark above the mist'),
    ('D    /    Windfall','Broken edge   •   Hoof prints in mud'),
    ('E    /    Holly bank','Broken runs   •   Open sightline'),
    ('F    /    Thorn brake','Continuous wall   •   No passage'),
    ('G    /    Bracken','1.3 m   •   Passable hiding cover')]):
    x,y = (53+i*508,492) if i<3 else (53+(i-3)*381,841)
    text(x,y,title,22)
    text(x,y+30,note,22,True)
text(546,558,'II    /    Ground obstacles at seven times the scale',21,True)
output = Path(sys.argv[1])
output.parent.mkdir(parents=True,exist_ok=True)
paper.resize((1600,900),Image.Resampling.LANCZOS).save(output)

# Matched angular size at the default vertical FOV. Flat atmospheric
# attenuation only; not a preview of volumetric lighting or gameplay.
paper = Image.new('RGB',paper.size,'#10191d')
d = ImageDraw.Draw(paper)
text(42,53,'Reading the path',34)
text(660,54,'Silhouette projection    /    75° vertical field    /    simulated fog   0.008',24,True)
for x,name in [(230,'E   /   Holly'),(721,'G   /   Bracken'),(1230,'F   /   Thorns')]:
    text(x,123,name,23)
for dist,base in [(9,415),(40,715)]:
    ppm = 450/(dist*math.tan(math.radians(37.5)))
    print(dist, 'm, pixels per metre:',ppm)
    for y in range(base-235,base+1):
        v = round(130-(base-y)*.28)
        line([(38,y),(1562,y)],(v-20,v+6,v+9),1.1)
    for x in range(41,1550,45):
        a = x+u(-19,19)
        line([(a,base),(a+u(-28,28),base-235)],'#54696e',u(3,16))
    for x,k in [(292,1),(800,3),(1308,2)]:
        layer = layers[k]
        w,h = [round(n*ppm/70) for n in layer.size]
        sprite = layer.resize((w,h),Image.Resampling.LANCZOS)
        mask = sprite.getchannel('A')
        sprite = Image.blend(sprite.convert('RGB'),Image.new('RGB',(w,h),(19,23,26)),1-math.exp(-dist*.008))
        stride = round((4 if k==2 else 5)*ppm*S)
        count = 1 if dist==40 else 0
        for i in range(-count,count+1):
            paper.paste(sprite,(x*S-w//2+i*stride,base*S-h),mask)
    text(58,base-204,str(dist)+' m',24)
    line([(38,base),(1562,base)],'#455856',2)
text(42,775,'Low and broken',22)
text(550,775,'Soft and passable',22)
text(1058,775,'Tall and sealed',22)
text(42,842,'Ground cover defines the lane. Irregular pine spacing leaves the route readable even where the canopy closes.',26,True)
paper.resize((1600,900),Image.Resampling.LANCZOS).save(output.with_stem(output.stem+'_fog'))
