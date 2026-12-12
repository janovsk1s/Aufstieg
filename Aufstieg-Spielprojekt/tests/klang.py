"""Generate the original music and game cues. From the project root run
python tests/klang.py with numpy, scipy and soundfile available.
"""
from pathlib import Path
import sys
import numpy as np
from scipy import signal
import soundfile as sf

OUT=Path(__file__).resolve().parents[1]/'art'/'audio'
OUT.mkdir(exist_ok=True)
SR=44100
rng=np.random.default_rng(2091)
pi=np.pi
def time(n):
    return np.arange(round(n*SR))/SR
def hz(m):
    return 440*2**((m-69)/12)
def wave(t,f,phase=0):
    return np.sin(2*pi*t*f+phase)
def ramp(t,length):
    return np.clip(t/max(.00001,length),0,1)
def ads(t,a=.002,r=.03):
    return ramp(t,a)*ramp(t[-1]-t,r)
def band(x,lo,hi):
    return signal.sosfilt(signal.butter(2,[lo,hi],fs=SR,btype='bandpass',output='sos'),x)
def soft(x):
    return np.tanh(x*1.25)
def save(name,x,base=1):
    if x.ndim==2:
        x=x.T
    x=x/np.max(np.abs(x))*base*.88
    assert np.isfinite(x).all()
    with sf.SoundFile(OUT/name,mode='w',samplerate=SR,channels=2 if x.ndim==2 else 1) as f:
        for i in range(0,len(x),8192):
            f.write(x[i:i+8192])
    assert abs(sf.info(OUT/name).frames-len(x))<3
    print(name,len(x), 'frames')
def noise(t):
    return rng.normal(size=t.size)
def click(pitch=2600):
    t=time(.053)
    return (band(noise(t),600,7200)*.43+wave(t,pitch)*.52+wave(t,pitch*.45))*np.exp(-t*99)*ads(t,.0001,.004)
def bell(note,duration=.32,bright=1):
    f=hz(note); t=time(duration)
    phase=bright*.64*wave(t,f*2.01)*np.exp(-t*24)
    return (wave(t,f,phase)+.27*wave(t,f*2.007)+.15*wave(t,f*3.01))*ads(t,.003,.03)*np.exp(-t*3/duration)
def whoosh(length,lo=280,hi=1850,attack=.66):
    t=time(length)
    shape=t/t[-1]
    wind=band(noise(t),lo,hi)
    top=band(noise(t),hi,hi*2.3)
    return (wind+.27*top*shape)*ads(t,length*attack,length*(1-attack))**1.6
def drop(d=.5,p=90,q=44,rate=24):
    t=time(d)
    return np.sin(2*pi*(q*t+(p-q)/rate*(1-np.exp(-t*rate))))*ads(t,.001,.04)*np.exp(-3.4*t/d)
def echo(x,lag=.16,times=3,gain=.36):
    shift=round(lag*SR)
    y=np.zeros(len(x)+times*shift)
    for k in range(times+1):
        y[k*shift:k*shift+len(x)]+=x*gain**k
    return y
def mix(length,*parts):
    x=time(length)*0
    for at,v,a in parts:
        i=int(at*SR); n=min(len(a),len(x)-i)
        x[i:i+n]+=a[:n]*v
    return x*ads(time(length),.001,.008)
def effect(name,x,base=.79):
    save(name+'.wav',x,base)

def arcade_effects():
    # Physical cues distinguish typing, paper feed, a radio connection and a till.
    state=rng.bit_generator.state
    t=time(.866)
    motor=(wave(t,103,1.3*wave(t,44))+.23*wave(t,489,1.4*wave(t,32)))
    motor*=ads(t,.104,.21)*(.68+.3*wave(t,8.48))
    press=mix(1.02,(0,.57,drop(.19,214,78)),(.03,.24,motor),
        *[(.081+i*.092,.36+.17*(i%2),click(726+19*i)) for i in range(8)],
        (.16,.35,whoosh(.65,300,4500,.38)),(.628,.56,whoosh(.263,870,5600,.14)),
        (.811,.65,drop(.14,267,95)),(.815,.3,click(1360)))
    effect('press',press,.82)
    effect('stamp',mix(.178,(0,.73,click(810)),(.008,.94,drop(.132,229,68)),
        (.018,.53,whoosh(.124,330,3100,.07)),(.062,.44,click(2150))),.67)
    t=time(.291)
    crackle=band(noise(t),517,3821)*ads(t,.002,.091)*(.46+.44*wave(t,55,1.4*wave(t,16)))
    squelch=mix(.41,(0,.69,crackle),(.009,.34,click(2921)),(.043,.39,bell(80,.127,.1)),
        (.137,.29,bell(85,.159,.3)),(.244,.39,click(1130)))
    effect('radio',squelch,.66)
    effect('till',mix(1.032,(0,.64,click(1207)),(.022,.68,drop(.181,140,51)),
        (.041,.41,whoosh(.267,520,3700,.23)),(.122,.28,bell(90,.87,.41)),
        (.123,.14,bell(90.12,.82,.22)),(.124,.21,bell(95,.54,.39)),
        *[(.263+j*.041,.091+.076*(j%3),click(1470+310*j)) for j in range(6)],
        (.54,.33,drop(.17,190,84))),.78)
    effect('folio',mix(.17,(.024,.75,drop(.135,360,114)),(0,1.1,whoosh(.145,560,4260,.27)),
        (.04,.28,click(4011))),.57)
    t=time(.225)
    ping=wave(t,647,1.25*wave(t,960)*np.exp(-22*t))*ads(t,.002,.075)*np.exp(-18*t)
    effect('clock',mix(.283,(0,.46,ping),(.008,.66,drop(.229,148,63))),.64)
    rng.bit_generator.state=state

arcade_effects()
if '--arcade' in sys.argv:
    raise SystemExit(0)

effect('touch',mix(.104,(0,.27,click(1550)),(.008,.22,bell(78,.09,.25))),.48)
effect('hoover',mix(.069,(0,.34,click(840))),.32)
effect('good',echo(mix(.42,(0,.35,bell(73,.28)),(.064,.55,bell(80,.33))),.151,2))
effect('think',mix(.44,(0,1,bell(54,.29,.4)),(.1,.77,bell(49,.31,.2)),(0,.27,drop(.31,170,87))))
effect('gate',echo(mix(.91,*[(.074*k,1,bell(n,.57)) for k,n in enumerate([61,68,73,80,85])],(0,.83,drop(.62,154,69)),(.073,.86,whoosh(.46,800,5500))),.153,3,.32))
effect('cell',mix(.172,(0,.58,bell(80,.12,.43)),(0,.45,bell(68,.16,.34)),(0,.29,click())))
effect('full',echo(mix(.42,(0,1,bell(80,.28)),(.077,1,bell(85,.32))),.132,2,.34))
effect('jump',mix(.46,(0,.66,drop(.19,131,55)),(0,1.3,whoosh(.45,510,2600,.17)),(0,.24,bell(61,.25,.3))))
effect('slide',mix(.71,(0,.52,drop(.24,135,58)),(.0,1.4,whoosh(.7,320,3500,.2)),(.016,.54,whoosh(.45,130,570,.15))))
effect('dash',mix(1.05,(0,.72,drop(.69,178,42)),(0,.83,whoosh(.94,150,2100,.14)),(0,.46,echo(bell(68,.28),.103,4,.5))))
effect('hit',mix(.48,(0,1,drop(.46,237,42)),(.04,.28,whoosh(.4,194,1632,.1)),(0,.5,click(860)),(.05,.4,click(1510))))
effect('land',mix(.23,(0,1,drop(.19,137,49)),(0,1,whoosh(.18,132,734,.04)),(0,.24,click(730))))
for i in [0,1]:
    effect('step'+str(i),mix(.12,(0,.89,drop(.084,201+i*20,72)),(0,1.6,whoosh(.091,300,1460,.027)),(.016,.16,click(3950))),.68)
effect('launch',mix(1.28,(0,.49,whoosh(.81,94,1520,.55)),(.18,.61,drop(.73,174,42)),(.05,.2,bell(61,.21)),(.16,.18,bell(68,.24)),(.26,.26,bell(80,.38))),.8)
effect('slow',mix(.83,(0,.56,whoosh(.72,280,2570,.34)),(0,.58,drop(.68,386,87,9)),(.12,.22,bell(73,.57,.45))),.72)
effect('move',mix(.19,(0,1.2,whoosh(.174,572,3020,.15)),(0,.38,drop(.117,127,71))),.65)
effect('finish',echo(mix(2.46,*[(.084*k,.52,bell(n,1.6,.69)) for k,n in enumerate([49,56,61,64,68,73,78,80])],(0,.64,drop(1.12,146,52)),(0,.91,whoosh(1.62,377,4644,.28))),.186,3,.31))
wind=[]
for i in range(2):
    t=time(6)
    w=band(noise(t),91,920)+.13*band(noise(t),1710,6700)
    w*=.86+wave(t,1/3)*.07+wave(t,5/6,.56*i)*.12
    w[:5000]=w[:5000]*ramp(t[:5000],5000/SR)+w[-5000:]*(1-ramp(t[:5000],5000/SR))
    wind.append(w[:-5000])
save('wind.ogg',np.array(wind))

# 156 bpm broken beat with a quiet half-time variation for the start screen.
def drums():
    t=time(.4)
    kick=soft(drop(.4,228,47,37)*1.74+.12*noise(t)*np.exp(-t*230)*ads(t,.0001,.08))
    t=time(.32)
    snap=(band(noise(t),760,12500)*.52+wave(t,194)*.51+wave(t,336)*.22)*np.exp(-t*28)*ads(t,.0004,.038)
    snare=soft(snap+.24*band(noise(t),1200,6000)*np.exp(-t*17)*ads(t,.013,.028))
    hats=[]
    for n in [.058,.17,.48]:
        t=time(n)
        hats.append(band(noise(t),6190,15690)*np.exp(-3.74*t/n)*ads(t,.0005,.016))
    return kick,snare,hats

def theme(racing):
    beat=60/156
    bars=40 if racing else 24
    count=round(bars*beat*4*SR)
    out=np.zeros((2,count))
    wet=np.zeros_like(out)
    rhythm=np.zeros_like(out)
    def play(track,at,x,v,pan=0):
        i=round(at*beat*SR)%count
        x=np.array([x*(1-pan),x*(1+pan)])*v
        end=min(count,i+x.shape[1])
        track[:,i:end]+=x[:,:end-i]
        if x.shape[1]>end-i:
            track[:,:x.shape[1]-end+i]+=x[:,end-i:]
    kick,snare,hats=drums()
    t=time(.109)
    tick=band(noise(t),2790,9760)*ads(t,.003,.06)**2
    roots=[42,38,45,40,42,38,37,40]
    chords=[[54,57,61,68],[50,57,61,66],[52,57,61,64],[52,56,59,66],[54,57,61,64],[50,57,61,66],[52,56,61,68],[52,56,59,66]]
    notes=[[73,80,76,73,71,68],[69,76,73,71,69,66],[64,69,76,73,71,69],[68,71,76,78,76,71]]
    for bar in range(bars):
        start=bar*4
        chord=chords[bar%8]
        root=roots[bar%8]
        crest=bar//8
        busy=(racing and crest!=2)
        thin=not racing or crest==2
        for j,n in enumerate(chord):
            t=time(beat*5.31)
            f=hz(n)
            pad=(wave(t,f)+.56*wave(t,f*1.005)+.44*wave(t,f*.996)+.23*wave(t,f*2+.16))
            pad*=ads(t,.18,beat*1.48)*(.65+.25*wave(t,1/(beat*4),j*.8))
            play(wet,start+j*.051,pad,.055 if busy else .077,(j-1.5)*.49)
        seq=[(0,.67,0),(.78,.65,0),(1.6,.74,12),(2.5,.75,0),(3.36,.42,7)] if bar%2==0 else [(0,1.4,0),(1.5,.69,7),(2.53,.39,0),(3,.68,12)]
        if not busy:seq=[(0,2.38,0),(2.74,1.13,7 if bar%2 else 0)]
        for at,dur,step in seq:
            t=time(beat*dur)
            f=hz(root+step-12)
            bass=wave(t,f)+.39*wave(t,f*2,1.42*wave(t,2*f)*np.exp(-t*11))+.19*wave(t,3*f+.41)
            if busy:bass+=.12*wave(t,4*f,1.3*wave(t,f*2.009))
            play(out,start+at,soft(bass)*ads(t,.013,.059),.294 if busy else .204)
        if busy:
            kickbeats=[0,1.74,2.5] if bar%2 else [0,2.5]
            if bar%8==6:kickbeats=[0,1.5,2.75,3.54]
            for at in kickbeats:
                play(rhythm,start+at,kick,.65)
            for at in [1,3]:
                play(rhythm,start+at,snare,.66)
                play(wet,start+at+.036,snare,.16,-.21)
            for at in ([1.76,2.22,3.52,3.75] if bar%4==3 else [.756,2.29]):
                play(rhythm,start+at,snare,.146,.35)
            for j in range(16):
                if j%2 and bar%3==0:continue
                at=.25*j+(.031 if j%2 else 0)
                hit=hats[1 if j in [6,14] else 0]
                play(rhythm,start+at,hit,[.124,.068,.216,.062][j%4]*rng.uniform(.86,1.03),rng.uniform(-.42,.42))
            for j in [1,5,7,10]:
                play(rhythm,start+j*.25,tick,.079,-.52)
        elif bar>=4 and (racing or crest>0):
            play(rhythm,start,kick,.33)
            play(rhythm,start+2,snare,.21)
            play(rhythm,start+1.5,hats[1],.12,.51)
            play(rhythm,start+3.5,hats[1],.09,-.51)
        if bar%4==0:
            play(wet,start,hats[2],.24,.21)
        if bar%8==7:
            play(wet,start+1,whoosh(beat*4,420,5900,.75),.18)
            if busy:
                for k in range(5):play(rhythm,start+3.375+k*.125,snare,.12+k*.046,(k-2)*.24)
        if (racing and crest!=0) or (not racing and bar%4!=3):
            motif=notes[bar%4]
            for j,at in enumerate([0,.75,1.5,2.25,2.75,3.5]):
                if thin and j not in [0,3,5]:continue
                n=motif[j]+(12 if crest==3 and j==4 else 0)
                pluck=bell(n,beat*(1.89 if thin else .84),.21)
                play(wet,start+at,pluck,(.11 if busy else .071)*(.77 if j%2 else 1.),.32*np.sin(bar+j))
        if (crest in [0,3,4] and racing) or (not racing and crest==1):
            for j in range(8):
                if j in [2,3] or j%3==bar%4:continue
                t=time(beat*.39)
                f=hz(chord[(j+bar)%4])
                arp=soft(wave(t,f)+.31*wave(t,2*f)*np.exp(-t*21))*ads(t,.014,.078)
                play(wet,start+j*.5,arp,.081,.36*(-1)**j)
    echo_signal=wet.copy()
    for j in range(1,6):
        echo_signal+=.35**j*np.roll(wet[::-1] if j%2 else wet,round(j*SR*beat*.75),axis=1)
    for j in [0,1]:
        ir=noise(time(1.12))*np.exp(-time(1.12)*5.31)
        ir=band(ir,330,6810)
        ir[:round(SR*.019)]=0
        ir=ir/(np.sum(ir**2)**.5)
        rev=signal.fftconvolve(echo_signal[j],ir,mode='full')
        rev[:len(ir)-1]+=rev[count:]
        echo_signal[j]+=.16*rev[:count]
    pulse=np.mod(np.arange(count)/SR,beat)
    out+=(echo_signal*.95)
    out*=1-(.24 if racing else .09)*np.exp(-pulse*15)
    out+=rhythm
    return soft(out*.99)

for racing in (True,False):
    save('sprint.ogg' if racing else 'lounge.ogg',theme(racing),.92)
