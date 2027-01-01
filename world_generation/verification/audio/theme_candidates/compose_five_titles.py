#!/usr/bin/env python3
"""Five original compositions, no source tracks/MIDI/samples/models.
All tones synthesized from mathematical oscillators, shaped noise and envelopes.
The score is deliberately distinct in meter, contour, arrangement and texture.
"""
import numpy as np, math, json, subprocess, hashlib, wave
from pathlib import Path
from scipy.signal import butter,sosfilt
SR=32000
OUT=Path(__file__).resolve().parent
RNG=np.random.default_rng(73113)

def midi(n):return 440*2**((n-69)/12)
def smooth(x):return np.sin(np.clip(x,0,1)*np.pi/2)**2
def env(t,a,r):return smooth(t/a)*smooth((t[-1]-t)/r)
def tone(n,d,kind,velocity=0.65):
    t=np.arange(max(10,round(d*SR)))/SR
    f=midi(n); p=2*np.pi*f*t; vel=velocity
    # harmonic envelopes depend on velocity, range and resonant damping.
    if kind=='piano':
        s=np.zeros(len(t)); decay=0.46+max(0,n-55)*.009
        for h,w in enumerate([1,.55,.30,.16,.079,.042,.025,.011,.007],1):
            if f*h>SR*.43:break
            a=w*(0.56+0.66*vel)**(h*.55)
            s+=a*(.61*np.sin(p*h*(1+.000055*h*h))+.25*np.sin(p*h*1.0017)+.14*np.sin(p*h*.9981))*np.exp(-t*(decay+.21*h+.08*h*h))*env(t,.007+.001*h,.25)
        s+=.022*vel*sosfilt(butter(2,2600,fs=SR,output='sos'),RNG.normal(size=len(t)))*np.exp(-t*85)
        return s/1.8
    if kind in ('harp','guitar','lute','pizz','basspluck'):
        slopes={'harp':(.65,.55),'guitar':(.82,.48),'lute':(.85,.75),'pizz':(1.8,.65),'basspluck':(.9,.8)}
        sl,sh=slopes[kind];s=np.zeros(len(t))
        for h,w in enumerate([1,.32,.29,.15,.10,.055,.039,.02,.012],1):
            if f*h>=SR*.43:break
            # strings plucked at a fractional point, cancellation of selected partials
            pluck=.25 if kind=='guitar' else .19 if kind=='lute' else .13
            amp=w*np.sin(np.pi*h*pluck)/max(.2,np.sin(np.pi*pluck))
            s+=amp*np.sin(p*h*(1+.00006*h*h)+.17*h)*np.exp(-t*(sl+sh*h))
        s+=sosfilt(butter(2,3300,fs=SR,output='sos'),RNG.normal(size=len(t)))*.022*np.exp(-t*40)
        return s*env(t,.011,.23)/1.35
    if kind in ('strings','cello','violin'):
        s=np.zeros(len(t)); vib=0.017+0.018*smooth(t/.8)
        harmonic=[1,.45,.21,.37,.11,.15,.07,.06,.038,.025,.018]
        for detune,ph,weight in [(.9993,0,.53),(1.0011,.8,.30),(.9979,.4,.17)]:
            v=p*detune+vib*p/np.maximum(1,p)*np.sin(2*np.pi*4.6*t+ph)+0.06*np.sin(2*np.pi*5.3*t+ph)*smooth(t/.32)
            for h,w in enumerate(harmonic,1):
                if f*h>=SR*.43:break
                k=w*(1.0 if kind=='violin' else .88**(h-1) if kind=='cello' else .95**(h-1))
                s+=weight*k*np.sin(v*h+.12*h+ph)
        a=.36 if kind=='strings' else .17 if kind=='violin' else .25
        return s*env(t,a,.44)*(.91+.09*np.sin(2*np.pi*.39*t+.8))/1.85
    if kind in ('flute','clarinet','horn'):
        v=p+.075*np.sin(2*np.pi*4.5*t)*smooth(t/.6)
        w={'flute':[1,.10,.06,.027,.012],'clarinet':[1,.065,.29,.03,.095,.018,.038],'horn':[1,.41,.24,.115,.04,.024]}[kind]
        s=sum(a*np.sin(v*h+.07*h) for h,a in enumerate(w,1) if h*f<SR*.43)
        breath=sosfilt(butter(2,[900,4200],fs=SR,btype='bandpass',output='sos'),RNG.normal(size=len(t)))
        return (s+.038*breath)*env(t,.13 if kind=='flute' else .19,.27)*(.9+.1*np.sin(t*1.7+.4))/1.3
    if kind=='electric':
        idx=1.22*np.exp(-t*2.8)+.22
        s=np.sin(p+idx*np.sin(2*p))+.19*np.sin(p*1.0007)+.08*np.sin(7*p)*np.exp(-t*3.2)
        return s*env(t,.015,.3)*np.exp(-.84*t)/1.2
    if kind=='bell':
        s=sum(a*np.sin(p*r)*np.exp(-t*(.4+i*.47)) for i,(r,a) in enumerate([(1,1),(2.01,.42),(2.75,.11),(4.1,.15),(6.23,.07)]) if f*r<SR*.43)
        return s*env(t,.012,.4)/1.44
    if kind=='pad':
        s=.54*np.sin(p*.998)+.45*np.sin(p*1.002+.8)+.18*np.sin(2*p+.4)+.06*np.sin(3*p+.2)
        return s*env(t,.8,1.2)*(.82+.18*np.sin(2*np.pi*.24*t))/1.1
    if kind=='kick':
        s=np.sin(2*np.pi*(52*t+27*(1-np.exp(-t*18))/18))
        return s*env(t,.006,.08)*np.exp(-t*10)
    if kind in ('brush','shaker','rim','drum'):
        noise=RNG.normal(size=len(t)); ranges={'brush':(1700,6100),'shaker':(3600,9500),'rim':(1050,3800),'drum':(180,1800)}
        sos=butter(2,ranges[kind],fs=SR,btype='bandpass',output='sos');noise=sosfilt(sos,noise)
        if kind=='drum':noise=.38*noise+.6*np.sin(2*np.pi*96*t)*np.exp(-t*11)
        return noise*env(t,.012,.055)*np.exp(-t*(12 if kind=='brush' else 22))
    raise ValueError(kind)

class Score:
    def __init__(self,title,mode,bpm,meter,chords):
        self.title=title;self.mode=mode;self.bpm=bpm;self.meter=meter;self.chords=chords;self.beat=60/bpm;self.duration=len(chords)*meter*self.beat;self.N=round(self.duration*SR);self.events=[]
    def note(self,bar,beat,p,d,vol,pan,inst,tail=None):
        if p is None:return
        self.events.append([float((bar*self.meter+beat)*self.beat),int(p),float(d*self.beat),float(vol),float(pan),inst,tail])
    def line(self,bar,notes,inst,vol,pan=0):
        for off,p,d,v in notes:self.note(bar,off,p,d,vol*v,pan,inst)
    def bed(self,bar,chord,vol=.035,kind='strings',voices=None):
        for i,p in enumerate(chord[1:] if voices is None else voices):self.note(bar,-.13+.055*i,p,self.meter+.56,vol*(1-i*.08),[-.48,-.15,.20,.48][i%4],kind)
    def render(self):
        dry=np.zeros((self.N,2),dtype=np.float32)
        for start,n,d,vol,pan,kind,tail in sorted(self.events,key=lambda a:a[0]):
            tail=tail if tail is not None else (1.4 if kind in ('piano','harp','guitar','electric','bell','lute') else .35 if kind not in ('kick','drum','rim','brush','shaker') else .02)
            sample=tone(n,d+tail,kind,min(.99,vol/.18+.17)).astype(np.float32)
            gain=np.array([math.sqrt((1-pan)/2),math.sqrt((1+pan)/2)],np.float32)*vol
            at=round(start*SR)%self.N; size=min(len(sample),self.N-at)
            dry[at:at+size]+=sample[:size,None]*gain
            if size<len(sample):dry[:len(sample)-size]+=sample[size:,None]*gain
        wet=dry.copy()
        reflections=[(.047,.09,True),(.092,.12,False),(.139,.08,True),(.207,.075,False),(.337,.048,True),(.518,.029,False),(.751,.02,True),(1.08,.013,False)]
        scale=.72 if self.mode=='warm jazz indie' else 1.18 if self.mode=='ambient science fiction' else 1.0
        for delay,amount,swap in reflections:wet+=np.roll(dry[:,::-1] if swap else dry,round(delay*SR),axis=0)*(amount*scale)
        wet-=wet.mean(axis=0)
        rms=np.sqrt(np.mean(wet**2));peak=np.abs(wet).max();wet*=min(10**(-17.5/20)/rms,10**(-2.0/20)/peak)
        # 28 ms only at circular seam to avoid encoder discontinuity.
        edge=smooth(np.linspace(0,1,round(.028*SR))).astype(np.float32)
        if self.mode in ('ambient science fiction','warm jazz indie'):
            # Vorbis edge padding can retain a small terminal residual on
            # sustained textures; leave 18ms guard after the micro-taper.
            edge=np.concatenate((np.zeros(round(.018*SR),np.float32),edge))
        wet[:len(edge)]*=edge[:,None];wet[-len(edge):]*=edge[::-1,None]
        return wet

# A: original spacious 4/4, slow arch across minor/major harmony. Walking
# left hand is deliberately not constant; motif rests before its answer.
A=Score('A — First Light on the Valley','cinematic',72,4,[
 [45,52,57,60,64],[41,48,53,57,64],[48,55,59,64,67],[43,50,55,59,62],
 [45,52,57,60,67],[38,45,53,57,60],[41,48,53,57,65],[43,50,55,59,67],
 [48,55,60,64,69],[47,55,59,62,67],[45,52,57,60,64],[41,48,53,60,65],
 [38,45,53,57,64],[43,50,55,59,67],[40,47,52,56,64],[45,52,57,60,64]])
Aline=[[(.5,64,.8,1),(1.75,60,.9,.86),(3.1,67,.7,.93)],[(.25,65,1.4,.89),(2.5,69,1.1,.92)],[(.35,67,.9,.78),(1.7,64,1.6,.9)],[(1.2,62,1.55,.72)],
 [(0,64,1,.9),(1.5,60,.65,.77),(2.65,72,1.1,1)],[(.4,69,.9,.92),(2,65,1.35,.84)],[(.4,67,1.6,.85),(2.55,65,.9,.76)],[(1.45,62,1.25,.68)],
 [(0,72,1.5,1),(2.3,76,1.15,.93)],[(.4,74,1.05,.88),(2.05,71,1.4,.8)],[(.5,67,.8,.9),(1.7,69,.8,.95),(3,64,.8,.78)],[(.65,65,2.2,.85)],
 [(0,64,.8,.84),(1.4,69,1,.93),(2.8,72,1.0,.96)],[(.5,71,1.0,.88),(2.2,67,1.35,.78)],[(1.1,68,1.7,.79)],[(.45,69,2.2,.72)]]
for i,c in enumerate(A.chords):
    A.note(i,0,c[0],2.2,.13,-.19,'piano');A.note(i,2.15,c[1],1.25,.075,-.20,'piano');
    for j,o in enumerate([.8,2.85]):A.note(i,o,c[2+j],1.35,.065,-.28+.14*j,'piano')
    A.line(i,Aline[i],'piano',.21,.13)
    if i>=2:A.bed(i,c,.034 if i<8 else .055 if i<14 else .026)
    if i in [5,6,8,9,10,12,13]:A.note(i,.35,c[1],3.4,.055,-.39,'cello')
    if i in [8,10,12]:A.note(i,2.1,c[-1]+12,1.1,.045,.45,'harp')
# B: compound duple 6/8 with distinct flute call-and-response and lutes.
B=Score('B — The River’s First Bridge','folk acoustic',92,6,[
 [50,57,62,66,69],[45,52,57,60,64],[47,54,59,62,66],[43,50,55,59,62],
 [50,57,62,66,69],[48,55,60,64,67],[43,50,55,59,62],[45,52,57,61,64],
 [47,54,59,62,66],[43,50,55,59,67],[50,57,62,66,69],[45,52,57,61,64],
 [43,50,55,59,62],[45,52,57,61,64],[50,57,62,66,69],[50,57,62,66,69]])
Bline=[[(0,74,1.1,.93),(1.45,78,.75,.88),(2.4,76,.6,.84),(3.25,69,1.7,.95)],[(.35,72,.8,.82),(1.65,69,1.2,.89),(3.3,64,2.0,.9)],[(0,71,.8,.88),(1.2,74,.8,.91),(2.3,78,1,.92),(4,74,1.6,.82)],[(.1,74,1.2,.9),(2.25,71,.7,.81),(3.3,67,1.65,.78)],
 [(0,74,.8,.92),(1.2,78,.7,.97),(2.15,81,1.2,.98),(4.1,78,1.2,.83)],[(.5,79,1,.87),(2,76,.8,.82),(3.2,72,1.6,.9)],[(.15,71,.9,.8),(1.8,67,.7,.84),(3.4,74,1.9,.91)],[(.3,73,.8,.86),(2.1,69,2.25,.85)],
 [(0,78,1.5,.94),(2.0,74,.7,.87),(3.2,83,1.6,.97)],[(.45,79,.85,.92),(1.8,74,.75,.85),(3.2,71,2,.85)],[(.3,69,.65,.82),(1.25,74,1,.95),(3.25,78,1.95,.95)],[(.5,76,1.1,.86),(2.2,73,1.2,.89),(4,69,1.4,.83)],
 [(0,71,1,.87),(1.6,74,1.1,.94),(3.6,67,1.4,.81)],[(.6,69,.8,.88),(2.1,73,1.65,.9)],[(0,74,1,.95),(1.5,78,.8,.89),(2.45,76,.6,.85),(3.3,74,1.8,.96)],[(.3,69,2.4,.76)]]
for i,c in enumerate(B.chords):
    for j,k in enumerate([0,2,3,1,4,2]):B.note(i,j+.035*((j+i)%3),c[k],.66,.10 if j in [0,3] else .064,-.23,'lute')
    B.note(i,.12,c[0]-12,2.5,.092,.02,'basspluck');B.note(i,3.15,c[1]-12,1.8,.067,.04,'basspluck')
    B.line(i,Bline[i],'flute',.152,.20)
    if i in range(4,14):
        B.note(i,0,39,.45,.051,-.10,'drum');B.note(i,3,39,.42,.042,-.10,'drum')
        for j in [1.2,2.3,4.2,5.1]:B.note(i,j,72,.2,.037,.48,'shaker')
    if i in [2,3,6,8,9,12]:B.note(i,3.1,c[3],2.1,.039,-.45,'violin')
# C: 5/4 ambient sci-fi with serene spacious piano, no percussion or groove.
C=Score('C — Under an Unwritten Sky','ambient science fiction',76,5,[
 [42,49,56,61,64],[44,51,56,63,66],[40,47,54,59,63],[47,54,59,64,66],
 [42,49,56,61,68],[38,45,52,57,64],[45,52,59,64,68],[44,51,56,63,66],
 [47,54,61,66,71],[40,47,54,59,68],[38,45,52,57,64],[42,49,56,61,64],
 [44,51,56,63,66],[42,49,56,61,64]])
Cline=[[(.8,61,1.3,.9),(3.05,68,1.15,.95)],[(1.4,66,2.5,.81)],[(.3,63,1.25,.93),(2.5,71,1.75,.87)],[(1.25,66,2.7,.79)],[(.3,68,1.35,.9),(3.3,76,.85,.80)],[(.5,73,2.9,.9)],[(1.05,71,1.15,.85),(3.4,68,.85,.78)],[],[(.5,66,1.6,.9),(2.8,73,1.45,.97)],[(.5,76,2.5,.9)],[(1.2,69,1.35,.82),(3.75,64,.7,.79)],[(.75,61,2.0,.87)],[(1.1,66,1.9,.88)],[(.75,64,2.75,.75)]]
for i,c in enumerate(C.chords):
    C.note(i,-.30,c[0]-12,5.4,.095,.0,'pad');C.bed(i,c,.060,'pad')
    C.line(i,Cline[i],'piano',.18,-.08)
    for beat,j in [(1.7,3),(4.1,2)]:
        if (i+j)%4!=0:C.note(i,beat,c[j]+12,1.2,.046,.42,'bell')
    if i not in (0,1,11,13):C.note(i,1.2,c[4],3.0,.038,.40,'electric')
    if i in (8,9,10):C.note(i,.25,c[1],5,.043,-.48,'cello')
# D: elegant 3/4 chamber theme, brighter and stronger dynamic arch.
D=Score('D — A City of Tomorrow','chamber orchestral',72,3,[
 [48,55,60,64,67],[45,52,57,60,64],[41,48,53,57,60],[43,50,55,59,62],
 [48,55,60,64,67],[50,57,62,65,69],[41,48,53,57,65],[43,50,55,59,67],
 [52,59,64,67,71],[45,52,57,60,64],[41,48,53,57,64],[43,50,55,59,62],
 [48,55,60,64,67],[47,54,59,62,67],[45,52,57,60,65],[43,50,55,59,62],
 [41,48,53,57,65],[43,50,55,59,62],[48,55,60,64,67],[48,55,60,64,67]])
Dline=[[(.05,67,.85,.92),(1.15,72,.85,1),(2.25,76,.65,.9)],[(0,74,1.1,.9),(1.5,72,1.2,.92)],[(0,69,1.1,.85),(1.5,65,1.2,.8)],[(.35,67,2.1,.84)],
 [(0,67,.75,.88),(1,72,.8,1),(2.1,76,.8,.98)],[(.12,77,1.25,.96),(1.75,74,1.05,.87)],[(0,72,1.2,.93),(1.65,69,.9,.84)],[(.2,71,2,.92)],
 [(0,76,1.4,.96),(1.8,79,.95,1)],[(0,84,1.1,1),(1.6,81,1.2,.94)],[(0,77,1.05,.89),(1.6,76,1.2,.9)],[(.25,74,2.1,.88)],
 [(0,72,.8,.93),(1.1,76,.75,.98),(2.15,79,.7,.95)],[(.1,78,1.2,.89),(1.65,74,1.1,.84)],[(.2,76,1,.88),(1.7,72,.92,.88)],[(.35,71,2.2,.83)],
 [(0,69,1,.84),(1.4,72,1.15,.90)],[(.25,74,1.3,.83),(1.8,71,.95,.78)],[(0,72,2.4,.96)],[(0,67,2.3,.67)]]
for i,c in enumerate(D.chords):
    D.note(i,0,c[0]-12,2.65,.090,-.34,'cello')
    for j in [1,2]:D.note(i,j,c[1+j],.64,.062,.23,'pizz')
    D.bed(i,c,.030 if i<4 else .044 if i<8 else .059 if i<16 else .031,'strings')
    D.line(i,Dline[i],'violin',.17,-.02)
    if i in [4,5,8,9,10,12,13,16,18]:D.note(i,.18,c[2]+12,2.35,.06,.40,'horn')
    if i in [5,7,8,9,11,12,15,17]:D.note(i,.04,40,.55,.050,-.13,'drum')
    if i>=8 and i<16:D.note(i,2.0,c[-1]+12,.75,.036,.48,'harp')
# E: warm, harmonically rich indie/lounge with syncopation & gentle brushes;
# 4/4 with understated swing, roots and chromatic connective notes.
E=Score('E — Lanterns After Rain','warm jazz indie',88,4,[
 [41,48,57,60,64],[45,52,55,60,64],[38,45,53,60,64],[43,50,55,59,64],
 [48,55,60,64,67],[47,54,57,62,65],[46,53,57,62,65],[40,47,52,56,62],
 [45,52,57,60,64],[38,45,53,57,64],[43,50,55,59,65],[48,55,60,64,69],
 [41,48,57,60,64],[46,53,57,62,67],[43,50,55,59,65],[48,55,60,64,67],
 [38,45,53,57,64],[43,50,55,59,65],[41,48,57,60,64],[41,48,57,60,64]])
Eline=[[(.3,69,.65,.9),(1.55,72,.7,.9),(2.7,67,.83,.9)],[(.25,64,1.1,.83),(2,67,.7,.85),(3.15,69,.6,.82)],[(0,65,1.15,.89),(1.8,64,.65,.8),(3,60,.7,.75)],[(.6,62,1.7,.82)],
 [(0,64,.75,.84),(1.1,67,.6,.88),(2.25,76,1.15,.96)],[(.35,74,.75,.9),(1.55,71,.8,.88),(3,65,.7,.80)],[(.4,69,.75,.91),(1.6,72,1.0,.92),(3.2,65,.55,.78)],[(.5,68,1.75,.81)],
 [(0,69,.65,.88),(1.2,72,.8,.93),(2.6,76,.8,.95)],[(.35,77,.8,.93),(1.55,76,.68,.9),(3.1,72,.6,.79)],[(.35,71,.75,.9),(1.7,74,1.2,.93)],[(.8,72,1.85,.86)],
 [(0,69,.65,.9),(1.25,72,.7,.93),(2.6,67,.85,.89)],[(.1,65,.8,.81),(1.55,69,1.05,.9),(3.2,74,.55,.84)],[(.35,71,1.05,.89),(2.1,67,.85,.84)],[(.2,64,1.9,.8)],
 [(0,65,.8,.85),(1.3,69,.7,.88),(2.6,72,.9,.91)],[(.4,71,.85,.88),(1.9,67,1.4,.83)],[(.25,69,1.45,.85),(2.4,64,.9,.74)],[(.55,65,2.1,.69)]]
for i,c in enumerate(E.chords):
    for off,j in [(0,0),(1.67,1),(2.5,0),(3.68,1)]:E.note(i,off,c[j]-12,.95 if off<3 else .53,.112 if off==0 else .075,-.12,'basspluck')
    for off in [.18,2.68]:
        for j,p in enumerate(c[2:]):E.note(i,off+j*.035,p,1.1,.061 if off<1 else .047,-.37+.12*j,'electric')
    E.line(i,Eline[i],'electric',.195,.15)
    for j,p in enumerate(c[2:]):
        if (i+j)%3==0:E.note(i,1.65+j*.045,p+12,.65,.043,.53,'guitar')
    if 2<=i<18:
        for off in [1.03,3.0]:E.note(i,off,61,.22,.062,.14,'brush')
        for off in [.7,2.7,3.7]:E.note(i,off,61,.17,.025,.34,'shaker')
        E.note(i,0,35,.35,.045,-.2,'kick')
    if i in [5,6,9,10,13,14]:E.note(i,2.4,c[3],1.2,.04,-.52,'clarinet')

tracks=[A,B,C,D,E]
# deterministic render and independent decoded analysis. No imported source audio.
def qa(path,duration):
    raw=subprocess.check_output(['ffmpeg','-hide_banner','-loglevel','error','-i',str(path),'-f','f32le','-ar',str(SR),'-ac','2','-'])
    samples=np.frombuffer(raw,np.float32).reshape(-1,2);peak=float(np.abs(samples).max());rms=float(np.sqrt(np.mean(samples**2)))
    seam=float(np.max(np.abs(samples[0]-samples[-1])));delta=float(np.max(np.abs(np.diff(samples,axis=0))));
    return {'seconds':round(len(samples)/SR,5),'expected_seconds':round(duration,5),'decoded_peak_dbfs':round(20*np.log10(max(peak,1e-12)),2),'decoded_rms_dbfs':round(20*np.log10(max(rms,1e-12)),2),'seam_jump':round(seam,7),'max_adjacent_jump':round(delta,6),'size_bytes':path.stat().st_size,'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'peak_samples_clipped':int(np.count_nonzero(np.abs(samples)>=1))}

def encode(pcm,path,title,codec):
    args=['ffmpeg','-y','-hide_banner','-loglevel','error','-f','f32le','-ar',str(SR),'-ac','2','-i','pipe:0','-map_metadata','-1','-metadata','title='+title,'-metadata','artist=OriginFall original soundtrack']
    if codec=='ogg':args+=['-c:a','libvorbis','-q:a','4','-flags:a','+bitexact','-fflags','+bitexact','-serial_offset','0']
    else:args+=['-c:a','libmp3lame','-b:a','96k']
    subprocess.run(args+[str(path)],input=pcm.astype('<f4').tobytes(),check=True)

if __name__=='__main__':
    report=[]
    for i,score in enumerate(tracks):
        stem=['A_First_Light_on_the_Valley','B_The_Rivers_First_Bridge','C_Under_an_Unwritten_Sky','D_A_City_of_Tomorrow','E_Lanterns_After_Rain'][i]
        pcm=score.render();prints={'title':score.title,'genre':score.mode,'tempo':score.bpm,'meter':score.meter,'note_events':len(score.events),'file':stem+'.ogg'}
        # Ogg is game-ready candidate; MP3 is mobile preview, both retained.
        for codec in ['ogg','mp3']:
            path=OUT/(stem+'.'+codec);encode(pcm,path,score.title,codec);prints[codec]=qa(path,score.duration)
        report.append(prints);print(json.dumps(prints),flush=True)
    (OUT/'qa_report.json').write_text(json.dumps(report,indent=2)+'\n')
    (OUT/'original_scores.json').write_text(json.dumps([{'title':s.title,'tempo':s.bpm,'meter':s.meter,'harmonies':s.chords,'events':s.events} for s in tracks],indent=2)+'\n')
