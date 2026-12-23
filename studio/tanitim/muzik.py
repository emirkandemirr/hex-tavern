# Bu video için yazılmış kısa taverna ezgisi (6/8). blender -b --python-expr yerine: blender --python bununla; argüman: toplam, kapanış anı, çıktı
import numpy as np, wave, sys
a=sys.argv[sys.argv.index('--')+1:]; TOTAL=float(a[0]); END=float(a[1]); OUT=a[2]
SR=48000; rng=np.random.default_rng(4)
bars=round(END/1.03); bar=END/bars; e=bar/6
N=int(TOTAL*SR); L=np.zeros(N+SR*4); R=np.zeros(N+SR*4)
NOTE={'C':0,'C#':1,'D':2,'E':4,'F#':6,'G':7,'A':9,'B':11}
def f(n): return 440*2**((NOTE[n[:-1]]+12*(int(n[-1])+1)-69)/12)
def add(y,t,g,pan=0):
    i=int(t*SR)
    if i<0 or i>=len(L): return
    y=y[:len(L)-i]; L[i:i+len(y)]+=y*g*(1-max(pan,0)); R[i:i+len(y)]+=y*g*(1+min(pan,0))
def pluck(fr,dur,bright=.55,dec=.996):
    P=int(SR/fr); n=int(dur*SR); b=rng.uniform(-1,1,P+1)
    k=max(1,int(P*(1-bright)*.35)); b=np.convolve(np.r_[b[-k:],b],np.ones(k)/k,'same')[k:]; b-=b.mean(); b/=abs(b).max()
    y=np.zeros(n+P+1); y[:P+1]=b; i=P+1
    while i<len(y):
        m=min(P-1,len(y)-i); s=i-P; y[i:i+m]=dec*.5*(y[s:s+m]+y[s-1:s-1+m]); i+=m
    y=y[:n]; y[-800:]*=np.linspace(1,0,800); return y
def flute(fr,dur):
    n=int(dur*SR); t=np.arange(n)/SR; vib=1+.004*np.sin(2*np.pi*5.4*t)*np.clip(t*4,0,1)
    ph=2*np.pi*np.cumsum(fr*vib)/SR
    y=np.sin(ph)+.22*np.sin(2*ph)+.07*np.sin(3*ph)+.02*rng.standard_normal(n)
    return y*np.minimum(1,t/.035)*np.minimum(1,(dur-t)/.06)
def drum(low=True):
    n=int(.32*SR); t=np.arange(n)/SR; f0=58 if low else 105
    y=np.sin(2*np.pi*(f0*t+(f0*.6)*.03*(1-np.exp(-t/.03))))*np.exp(-t/(.11 if low else .05))
    return y+.25*rng.standard_normal(n)*np.exp(-t/.008)
def shake():
    n=int(.06*SR); t=np.arange(n)/SR; y=np.diff(rng.standard_normal(n+1)); return y*np.exp(-t/.014)
A=["D4 F#4 A4 D5 A4 F#4|D","G4 B4 D5 B4 A4 G4|G","A4 F#4 D4 E4 F#4 G4|D","A4 - - E4 F#4 G4|A",
   "D4 F#4 A4 D5 A4 F#4|D","G4 B4 D5 E5 D5 B4|G","A4 D5 C5 B4 G4 E4|C","D4 - - D4 E4 F#4|D"]
B=["F#5 - D5 A4 D5 F#5|D","G5 - E5 C5 E5 G5|C","F#5 E5 D5 C5 B4 A4|D","B4 G4 E4 A4 - -|A",
   "F#5 - D5 A4 D5 F#5|D","G5 - E5 C5 E5 G5|C","A5 F#5 D5 E5 C5 A4|A","B4 C5 C#5 A4 B4 C#5|A"]
CH={'D':("D2","A2",["D3","A3","D4","F#4"]),'G':("G2","D3",["G3","B3","D4","G4"]),'A':("A2","E3",["A3","C#4","E4","A4"]),'C':("C3","G2",["C3","G3","C4","E4"])}
intro=2 if bars>=13 else 1
seq=[None]*intro+A+B
seq=seq[:intro]+(seq[intro:])*2
seq=seq[:bars-1]+[B[-1]]
for b,s in enumerate(seq):
    t0=b*bar; full=b>=intro+4; ch=CH[s.split('|')[1] if s else 'D']
    for i,n in ((0,ch[0]),(3,ch[1])): add(pluck(f(n),1.1,.35,.997),t0+i*e,.55,-.1)
    for i in (2,5) if s else (2,4,5):
        for j,n in enumerate(ch[2][1:]): add(pluck(f(n),.5,.45,.99),t0+i*e+j*.009,.16,.35)
    add(drum(),t0,.75); add(drum(),t0+3*e,.5)
    for i in (2,5): add(drum(False),t0+i*e,.28,.2)
    for i in range(6): add(shake(),t0+i*e,.10 if i%3 else .17,-.35)
    if s:
        ns=s.split('|')[0].split()
        for i,n in enumerate(ns):
            if n=='-': continue
            ln=1+next((k for k,x in enumerate(ns[i+1:]) if x!='-'),5-i)
            hum=rng.uniform(-.004,.004); v=1.0 if i%3==0 else .78
            add(pluck(f(n),max(.5,ln*e*1.8),.7,.995),t0+i*e+hum,.55*v,-.2)
            if full: add(flute(f(n)*(1 if f(n)>500 else 2),ln*e*.95),t0+i*e+hum,.13*v,.25)
# kapanış: tabela inerken büyük akor, sonra kısa cevap
for j,n in enumerate(["D2","A2","D3","A3","D4","F#4","A4","D5"]): add(pluck(f(n),3.4,.6,.9975),END+j*.028,.5,(-1)**j*.25)
add(drum(),END,1.0); add(flute(f("D5"),1.3),END+.05,.13,.2); add(flute(f("A5"),1.3),END+.05,.07,-.2)
for k,n in enumerate(["A4","B4","C#5","D5"]): add(pluck(f(n),1.8,.7,.997),END+3*e+k*e,.5)
for n in ("D3","F#4","D5"): add(pluck(f(n),2.0,.5,.998),END+6*e,.42)
add(drum(),END+6*e,.6)
ir_n=int(1.3*SR); t=np.arange(ir_n)/SR
def rev(x):
    ir=rng.standard_normal(ir_n)*np.exp(-t/.28)*np.minimum(1,t/.012); ir=np.convolve(ir,np.ones(6)/6,'same'); ir/=np.sqrt((ir**2).sum())
    n=1<<int(np.ceil(np.log2(len(x)+ir_n))); return np.fft.irfft(np.fft.rfft(x,n)*np.fft.rfft(ir,n),n)[:len(x)]
y=np.stack([L+.2*rev(L),R+.2*rev(R)])[:,:N]
y=np.tanh(y/np.percentile(abs(y),99.7)*.8); y*=.8/abs(y).max()
fo=int(.5*SR); y[:,-fo:]*=np.linspace(1,0,fo)
w=wave.open(OUT,'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y.T*32767).astype('<i2').tobytes()); w.close()
print('MUZIK',bars,'ölçü',round(bar,3),'sn')
