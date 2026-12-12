"""Original procedural music and arcade cues for Aufstieg / FLUX.
Run python tests/flux_audio.py with numpy, scipy, soundfile and imageio-ffmpeg.
"""
from pathlib import Path
import subprocess
import tempfile
import imageio_ffmpeg
import numpy as np
from scipy import signal
import soundfile as sf

OUT=Path(__file__).resolve().parents[1]/'art'/'audio'
OUT.mkdir(exist_ok=True)
S=44100
rng=np.random.default_rng(108412)
beat=60/160
N=round(32*4*beat*S)
a=np.zeros((N,2))
tau=2*np.pi
def tspan(dt):return np.arange(int(dt*S),dtype=float)/S
def freq(n):return 440*2**((n-69)/12)
def wave(ph):return np.sin(tau*ph)
def white(t,lo=0,hi=0):
    y=rng.normal(size=len(t))
    if hi:y=signal.sosfilt(signal.butter(2,hi,fs=S,output="sos"),y)
    if lo:y=signal.sosfilt(signal.butter(2,lo,"high",fs=S,output="sos"),y)
    return y
def filt(y,hz):return signal.sosfilt(signal.butter(2,hz,fs=S,output="sos"),y)
def env(t,atk=.002,rel=.04,decay=0):
    return np.minimum(1,t/atk)*np.minimum(1,(t[-1]-t)/rel)*np.exp(-decay*t)
def add(b,y,vol=1,pan=0):
    start=round(S*beat*b)%N
    p=np.asarray([np.sqrt(1-pan),np.sqrt(1+pan)])
    k=min(len(y),N-start)
    a[start:start+k]+=y[:k,None]*vol*p
    if k<len(y):a[:len(y)-k]+=y[k:,None]*vol*p
def place(b,y,v,p=0,echo=False):
    add(b,y,v,p)
    if echo:
        for i in [1,2,3]:
            add(b+.75*i,y,v*(.32**i),(-1 if i%2 else 1)*.52)
def kick():
    t=tspan(.315)
    z=wave(t*52-3.85*np.exp(-56*t)-.46*np.exp(-410*t))
    attack=.36*white(t,2850,9000)*np.exp(-428*t)
    return (np.tanh(1.7*z)*np.exp(-11.5*t)+attack)*env(t,.00044,.073)
def snap():
    t=tspan(.235)
    body=wave(182*t-1.11*np.exp(-65*t))+.22*wave(351*t)
    clap=white(t,1260,13200)*(.73+.34*np.cos(215*t))
    return np.tanh((1.24*body*np.exp(-28*t)+clap*np.exp(-19*t))*1.41)*env(t,.0005,.04)
def hat(op=False):
    t=tspan(.202 if op else .071)
    y=white(t,6800,15000)
    return y*env(t,.0007,.021,20 if op else 68)
def bass(note,nbeats,wob):
    t=tspan(nbeats*beat)
    f=freq(note)
    p=f*t+.042*wave(t*(5.33 if wob else 2.67))
    z=wave(p)+.31*wave(p*2+.06*wave(t*10.67))+.16*wave(3*p)
    fuzz=signal.sawtooth(tau*p*1.004)+signal.sawtooth(tau*p*.993)
    z+=.115*fuzz*(1+.58*wave(t*5.33))
    return np.tanh(1.49*filt(z,920 if wob else 625))*env(t,.005,.046,1.26)
def pluck(note,dur,bright=0):
    t=tspan(dur*beat)
    phase=t*freq(note)
    fm=.167*wave(2*phase)*np.exp(-25*t)
    z=wave(phase+fm)+.23*wave(phase*1.998+.005)+.14*wave(phase*3.003)+.06*wave(phase*5.012)
    if bright:z+=.18*signal.sawtooth(phase*tau*.997)
    return filt(z,5900)*env(t,.003,.075,8.35)
def sustain(note):
    t=tspan(4.3*beat)
    p=freq(note)*t
    ch=.56*wave(p)+.23*wave(2*p)+.33*wave(.995*p)+.26*wave(1.003*p)
    return ch*env(t,.19,.358,.38)*(.755-.22*wave(t/beat+.14))
K=kick()
D=snap()
roots=[33,33,29,31,33,36,29,31]
voicing=[[57,60,64,71],[57,60,64,69],[53,57,60,67],[55,59,62,69],[57,60,64,67],[55,60,64,71],[53,60,64,69],[55,59,62,67]]
hooks=[[76,72,81,79,76,71],[76,72,69,71,72,76],[72,69,76,79,76,72],[71,74,79,81,79,74],
       [76,72,81,84,83,81],[79,76,72,76,79,83],[81,76,72,69,67,72],[74,71,67,71,74,79]]
for i in range(32):
    b=i*4
    section=i//8
    j=i%8
    low=roots[j]
    gap=i in [15,31]
    if i in [0,8,16,24]:
        t=tspan(1.9)
        wash=white(t,4100,12300)*env(t,.001,.21,2.1)
        add(b,wash,.135,.2)
    for k,n in enumerate(voicing[j]):
        add(b,sustain(n),.075 if section!=2 else .104,[-.6,.1,.64,-.42][k])
    if not gap:
        for bt,n,dt in ([(0,0,.7),(.75,12,.46),(1.5,0,.77),(2.5,7,.47),(3.25,0,.71)] if i%2==0 else [(0,0,1.17),(1.25,7,.39),(1.75,0,.65),(2.5,0,.45),(3.25,12,.36),(3.75,7,.244)]):
            add(b+bt,bass(low+n,dt,(i+int(bt*2))%2),.365 if n==0 else .233)
    else:add(b,bass(low,2.46,True),.39)
    if section in [1,3] or j in [1,3,7]:
        for k,pos in enumerate([0,.75,1.5,2.25,2.75,3.5]):
            if gap and k>2:continue
            if section==2 and k%2==1:continue
            if section==0 and k in [0,2]:continue
            place(b+pos,pluck(hooks[j][k],1.3,section==3),.132 if k%2==0 else .108,.18*np.sin(k*1.94),True)
    if section!=2 or j>2:
        for z in range(8):
            if z in [2,6] or (j%2 and z==5):continue
            n=voicing[j][(z*3+j)%4]+(12 if section==0 else 0)
            place(b+z*.5+.246,pluck(n,.61),.077,(-1)**z*.54,True)

# Sync the bass and arpeggiator around kick hits. Preserve the low fundamental.
def groove(bar):
    return ([0,1.75,2.5] if bar%2==0 else [0,1.5,2.75]) if bar%8!=7 else [0,.75,2]
for i in range(32):
    for pos in groove(i):
        s=round((i*4+pos)*beat*S)
        t=tspan(.15)
        a[s:s+len(t)]*=(.33+.67*np.minimum(1,t/.15)**.6)[:,None]
for i in range(32):
    b=4*i
    for pos in groove(i):add(b+pos,K,.83)
    for pos in [1,3]:
        add(b+pos,D,.64)
        add(b+pos+.027,D,.17,.41)
    if i%4==3:
        for j in [1,2,3]:add(b+3+j*.25,D,.115+.071*j,-.23)
    elif i%2==1:
        add(b+2.25,D,.099,.32)
    for j in range(16):
        if j%2==1 and i%4!=3 and (i+j)%3:continue
        op=j%4==2
        add(b+j*.25,hat(op),(.137 if op else .097)*rng.uniform(.74,1.),-.33+.67*(j%3)/2)
    if i%8==7:
        t=tspan(.72)
        add(b+2,white(t,1200,11000)*env(t,.679,.035),.155,-.22)
a=signal.sosfilt(signal.butter(2,26,'high',fs=S,output="sos"),a,axis=0)
a=.92*np.tanh(1.24*a)
print(round(len(a)/S,2),np.max(abs(a)),np.sqrt(np.mean(a*a)))
with tempfile.TemporaryDirectory() as work:
    source=Path(work)/'flux-source.wav'
    sf.write(source,a,S,subtype='PCM_24')
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),'-hide_banner','-loglevel','error','-y',
                    '-i',str(source),'-c:a','libvorbis','-q:a','5',str(OUT/'flux.ogg')],check=True)
def cue(name,x,amp=.72):
    x=amp*np.tanh(1.34*x)
    x*=env(np.arange(len(x))/S,.00073,.031)
    sf.write(OUT/(name+'.wav'),x,S,subtype='PCM_16')
def chirp(t,flo,fhi):
    return wave(flo*t+.5*(fhi-flo)*t*t/t[-1])
t=tspan(.252)
lock=np.zeros_like(t)
for i,n in enumerate([66,73]):
    p=t-.078*i
    lock+=(p>=0)*wave(freq(n)*p-.18*np.exp(-61*p))*np.exp(-24*p)*.536
cue('lock',lock,.61)
t=tspan(.36)
x=chirp(t,394,100)*env(t,.013,.1,9)+white(t,3400,5900)*env(t,.04,.05,12)
cue('dodge',x,.47)
t=tspan(.52)
x=white(t,3210,10200)*env(t,.001,.17,11)+chirp(t,145,35)*env(t,.001,.115,7)
x+=.43*wave(370*t-1.82*np.exp(-14*t))*env(t,.046,.066,6)
cue('repel',x)
t=tspan(.67)
x=chirp(t,207,36)*env(t,.008,.13,4)+.48*chirp(t,102,17)*env(t,.003,.18,2)
x+=.325*white(t,300,1500)*env(t,.001,.1,10)
cue('out',x)
t=tspan(1.08)
x=np.zeros_like(t)
for i,n in enumerate([45,52,60,64,71,76]):
    p=pluck(n,1.64,i%2)
    s=int(S*(i*.063))
    x[s:s+len(p)]+=p*(.73 if i<2 else .44)
cue('unseal',x)
