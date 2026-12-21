"""Original wood contact/break sounds, separate from the v0.9 audio generator."""
import numpy as np
from pathlib import Path
from scipy.signal import butter, sosfilt
from scipy.io.wavfile import write
SR=32000
out=Path(__file__).resolve().parents[1]/"assets/audio"
rng=np.random.default_rng(232)
def event(t,d=0.1):
    n=sosfilt(butter(2,[250,4400],fs=SR,btype="bandpass",output="sos"),rng.standard_normal(t.size))
    envelope=np.minimum(t/.002,1)*np.exp(-t/d)
    return (.65*n+.45*np.sin(2*np.pi*133*t)+.2*np.sin(2*np.pi*321*t))*envelope
def save(name,x):
    x[-200:]*=np.linspace(1,0,200)
    write(out/(name+".wav"),SR,np.int16(x/max(1e-9,abs(x).max())*.74*32767))
t=np.arange(int(.26*SR))/SR
save("wood_hit",event(t,.048))
t=np.arange(int(.48*SR))/SR
x=event(t,.06)
for onset,gain in [(.025,.7),(.065,.45),(.12,.30),(.19,.2)]:
    start=int(onset*SR)
    x[start:]+=event(t[:len(t)-start],.028)*gain
save("wood_break",x)
