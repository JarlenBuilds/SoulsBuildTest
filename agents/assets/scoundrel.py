"""Run from project root with Pillow; 2D costume studies only."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
import random, pathlib
out=pathlib.Path('/data/concepts/scoundrel'); out.mkdir(parents=True,exist_ok=True)
random.seed(47); r=random.randint
im=Image.new('RGB',(3200,1800),'#161719'); d=ImageDraw.Draw(im,'RGBA')
def caption(x,y,text,size,body=False):
    font=ImageFont.truetype('references/fonts/'+('Cormorant-Medium' if body else 'Cinzel-Bold')+'.ttf',size*2)
    d.text((2*x,2*y),text,font=font,anchor='mm',fill='#e4dcc8' if body else '#dfc38c')
caption(800,36,'R Y L M    /    THE FUGITIVE                                       COSTUME STUDIES    •    07',23)
for i,X in enumerate([284,800,1316]):
    fog=Image.radial_gradient('L').resize((1250,1610)).point(lambda v:max(0,210-v))
    im.paste((136,150,153),(2*X-625,80,2*X+625,1690),fog)
    for n in range(28):
        x=2*X+r(-460,460); y=r(200,950)
        d.polygon([(x,y),(x+r(-100,80),1490),(x+r(-30,130),1490)],(17,23,30,14))
    S=1
    def pts(a): return [(int(2*(X+S*x)),int(2*(85+y))) for x,y in zip(a[::2],a[1::2])]
    def line(c,*a,w=1): d.line(pts(a),fill=c,width=int(w*2))
    def p(c,*a): d.polygon(pts(a),fill=c)
    def rag(c,x,y,u,v,t):
        edge=[]
        for j in range(46):
            b=j/45; h=r(0,9)+(r(8,34) if r(0,6)==0 else 0)
            edge.extend([x+(u-x)*b,y+(v-y)*b+h])
        p(c,*t,*edge)
        for a,b in zip(edge[::2],edge[1::2]): line((22,17,15,143),a,b,a+r(-5,1),b+r(2,18),w=.5)
    base,lit,rim=[('#414939','#65715a','#b0b598'),('#774438','#ac6950','#dbac7c'),('#484858','#777989','#bcbdc4')][i]
    ink='#16161a'; dark='#282627'; hide='#50382b'; flax='#92816a'
    for j in range(28):
        y=r(642,675); x=r(-175,10); line((8,9,12,60),x,y,x+r(38,200),y-3,w=r(1,6))
    if i==1:
        rag('#352328',-186,482,64,391,[45,87,-77,94,-105,241]);p('#582e2a',-80,105,-112,328,-172,478,-120,432,-39,256)
        p(base,-75,163,-110,359,-153,444,-109,394)
    if i==2: rag('#23232c',-112,479,135,509,[75,88,-59,88,-91,326])
    for S in [-1,1]:
        k=6*S
        p(ink,0,274,62,263,78,346,68,442,85,531,77,607,104,635,104,650,54,650,43,622,28,488,25,429,4,357)
        p('#433c37',20,319,60,307,71,359,63,410,35,427,41,393)
        p('#685948',31,349,65,327,52,371,34,384,59,369,32,404)
        for j in range(8):
            y=437+j*17; x=30+j*2
            p([hide,'#675044',dark][j%3],x,y,x+39,y+k,x+41,y+17,x+3,y+22)
            line('#96755a',x+1,y,x+25,y+k*.7)
        p('#382e29',41,549,79,543,76,605,99,631,98,640,56,641,49,610)
        p('#645045',44,554,67,552,52,584,71,579,52,601,59,636,49,623)
        line('#8c7160',60,626,82,624,98,634);line('#807362',54,642,103,642,w=2)
        p(ink,49,90,87,105,102,178,117,208,110,226,122,294,130,321,119,346,106,341,100,320,95,336,92,307,94,288,74,219,44,158)
        p('#68564a',58,122,91,131,97,175,112,205,83,219,77,195)
        for j in range(7):
            y=202+j*12; x=79+j*2
            p(flax if (i==0 or S<0) else hide,x,y,x+30,y-7,x+31,y+4,x+4,y+14)
            line('#493832',x,y+12,x+30,y+1,w=2)
        p('#614435',98,294,117,286,126,320,116,341,106,332,109,314,96,321)
        for j in range(3): line(ink,111+j*6,319,108+j*6,337)
    S=1
    rag(dark,-75,324,78,342,[46,86,-50,88,-42,219]);p('#706052',-55,125,69,124,43,223,64,329,8,308,-35,344,-53,282,-41,212)
    for j in range(15):
        x=r(-45,37);p((25,17,14,r(55,145)),x,215,x+r(-14,16),r(256,352),x+10,226)
    if i==0:
        rag(base,-90,372,-16,285,[-7,209,-51,194]);p(lit,-48,242,-70,341,-44,317,-19,239)
    if i==2: rag(lit,9,401,89,365,[51,175,-8,201]);p(base,10,223,23,397,39,331,55,376,47,242)
    p(hide,63,97,72,127,-49,230,-56,204);line('#997755',65,106,-50,207,w=2)
    p(ink,-54,205,50,224,55,248,-60,228);line('#865e40',-56,210,51,229,w=7)
    line('#c39b68',-11,216,8,219,6,232,-13,229,-11,216,w=2)
    p('#33251f',31,222,65,228,71,270,39,278,27,265);p('#77553c',27,225,64,228,61,244,42,251,27,245);line('#c09b6f',45,243,48,243,w=3)
    x,y,u,v=[(-99,154,91,121),(-135,249,72,111),(-91,137,102,223)][i]
    rag(base,x,y,u,v,[u-8,95,31,72,-30,65,-86,99]);p(lit,-87,99,-32,68,41,78,-55,105,x,y)
    p((13,13,15,126),-72,108,44,86,-51,123,17,112,x+12,y-5)
    for j in range(13):
        a=r(-75,51);line((225,198,151,88),a,100-(a+75)*.15,a-r(5,36),r(110,131),w=.5)
    # Deep hood and a sliver of cheek, not a helmet or mask.
    p(base,-56,92,-41,61,-36,26,-26,9,4,-2,30,9,40,33,39,58,56,91,4,118)
    p(lit,-55,91,-39,51,-34,26,-23,10,6,0,25,8,-7,10,-28,34,-34,70,-22,62)
    line(rim,-47,73,-35,27,-24,10,6,0,18,5,w=1.5)
    p(ink,-32,66,-25,39,5,20,29,39,35,70,9,99,-17,86)
    p('#47332c',-20,57,19,61,24,73,6,91,-13,78);p('#83604b',-18,59,-6,65,-12,74);p('#ac8267',2,54,0,68,8,68)
    for a,c in [(-12,'#91eeec'),(15,'#ebc0ff')]:
        for j in range(11,1,-1): d.ellipse(pts([a-j,54-j*.7,a+j,54+j*.7]),fill=(*bytes.fromhex(c[1:]),19))
        line(c,a-5,53,a,55,a+5,53,w=2);line('#fff7cf',a-2,54,a+2,54,w=2)
    p(base,-51,77,-19,73,12,86,46,66,58,94,8,120,-31,106)
    p(lit,-47,80,13,93,43,79,2,104);line(rim,-47,80,-12,82,10,88)
    line('#232225',-40,97,7,110,46,91,w=3)
    for j in range(8):line(rim,-32+j*3,31-j*2,-29+j*3,35-j*2,w=.5)
    caption(X,792,['A   /   Hedge Runner','B   /   Rust Mantle','C   /   Ash Pilgrim'][i],25)
    caption(X,829,['Short cowl  ·  patched wool  ·  free stride','Torn blanket  ·  madder dye  ·  one shoulder','Split coat  ·  faded slate  ·  long hem'][i],21,True)
    for j,c in enumerate((base,lit,rim,hide,flax)):d.rectangle((2*X-134+j*55,1720,2*X-87+j*55,1734),fill=c)
noise=Image.effect_noise(im.size,13).convert('RGB')
im=ImageChops.add(im,noise,offset=-128).resize((1600,900),Image.Resampling.LANCZOS)
im.save(out/'source.png')
