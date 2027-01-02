#!/usr/bin/env python3
"""Compose the original OriginFall: Hearth and Horizon background loop.

No samples, MIDI imports, music references, downloads, or models. All timbres
are synthesized from oscillators, envelopes and seeded filtered noise.
Requires NumPy and FFmpeg only for development; game plays built-in Vorbis.
"""
from __future__ import annotations
import argparse
import hashlib
import math
import json
import subprocess
import tempfile
from pathlib import Path
import numpy as np

SR = 32_000
SECONDS = 80
N = SR * SECONDS
BEAT = 1.0
ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "game/audio/hearth_and_horizon.ogg"
RNG = np.random.default_rng(20270102)

# An original 20-bar harmonic and melodic plan. Open fifths and added ninths
# keep the atmosphere spacious; no transcribed or reference music.
VOICES = [
    [50,57,60,64,65], [46,53,57,60,65], [48,55,59,62,67], [50,57,60,64,69],
    [43,50,57,58,65], [46,53,57,60,64], [48,55,60,62,65], [50,57,60,64,67],
    [41,48,55,57,64], [43,50,58,62,65], [46,53,57,60,67], [48,55,59,62,64],
    [50,57,60,65,69], [45,52,55,60,64], [46,53,57,62,65], [43,50,57,58,62],
    [48,55,60,64,67], [46,53,57,60,65], [48,55,59,62,67], [50,57,60,64,65],
]
# Each row: time in beats within bar, MIDI pitch, duration beats, velocity.
# Deliberately irregular phrase rests and evolving contours.
MELODY = [
    [(1.25,69,1.25,.65),(3.1,64,.8,.40)], [(0.4,65,1.4,.52)], [], [(1.55,62,1.25,.46),(3.1,67,.8,.40)],
    [(0.85,69,1.0,.54),(2.5,65,1.0,.48)], [(1.4,64,1.6,.50)], [(0.3,67,.7,.37),(2.0,72,1.5,.50)], [],
    [(0.5,69,1.4,.58),(2.85,67,.8,.42)], [(1.2,65,1.7,.49)], [(0.6,62,1.0,.42),(2.35,65,1.45,.45)], [(1.05,64,1.5,.55)],
    [(0.4,69,1.8,.55),(2.95,72,.8,.4)], [(0.9,71,1.4,.48)], [(0.4,69,.9,.49),(2.4,65,1.4,.43)], [],
    [(0.7,67,1.2,.43),(2.6,64,.8,.37)], [(1.3,65,1.6,.47)], [(0.8,62,1.25,.44),(2.7,67,.9,.35)], [(1.05,64,1.1,.42)],
]

def freq(note: float) -> float:
    return 440.0 * 2.0 ** ((note - 69.0) / 12.0)

def env(t: np.ndarray, attack: float, release: float) -> np.ndarray:
    a = np.clip(t / max(attack, 1/SR), 0, 1)
    r = np.clip((t[-1] - t) / max(release, 1/SR), 0, 1)
    return np.sin(a * math.pi/2) ** 2 * np.sin(r * math.pi/2) ** 2

def tone(note: int, duration: float, mode: str) -> np.ndarray:
    t=np.arange(round(duration*SR), dtype=np.float64)/SR
    f=freq(note)
    phase=2*np.pi*f*t
    if mode=="plucked":
        # Wooden/nylon string-like transient, increasingly damped overtones.
        s=np.zeros_like(t)
        for h,w in enumerate([1.,.34,.18,.1,.057,.029,.015],1):
            s+=w*np.sin(phase*h*(1+.00008*h*h)+.13*h)*np.exp(-t*(1.15+.52*h))
        click=RNG.standard_normal(t.size)
        click=(click+np.roll(click,1)+np.roll(click,2))/3
        s+=.022*click*np.exp(-25*t)
        s*=env(t,.021,.25)
        return s/1.55
    if mode=="felt":
        s=np.zeros_like(t)
        for h,w in enumerate([1.,.26,.11,.048,.021],1):
            s+=w*np.sin(phase*h*(1+.00012*h*h)+.09*h)*np.exp(-t*(.67+.39*h))
        return s*env(t,.045,.37)/1.4
    if mode=="air":
        breath=RNG.standard_normal(t.size)
        breath=(breath+np.roll(breath,1)+np.roll(breath,2)+np.roll(breath,3))/4
        p=phase+.035*np.sin(2*np.pi*4.1*t)*np.clip(t/.7,0,1)
        s=np.sin(p)+.12*np.sin(2*p)+.048*np.sin(3*p)+.016*breath
        return s*env(t,.32,.43)*(.86+.14*np.sin(2*np.pi*.31*t+.6))/1.18
    if mode=="bass":
        return (np.sin(phase)+.11*np.sin(2*phase+.3))*env(t,.65,1.35)/1.11
    if mode=="horizon":
        p=phase+.13*np.sin(2*np.pi*.19*t)
        s=.58*np.sin(p)+.18*np.sin(2*p+.5)+.08*np.sin(3*p)+.13*np.sin(phase*1.003)
        return s*env(t,1.2,1.7)
    # Slow airy string pad, circular notes naturally overlap at loop point.
    p=phase+.045*np.sin(2*np.pi*.25*t)
    s=.60*np.sin(p)+.18*np.sin(2*p+.3)+.08*np.sin(3*p+.8)+.09*np.sin(phase*.998)
    return s*env(t,1.45,1.9)

def add(track: np.ndarray, sample: np.ndarray, at: float, vol: float, pan: float) -> None:
    start=round(at*SR)%N
    # Equal-power stereo, left negative. Split using circular wrap so note
    # and reverb tails cross exactly through sample zero instead of truncating.
    gain=np.array([math.sqrt((1-pan)/2),math.sqrt((1+pan)/2)])*vol
    end=min(len(sample),N-start)
    track[start:start+end]+=sample[:end,None]*gain
    if end<len(sample):track[:len(sample)-end]+=sample[end:,None]*gain

def compose(voices=VOICES,melody=MELODY,beat=1.0,style="hearth") -> np.ndarray:
    dry=np.zeros((N,2),np.float64)
    for bar,chord in enumerate(voices):
        t=bar*4.0*beat
        # Warm lower notes, shifting inner voice and open upper bed.
        add(dry,tone(chord[0]-12,5.2,"bass"),t-.25,.058 if style=="dusk" else .065,-.05)
        for j,p in enumerate(chord[1:]):
            add(dry,tone(p,6.0,"pad"),t-.58+j*.12,.030+j*.001 if style=="sky" else .024+j*.001,(-.49,-.19,.21,.46)[j])
        # Only two or three softly plucked points per bar, with breath and
        # differing inversions; an acoustic wash rather than a drum beat.
        strokes=([(.1,1),(1.7,2),(3.25,3)] if bar%3==0 else
                 [(.48,3),(2.55,1)] if bar%3==1 else [(1.05,2),(2.95,4)])
        if style=="dusk":strokes=[(1.55,2)] if bar%2==0 else [(.75,3),(3.1,1)]
        elif style=="river":strokes=[(.2,1),(1.35,3),(2.4,2),(3.55,4)]
        elif style=="sky":strokes=[(.85,2),(2.75,3)]
        for j,(offset,k) in enumerate(strokes):
            p=chord[k]+(12 if (bar+j)%5==2 else 0)
            add(dry,tone(p,2.6,"plucked"),t+offset*beat,(.049 if style=="river" else .043 if style=="sky" else .052)*(.86+.14*((bar+j)%3)/2),-.35+.35*((bar+j)%3))
        for k,(offset,p,length,vel) in enumerate(melody[bar]):
            add(dry,tone(p,length*beat+1.35,"air" if style=="river" else "felt"),t+offset*beat,.10*vel,.13)
            # A restrained wind-like countervoice emerges briefly mid-cycle.
            if bar in (8,10,12,13,15,16) and k==0 and style!="river":
                add(dry,tone(p-12,length+1.65,"air"),t+offset*beat+.32,.034*vel,-.27)
        # Subtle science/future sheen, strongest in bars 12–15, fades back
        # toward the opening texture. No pronounced electronic beat.
        swell=max(0.0,1-abs(bar-(len(voices)*.65))/(len(voices)*.35))
        if swell>0:
            add(dry,tone(chord[-1]+12,5.0,"horizon"),t+.35,(.043 if style=="sky" else .010 if style=="dusk" else .018)*swell,.54)
    # Light circular room/long reflection, no heavy runtime DSP. All effects
    # are pre-rendered, and their tails naturally wrap across loop boundary.
    wet=dry.copy()
    for seconds,level,swap in [(0.083,.12,False),(.147,.105,True),(.263,.071,False),(.419,.054,True),(.67,.033,False),(1.04,.018,True)]:
        echo=np.roll(dry,round(seconds*SR),axis=0)
        wet+=level*(echo[:,::-1] if swap else echo)
    wet-=wet.mean(axis=0)
    # Pre-render mastering: -20 dBFS stereo RMS, and <= -3 dBFS sample peak.
    rms=math.sqrt(float(np.mean(wet**2)))
    gain=min(10**(-20/20)/rms,10**(-3/20)/float(np.abs(wet).max()))
    wet*=gain
    # Vorbis boundary analysis identified a larger edge transient for the
    # syncopated plucks of Riverwork. Apply a 35ms equal-power micro-taper
    # only at that loop seam, avoiding codec-edge ticks while preserving
    # the rest of the circular musical phrase.
    if style=="river":
        count=round(.035*SR)
        edge=np.sin(np.linspace(0,np.pi/2,count))**2
        wet[:count]*=edge[:,None];wet[-count:]*=edge[::-1,None]
    return wet.astype("<f4")

def encode(pcm:np.ndarray,out:Path,title:str,quality:str="3")->None:
    out.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="originfall-score-") as d:
        raw=Path(d)/"score.f32"
        pcm.tofile(raw)
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-fflags","+bitexact","-f","f32le","-ar",str(SR),"-ac","2","-i",str(raw),"-map_metadata","-1","-c:a","libvorbis","-q:a",quality,"-flags:a","+bitexact","-fflags","+bitexact","-serial_offset","0","-metadata","title="+title,"-metadata","artist=OriginFall original soundtrack",str(out)],check=True)


# Three independent new chord sequences; distinct intervals/phrases,
# pacing and instruments, not copies or transpositions of the first score.
RIVER_VOICES=[
 [43,50,55,59,62],[45,52,55,60,64],[47,54,59,62,66],[48,55,59,62,67],
 [43,50,55,57,64],[40,47,55,59,62],[45,52,57,60,67],[50,57,60,64,66],
 [43,50,55,59,67],[48,55,60,64,69],[45,52,55,60,64],[47,54,57,62,66],
 [40,47,55,59,62],[48,55,59,64,67],[50,57,60,64,66],[43,50,55,59,62],
]
RIVER_MELODY=[
 [(0.8,71,.9,.58),(2.25,74,1.2,.5)],[(1.5,72,1.25,.46)],[(.75,69,1.3,.47),(3,66,.6,.37)],[],
 [(1.0,67,.9,.47),(2.8,71,.8,.48)],[(.5,74,1.1,.52),(2.45,76,1.1,.46)],[(1.25,72,1.5,.46)],[(2,69,1.2,.39)],
 [(0.4,74,1.0,.56),(2.1,79,.9,.48)],[(.7,76,1.6,.52)],[],[(1,71,1.4,.44),(3,66,.6,.38)],
 [(1.35,67,1.0,.43),(2.8,71,1.05,.44)],[(.4,72,1.7,.46)],[(1.5,69,1.1,.4)],[]]
DUSK_VOICES=[
 [45,52,57,60,64],[41,48,53,57,64],[43,50,55,59,62],[40,47,52,55,59],
 [45,52,55,60,64],[48,55,60,64,67],[41,48,53,57,60],[43,50,57,59,64],
 [38,45,53,57,60],[41,48,55,57,64],[40,47,52,57,59],[45,52,57,60,65],
 [48,55,59,64,69],[43,50,55,59,62],[40,47,52,56,59],[45,52,57,60,64],
]
DUSK_MELODY=[
 [(1.2,60,2,.56)],[(.7,64,1.8,.42)],[],[(1.6,59,1.4,.39)],
 [(0.5,64,2.3,.49)],[(2.25,67,1.0,.44)],[(.65,65,1.8,.48)],[],
 [(1.1,62,1.7,.42)],[(.75,60,1.4,.40),(2.8,64,.8,.36)],[(1.2,59,1.5,.41)],[(.5,65,2.4,.53)],
 [(1.6,67,1.3,.4)],[(.6,62,1.9,.46)],[(2.2,59,1.4,.39)],[]]
SKY_VOICES=[
 [48,55,59,64,66],[46,53,57,60,65],[43,50,57,62,65],[45,52,57,60,67],
 [41,48,55,60,67],[48,55,59,62,66],[50,57,60,65,69],[46,53,57,62,65],
 [43,50,55,60,64],[41,48,55,57,64],[45,52,55,60,67],[47,54,59,62,66],
 [48,55,59,64,67],[46,53,57,60,65],[43,50,57,62,66],[48,55,59,64,66],
]
SKY_MELODY=[
 [(0.8,66,1.6,.5),(2.65,71,.85,.39)],[],[(1.1,69,1.2,.45)],[(.75,67,2.2,.45)],
 [(1.1,72,1.35,.48)],[(.6,71,1.75,.48)],[(1.4,69,1.5,.45)],[],
 [(0.5,67,1.15,.42),(2.25,64,1.1,.38)],[(.6,65,1.75,.45)],[(1.35,72,1.45,.46)],[(.45,74,1.5,.52)],
 [(1.05,76,1.35,.53)],[(.5,72,1.15,.42),(2.5,69,1.15,.4)],[(.8,66,1.65,.42)],[]]
MENU_VOICES=[
 [50,57,62,65,69],[46,53,57,60,64],[48,55,59,62,67],[45,52,57,60,65],
 [43,50,55,58,62],[46,53,57,62,65],[48,55,60,64,67],[50,57,60,65,69],
 [53,60,64,67,69],[46,53,57,60,65],[48,55,59,62,64],[50,57,62,65,69],
]
# Independent title motif: a compact five-note ascending, folding contour,
# with long ending and a changed interval on the reprise. Original only.
MENU_MELODY=[
 [(0.45,62,.78,.74),(1.45,65,.8,.68),(2.45,69,1.2,.77)],
 [(0.22,67,1.0,.63),(1.8,64,1.6,.57)],[(1.0,67,1.4,.49)],[(2.1,65,1.35,.47)],
 [(0.45,62,.78,.66),(1.45,65,.8,.61),(2.45,70,1.2,.72)],
 [(0.22,69,1.0,.57),(1.8,65,1.6,.53)],[(0.65,64,1.0,.47),(2.55,67,1.1,.50)],[],
 [(0.5,69,1.4,.72),(2.42,72,1.0,.62)],[(0.4,70,1.0,.54),(2.0,67,1.45,.53)],[(0.8,64,1.7,.46)],[(1.1,65,1.8,.55)],
]
TRACKS=[
 ("originfall_theme","OriginFall Theme",MENU_VOICES,MENU_MELODY,1.125,"hearth"),
 ("hearth_and_horizon","Hearth and Horizon",VOICES,MELODY,1.0,"hearth"),
 ("riverwork","Riverwork",RIVER_VOICES,RIVER_MELODY,1.0,"river"),
 ("fields_at_dusk","Fields at Dusk",DUSK_VOICES,DUSK_MELODY,1.125,"dusk"),
 ("distant_skylines","Distant Skylines",SKY_VOICES,SKY_MELODY,1.0,"sky"),
]


EDM_BEAT=.625
EDM_CHORDS = [
 [50,57,60,64,65], [46,53,57,60,65], [41,48,55,57,64], [48,55,60,62,67],
 [50,57,60,65,69], [46,53,57,60,64], [41,48,55,57,65], [48,55,59,64,67],
 [43,50,58,62,65], [50,57,60,64,69], [46,53,57,62,65], [48,55,60,64,67],
 [50,57,60,64,65], [46,53,57,60,65], [41,48,55,57,64], [48,55,60,62,67],
 [43,50,57,58,65], [46,53,57,60,67], [41,48,55,57,64], [48,55,60,64,67],
 [50,57,60,65,69], [46,53,57,60,65], [41,48,55,57,64], [48,55,59,62,67],
]
# The title's entirely new six-note signature phrase. Syncopated intervals,
# long-held answer and restrained phrasing. Present, vary and reprise.
EDM_HOOK = [(0.50,69,0.67),(1.28,72,0.88),(2.55,67,0.51),
            (3.26,65,0.58),(4.77,64,0.82),(6.10,67,1.64)]

def edm_note(note:int,length:float,kind:str)->np.ndarray:
    t=np.arange(round(length*SR))/SR
    f=freq(note)
    phase=2*np.pi*f*t
    if kind=="lead":
        # Delicate modern synth pluck: bright early harmonics, soft
        # filtered decay, a little stereo-independent oscillator motion.
        s=np.sin(phase)+.23*np.sin(2*phase+.2)*np.exp(-t*1.8)
        s+=.13*np.sin(3*phase+.5)*np.exp(-t*3.2)+.06*np.sin(4*phase+.15)*np.exp(-t*5)
        s+=.11*np.sin(phase*1.004+.45)
        return s*env(t,.033,.19)*np.exp(-.56*t)/1.38
    if kind=="bass":
        s=.82*np.sin(phase)+.13*np.sin(2*phase+.2)+.05*np.sin(3*phase)
        return s*env(t,.027,.095)*np.exp(-.63*t)
    # Wide, warm synth pad: smooth saw-like partials, not a sampled synth.
    s=np.zeros_like(t)
    for h,w in enumerate([1.0,.34,.17,.09,.045,.023],1):
        s+=w*(np.sin(phase*h+.19*h)+.52*np.sin(phase*h*1.0018+.4*h))/1.52
    return s*env(t,.72,1.15)/1.7

def edm_kick()->np.ndarray:
    t=np.arange(round(.32*SR))/SR
    phase=2*np.pi*(45*t+38*.046*(1-np.exp(-t/.046)))
    x=(np.sin(phase)+.038*np.sin(2*phase+.12))*np.exp(-12*t)
    return x*env(t,.006,.045)

def edm_hat()->np.ndarray:
    t=np.arange(round(.11*SR))/SR
    n=RNG.standard_normal(t.size)
    # One-pole high-pass approximation followed by a smooth envelope.
    n=n-np.roll(n,1);n[0]=0
    return .36*n*env(t,.006,.027)*np.exp(-36*t)

def edm_clap()->np.ndarray:
    t=np.arange(round(.17*SR))/SR
    n=RNG.standard_normal(t.size)
    n=(n+np.roll(n,1)-np.roll(n,3)-np.roll(n,4))*.22
    pulse=(np.exp(-t*34)+.35*np.exp(-np.square((t-.025)/.012)))
    return n*pulse*env(t,.009,.065)

def compose_title_edm()->np.ndarray:
    # 24 bars at 96 BPM = 60.000 seconds. Each stem wraps circularly
    # before the soft sidechain-like envelope and room reflections.
    pad=np.zeros((N,2),np.float64)
    bass=np.zeros_like(pad)
    music=np.zeros_like(pad)
    drums=np.zeros_like(pad)
    kick=edm_kick()
    for bar,chord in enumerate(EDM_CHORDS):
        at=bar*4*EDM_BEAT
        # Gentle energy arc: intimate opening, warm lift and quiet reset;
        # no dramatic drop, explosive buildup, or overpowering percussion.
        energy=.78+.22*math.sin(math.pi*(bar+.5)/24)**2
        for j,n in enumerate(chord[1:]):
            add(pad,edm_note(n,3.6,"pad"),at-.34+j*.022,.036*energy,[-.58,-.2,.22,.58][j])
        for beat in range(4):
            # Soft steady progressive-house pulse, lighter in short break.
            quiet=.62 if 16<=bar<18 else 1.0
            start=at+beat*EDM_BEAT
            add(drums,kick,start,.105*energy*quiet,0)
            root=chord[0]-12+(12 if beat==3 and bar%4==3 else 0)
            add(bass,edm_note(root,.36,"bass"),start+.45*EDM_BEAT,.094*energy*quiet,0)
            if bar>=2 and not (16<=bar<18):
                add(drums,edm_hat(),start+.50*EDM_BEAT,.017*energy,(-.3 if beat%2 else .3))
            if beat in (1,3) and 4<=bar<23 and not (16<=bar<18):
                add(drums,edm_clap(),start,.018*energy,.12)
        # A small glassy answering pluck in selected quiet bars.
        if bar in [2,3,6,7,10,11,18,19,22,23]:
            add(music,edm_note(chord[-2]+12,.95,"lead"),at+1.7*EDM_BEAT,.035,-.33)
    # The signature is heard clearly at opening and recurs across the
    # entire title. The six-note answer changes only on deliberate lifts.
    for bar in [0,4,8,12,16,20]:
        at=bar*4*EDM_BEAT
        for i,(offset,n,duration) in enumerate(EDM_HOOK):
            if bar==8 and i==1:n-=2
            if bar==12 and i==5:n+=2
            if bar==16 and i==4:n-=2
            v=.142 if bar in [0,4,12,20] else .116
            add(music,edm_note(n,duration*EDM_BEAT+.51,"lead"),at+offset*EDM_BEAT,v*(1 if i in [0,1,5] else .84),.06)
            if bar in [12,20] and i in [1,5]:
                add(music,edm_note(n+12,.8,"lead"),at+offset*EDM_BEAT+.035,.034,.35)
    # Soft periodic compressed-pad feel without a hard gate; seamless
    # mathematical envelope over the title's integer number of beats.
    phase=(np.arange(N)/SR)%EDM_BEAT
    pump=.55+.45*(1-np.exp(-phase/.085))*(1-np.exp(-(EDM_BEAT-phase)/.04))
    dry=pad*pump[:,None]+bass+music+drums
    wet=dry.copy()
    for seconds,level,swap in [(.115,.10,True),(.205,.07,False),(.3125,.08,True),(.625,.048,False),(1.25,.019,True)]:
        echo=np.roll(music+pad*.6,round(seconds*SR),axis=0)
        wet+=level*(echo[:,::-1] if swap else echo)
    wet-=wet.mean(axis=0)
    rms=math.sqrt(float(np.mean(wet**2)))
    gain=min(10**(-19.5/20)/rms,10**(-5/20)/float(np.abs(wet).max()))
    wet*=gain
    # Soft 30 ms codec-edge taper prevents a Vorbis restart transient.
    count=round(.03*SR);edge=np.sin(np.linspace(0,np.pi/2,count))**2
    wet[:count]*=edge[:,None];wet[-count:]*=edge[::-1,None]
    return wet.astype("<f4")

def ambience(kind:str,seconds:float)->np.ndarray:
    # Original abstract environmental beds. No recorded water, voices,
    # birds, tools or samples. Circular continuous carrier for loop beds.
    t=np.arange(round(seconds*SR))/SR
    n=t.size
    out=np.zeros((n,2),np.float64)
    for ch in range(2):
        noise=RNG.standard_normal(n)
        f=np.fft.rfftfreq(n,1/SR)
        fft=np.fft.rfft(noise)
        if kind=="rain":
            # Fine drop-like diffuse rainfall and subtle lower wash.
            weight=np.exp(-((f-3600)/4800)**2)*(f/(f+540))
            x=np.fft.irfft(fft*weight,n)
            x*=.7+.15*np.sin(2*np.pi*t/seconds)+.11*np.sin(4*np.pi*t/seconds+.35*ch)
        elif kind=="wind":
            weight=(f/(f+90))*np.exp(-f/540)
            x=np.fft.irfft(fft*weight,n)
            x*=.55+.30*np.sin(2*np.pi*t/seconds+.5*ch)**2
        elif kind=="crowd":
            # Indistinct nonverbal synthetic babble texture, no words,
            # recognizable speech, voice samples or individual dialogue.
            x=np.zeros_like(t)
            for voice in range(8):
                carrier=RNG.standard_normal(n)
                spec=np.fft.rfft(carrier)
                w=np.exp(-((f-(270+voice*44))/180)**2)+.30*np.exp(-((f-(930+voice*57))/330)**2)
                syll=.26+.74*np.sin(2*np.pi*(3+voice%3)*t/seconds+voice*.9)**4
                # Voiced non-linguistic murmuring: periodic glottal-like
                # harmonics weighted by two broad formants, not a voice
                # model, phonemes, words, or sampled human speech.
                base=round((95+voice*14+ch*3)*seconds)/seconds
                phase=2*np.pi*base*t+.7*np.sin(2*np.pi*(2+voice%3)*t/seconds+.7*voice)
                voice_tone=np.zeros_like(t)
                for h in range(1,13):
                    hz=h*base
                    form=np.exp(-((hz-(320+voice*45))/240)**2)+.32*np.exp(-((hz-(900+voice*61))/330)**2)
                    voice_tone+=form*np.sin(h*phase+.19*h*voice)/h
                x+=(.63*np.fft.irfft(spec*w,n)+.20*voice_tone)*syll/8
        elif kind=="water":
            # Original circular stream/shore wash. Wide, soft water-rush
            # spectrum plus independent irregular burbles; no sampled
            # water, tonal melody or third-party material. FFT filtering
            # and cyclic event envelopes make both edges contiguous.
            wash=(f/(f+180))*np.exp(-f/1850)
            x=.65*np.fft.irfft(fft*wash,n)
            swell=.76+.12*np.sin(2*np.pi*t/seconds+.43*ch)+.07*np.sin(6*np.pi*t/seconds+.17*ch)
            x*=swell
            burble=np.fft.irfft(np.fft.rfft(RNG.standard_normal(n))*(np.exp(-((f-940)/500)**2)+.28*np.exp(-((f-2250)/920)**2)),n)
            envelope=np.zeros(n,np.float64)
            for at,duration,level in zip(RNG.uniform(0,seconds,54),RNG.uniform(.035,.19,54),RNG.uniform(.17,.66,54)):
                count=max(2,round(duration*SR));indices=(round(at*SR)+np.arange(count))%n
                envelope[indices]+=level*np.sin(np.linspace(0,np.pi,count))**2
            x+=burble*envelope
        elif kind=="birds":
            x=np.zeros_like(t)
            # Sparse chirps, different glides/durations, no musical pattern.
            for a,length,hz in [(0.7,.16,1250),(1.06,.21,2150),(3.6,.20,1780),(6.25,.14,2380),(6.52,.18,1650),(9.4,.22,2100),(10.2,.13,1490)]:
                st=round(a*SR);u=np.arange(round(length*SR))/SR
                ph=2*np.pi*(hz*u+350*u*u/max(length,.01))+0.18*np.sin(2*np.pi*19*u)
                chirp=(np.sin(ph)+.10*np.sin(2*ph))*env(u,.018,.055)
                x[st:st+u.size]+=chirp*(.75 if ch==int(a)%2 else .4)
        else: # One short dry wood/stone work pulse; only on actual progress.
            x=np.zeros_like(t)
            for a in [.06,.46,.82]:
                st=round(a*SR);u=np.arange(round(.25*SR))/SR
                v=RNG.standard_normal(u.size)
                hit=(.45*np.sin(2*np.pi*270*u)+.2*np.sin(2*np.pi*460*u)+.18*v)*np.exp(-18*u)*env(u,.007,.06)
                x[st:st+u.size]+=hit
        out[:,ch]=x
    out-=out.mean(axis=0)
    if kind=="work":out*=env(t,.015,.12)[:,None]
    rms=max(1e-9,math.sqrt(float(np.mean(out**2))))
    target=-28 if kind in ["rain","wind","crowd"] else -32 if kind in ["birds","water"] else -27
    gain=min(10**(target/20)/rms,10**(-8/20)/max(1e-9,float(np.abs(out).max())))
    return (out*gain).astype("<f4")

def main():
    global RNG,N,SECONDS
    p=argparse.ArgumentParser()
    p.add_argument("--output-dir",type=Path,default=OUT.parent)
    p.add_argument("--check",action="store_true",help="Regenerate selected files into temporary output and compare exact encoded bytes")
    p.add_argument("--initial-title",action="store_true",help="Regenerate the archived first title preview")
    p.add_argument("--edm-preview",action="store_true",help="Regenerate the archived EDM audition (not active runtime)")
    p.add_argument("--only",choices=[name for name,*_ in TRACKS]+["ambient_birds","ambient_crowd","ambient_rain","ambient_wind","ambient_work","ambient_water"])
    args=p.parse_args()
    receipt=[]
    temporary=tempfile.TemporaryDirectory(prefix="originfall-score-check-") if args.check else None
    actual_dir=Path(temporary.name) if temporary else args.output_dir
    for index,(name,title,voices,melody,beat,style) in enumerate(TRACKS):
        if (args.initial_title or args.edm_preview) and index!=0:continue
        if args.only and args.only!=name:continue
        if index==0 and not (args.initial_title or args.edm_preview):
            # Aman selected option C; preserve the exact game-ready master,
            # independently reproducible by theme_candidates/compose_five_titles.py.
            source=ROOT/"verification/audio/theme_candidates/C_Under_an_Unwritten_Sky.ogg"
            data=source.read_bytes()
            if hashlib.sha256(data).hexdigest()!="38d07845378532fd466d632359974ce42a61798beda441e42357f5ec55221f8c":
                raise SystemExit("Selected original score master differs from its verified digest")
            out=actual_dir/(name+".ogg")
            out.parent.mkdir(parents=True,exist_ok=True);out.write_bytes(data)
            raw=subprocess.check_output(["ffmpeg","-v","error","-i",str(out),"-f","f32le","-ar",str(SR),"-ac","2","-"])
            pcm=np.frombuffer(raw,dtype="<f4").reshape(-1,2)
            receipt.append(stat(name,pcm,out))
            continue
        RNG=np.random.default_rng(20270102+index*911)
        SECONDS=60 if index==0 and args.edm_preview else len(voices)*4*beat
        N=round(SR*SECONDS)
        pcm=compose_title_edm() if index==0 and args.edm_preview else compose(voices,melody,beat,style)
        if args.initial_title:name="originfall_theme_preview_v1"
        if args.edm_preview:name="originfall_theme_preview_edm"
        out=actual_dir/(name+".ogg");encode(pcm,out,title)
        receipt.append(stat(name,pcm,out))
    for index,(name,seconds) in enumerate([("birds",12),("crowd",8),("rain",8),("wind",8),("work",1.25),("water",12)]):
        if args.initial_title or args.edm_preview:continue
        if args.only and args.only!="ambient_"+name:continue
        RNG=np.random.default_rng(20270110+index*41)
        out=actual_dir/("ambient_"+name+".ogg");pcm=ambience(name,seconds)
        encode(pcm,out,"OriginFall original "+name,"1")
        receipt.append(stat("ambient_"+name,pcm,out))
    if temporary:
        for row in receipt:
            name=row["id"]+".ogg"
            if (args.output_dir/name).read_bytes()!=(actual_dir/name).read_bytes():
                raise SystemExit("Deterministic render mismatch: "+name)
        temporary.cleanup()
    print(json.dumps(receipt,indent=2))
def stat(name,pcm,out):
    return {"id":name,"duration_s":round(len(pcm)/SR,4),"frames":len(pcm),"sample_rate":SR,"channels":2,"rms_dbfs":round(20*math.log10(float(np.sqrt(np.mean(pcm**2)))),2),"peak_dbfs":round(20*math.log10(float(np.abs(pcm).max())),2),"seam_max_step":round(float(np.max(np.abs(pcm[0]-pcm[-1]))),6),"bytes":out.stat().st_size,"sha256":hashlib.sha256(out.read_bytes()).hexdigest()}
if __name__=="__main__":main()
