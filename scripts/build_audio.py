"""Original Sacred Oath prototype audio: deterministic synthesis, no external samples.
Requires numpy and scipy. Run from any directory: python scripts/build_audio.py.
"""
from pathlib import Path
import numpy as np
from scipy.signal import butter, sosfilt
from scipy.io.wavfile import write

OUT=Path(__file__).resolve().parents[1]/'assets/audio'
OUT.mkdir(exist_ok=True,parents=True)
SR=32000
rng=np.random.default_rng(1312)
def time(d): return np.arange(round(d*SR))/SR
def noise(t): return rng.standard_normal(t.size)
def band(x,lo,hi): return sosfilt(butter(2,[lo,hi],btype='bandpass',fs=SR,output='sos'),x)
def env(t,attack=.005,decay=.1): return np.minimum(1,t/attack)*np.exp(-t/decay)
def sine(t,f): return np.sin(2*np.pi*f*t)
def save(name,x,peak=.83,loop=False):
    x=np.asarray(x,dtype=float)
    if not loop:
        n=min(round(.012*SR),len(x)//8)
        x[:n]*=np.linspace(0,1,n).reshape((-1,)+(1,)*(x.ndim-1))
        x[-n:]*=np.linspace(1,0,n).reshape((-1,)+(1,)*(x.ndim-1))
    x=x/(max(abs(x).max(),1e-9))*peak
    write(OUT/(name+'.wav'),SR,np.int16(x*32767))
def metal(t,fs,decay=.13):
    return sum(sine(t,f+float(rng.uniform(-4,4)))*np.exp(-t/(decay/(1+i*.22)))/(1+i*.42) for i,f in enumerate(fs))*np.minimum(1,t/.003)
def thump(t,base=90): return np.sin(2*np.pi*(base*t+55*.04*(1-np.exp(-t/.04))))*env(t,.002,.075)
def swish(d,lo,hi):
    t=time(d); n=band(noise(t),lo,hi); e=np.sin(np.pi*np.clip(t/d,0,1))**2
    return t,n*e
for i in range(4):
    t=time(.20); x=.43*thump(t,87+i*9)+.4*band(noise(t),450,3100)*env(t,.004,.038)+.13*metal(t,[1800+i*50,2900,4200],.036)
    save('step'+str(i),x,.58)
t=time(.30); save('land',.8*thump(t,65)+.35*band(noise(t),150,2600)*env(t,.004,.067)+.2*metal(t,[1150,2190,3270],.05),.72)
t,x=swish(.23,580,6100); save('slash',x+.12*metal(t,[1900,3200,5300],.07),.67)
t,x=swish(.39,260,4800); save('heavy_swing',x+.16*thump(t,70)+.15*metal(t,[1100,2100,3500],.14),.74)
t=time(.28); save('hit',.60*thump(t,110)+.40*band(noise(t),250,4800)*env(t,.002,.066)+.35*metal(t,[1080,1740,3190,4820],.09),.80)
t=time(.46); save('heavy_hit',.8*thump(t,62)+.48*band(noise(t),140,4300)*env(t,.002,.10)+.5*metal(t,[650,1210,2080,3270],.17),.89)
t=time(.38); save('block',.27*thump(t,130)+.63*metal(t,[1450,2370,3440,5510],.12)+.25*band(noise(t),700,5500)*env(t,.003,.05),.82)
t=time(.52); save('parry',.85*metal(t,[1240,1870,2520,4110,6110],.22)+.16*band(noise(t),1600,7000)*env(t,.002,.07),.83)
t=time(.46); save('guard_break',.7*thump(t,74)+.56*metal(t,[640,1250,2110,3600],.15)+.4*band(noise(t),300,5300)*env(t,.003,.12),.87)
t=time(.29); save('hurt',.69*thump(t,93)+.28*band(noise(t),240,1700)*env(t,.006,.10),.78)
t=time(.77); save('fall',.52*thump(t,52)+.42*band(noise(t),160,1700)*env(t,.008,.19)+.16*metal(t,[800,1700,2900],.24),.74)
t=time(.16); save('arrow',.48*band(noise(t),700,5000)*env(t,.009,.04)+.21*metal(t,[340,790,1420],.035),.66)
t=time(.19); save('arrow_stone',.48*band(noise(t),800,3900)*env(t,.002,.037)+.18*metal(t,[1820,3100],.05),.58)
t=time(.17); save('jump',.4*band(noise(t),400,2500)*env(t,.009,.05)+.2*metal(t,[1100,1980],.03),.57)
t=time(1.15); g=.19*band(noise(t),130,2100)*np.sin(np.pi*t/1.15)**2
for at in [.05,.19,.34,.54,.74,.96]:
    n=int(at*SR); u=t[:len(t)-n];g[n:]+=.25*metal(u,[320,690,1280],.065)+.16*thump(u,76)
save('gate',g,.73)
def midi(n):return 440*2**((n-69)/12)
def bell_motif(notes,d):
    t=time(d);x=np.zeros_like(t)
    for at,n in notes:
        k=round(at*SR);u=t[:len(t)-k]
        x[k:]+=metal(u,[midi(n),midi(n)*2.01,midi(n)*3.06],.36)*.28
    return x
save('checkpoint',bell_motif([(0,62),(.18,69),(.37,74)],1.18),.70)
save('victory',bell_motif([(0,62),(.22,65),(.44,69),(.70,74)],1.65),.76)
# Periodic filtered wind generated in frequency domain, true wrap continuity.
N=SR*12; freqs=np.fft.rfftfreq(N,1/SR)
filt=(freqs/65)**1.4/(1+(freqs/65)**1.4)/(1+(freqs/830)**2.4)
w=np.fft.irfft(np.fft.rfft(rng.standard_normal(N))*filt,n=N);t=np.arange(N)/SR
wind=np.column_stack([w*(.70+.26*sine(t,1/6)),np.roll(w,SR//8)*(.67+.25*sine(t+1.1,1/6))])
save('wind',wind,.52,True)
# 48 beats / 28.8 seconds. D-Dorian modal harmony; bespoke motif, bowed drone,
# plucked strings, reed-like lead, hand drum and separate boss percussion stem.
BEAT=.6; DUR=48*BEAT; N=round(DUR*SR); L=np.zeros((N,2)); B=np.zeros((N,2))
def add(dest,x,beat,pan=0,amp=1):
    idx=(np.arange(len(x))+int(round(beat*BEAT*SR)))%N
    np.add.at(dest[:,0],idx,x*amp*np.sqrt((1-pan)/2))
    np.add.at(dest[:,1],idx,x*amp*np.sqrt((1+pan)/2))
def pluck(n,d=.95):
    t=time(d);f=midi(n);v=sum(sine(t,f*k)*np.exp(-t*(4+k*.85))/(k**1.2) for k in range(1,8))
    return v*np.minimum(1,t/.007)
def reed(n,d):
    t=time(d);f=midi(n); phase=2*np.pi*f*t+.11*np.sin(2*np.pi*4.6*t)
    e=np.minimum(1,t/.085)*np.minimum(1,(d-t)/.14)
    return (np.sin(phase)+.22*np.sin(2*phase)+.12*np.sin(3*phase)+.03*band(noise(t),950,2600))*e
def strings(n,d):
    t=time(d);f=midi(n);e=np.minimum(1,t/.32)*np.minimum(1,(d-t)/.40)
    v=sum((sine(t,f*k)+.65*sine(t,f*k*1.0025))/k**1.55 for k in range(1,6))
    return v*e
def drum(d=.44,low=True):
    t=time(d)
    return (.65*thump(t,52 if low else 142)+.22*band(noise(t),220 if low else 740,3000)*env(t,.004,.055))
chords=[(38,45,50),(38,45,53),(36,43,48),(36,43,52),(43,50,55),(43,50,59),(41,48,53),(41,48,57),(36,43,48),(43,50,55),(38,45,53),(38,45,50)]
motifs=[
 [(0,62,1.3),(1.5,65,.65),(2.5,67,1.4)],
 [(0,69,1.8),(2,67,.7),(3,65,.8)],
 [(0,64,1.4),(2,62,1.4)],[],
 [(0,62,.9),(1,67,1.3),(2.5,69,1.4)],
 [(0,71,1.1),(1.5,69,1.1),(3,67,.85)],
 [(0,65,1.8),(2,64,1.55)],[],
 [(0,62,.8),(1,64,.8),(2,65,1.6)],
 [(0,67,1.5),(2,69,1.5)],
 [(0,65,1.0),(1.5,64,.8),(2.5,62,1.2)],
 [(0,62,2.8)]]
for i,ch in enumerate(chords):
    beat=i*4
    add(L,strings(ch[0],3.0),beat-.3,-.30,.10)
    add(L,strings(ch[1],2.95),beat-.22,.29,.075)
    for j,k in enumerate([0,1,2,1,0,2]):
        pos=[0,.75,1.5,2.25,3,3.5][j]; add(L,pluck(ch[k]+12,.90),beat+pos,-.26 if j%2==0 else .16,.095 if j%3 else .13)
    for pos,n,d in motifs[i]:
        add(L,reed(n,d*BEAT),beat+pos,.15,.12)
        add(L,reed(n,d*BEAT),beat+pos+.32,-.34,.024)
    for pos in [0,2.5]:add(L,drum(),beat+pos,-.05,.14)
    for pos in [1.5,3.5]:add(L,drum(.24,False),beat+pos,.26,.075)
    # Commander intensity: denser rhythmic pulse and tense fifths.
    for pos in [0,1,1.75,2.5,3.25]:add(B,drum(.46,True),beat+pos,(-1 if pos%2==0 else 1)*.15,.24)
    for pos in [.5,1.5,2,3,3.5]:add(B,pluck(ch[0]+12,.45),beat+pos,.15,.08)
    add(B,strings(ch[0]-12,2.85),beat-.25,-.10,.12)
# Ensure peaks and no boundary discontinuity; circular placement includes all tails.
save('fortress_theme',L,.72,True)
save('commander_layer',B,.60,True)
print('Generated',len(list(OUT.glob('*.wav'))),'original WAV assets')
