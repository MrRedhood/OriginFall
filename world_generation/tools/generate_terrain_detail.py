#!/usr/bin/env python3
"""Original, deterministic periodic packed texture for terrain presentation only."""
from pathlib import Path
from random import Random
from PIL import Image
from math import floor
N=256
r=Random(82172026)
def field(side):
    grid=[[r.random() for _ in range(side)] for _ in range(side)]
    def sample(x,y):
        u=x*side/N; v=y*side/N
        i=floor(u); j=floor(v)
        a=u-i; b=v-j
        a=a*a*(3-2*a); b=b*b*(3-2*b)
        l=grid[j%side][i%side]*(1-a)+grid[j%side][(i+1)%side]*a
        h=grid[(j+1)%side][i%side]*(1-a)+grid[(j+1)%side][(i+1)%side]*a
        return l*(1-b)+h*b
    return sample
f=[field(k) for k in (4,9,19,41,97,181)]
out=Image.new('RGB',(N,N))
def byte(v): return round(max(0,min(1,v))*255)
out.putdata([(byte(.53*f[0](x,y)+.28*f[1](x,y)+.19*f[2](x,y)),
              byte(.32*f[2](x,y)+.39*f[3](x,y)+.20*f[4](x,y)+.09*f[5](x,y)),
              byte(.22*f[2](x,y)+.48*f[3](x,y)+.22*f[4](x,y)+.08*f[5](x,y)))
             for y in range(N) for x in range(N)])
out.save(Path(__file__).resolve().parents[1]/'game/assets/terrain_detail.png',optimize=True)
