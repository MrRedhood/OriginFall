"""Original, individual visual morphology for the five existing canonical founders.
These are artist choices preserving established IDs, rig proportions, palette and
hair-family silhouettes; not demographic stereotypes or new biological canon.
"""
import math
from math import pi
SPECS={
 'om':dict(jaw=.88,chin=.46,cheek=1.00,face_width=.985,nose_proj=.325,nose_width=.17,bridge=.13,eye_sep=.435,eye_width=.165,eye_height=.0280,eye_tilt=.008,eye_q=.576,brow_arch=.020,brow_angle=-.005,mouth_width=.295,mouth_asym=.006,chin_proj=.20,hairline=.765,part=-.40,hair=2,ear=.99,seed=1891),
 'mira':dict(jaw=.77,chin=.39,cheek=1.025,face_width=.965,nose_proj=.31,nose_width=.184,bridge=.12,eye_sep=.427,eye_width=.171,eye_height=.0270,eye_tilt=.010,eye_q=.573,brow_arch=.028,brow_angle=.006,mouth_width=.323,mouth_asym=-.004,chin_proj=.16,hairline=.782,part=.55,hair=3,ear=.94,seed=2811),
 'ananya':dict(jaw=.73,chin=.37,cheek=.975,face_width=.942,nose_proj=.35,nose_width=.148,bridge=.15,eye_sep=.448,eye_width=.161,eye_height=.0285,eye_tilt=-.005,eye_q=.581,brow_arch=.036,brow_angle=-.003,mouth_width=.287,mouth_asym=.010,chin_proj=.20,hairline=.739,part=-.64,hair=0,ear=1.02,seed=2312),
 'kavya':dict(jaw=.835,chin=.49,cheek=1.065,face_width=1.025,nose_proj=.28,nose_width=.193,bridge=.11,eye_sep=.415,eye_width=.174,eye_height=.0275,eye_tilt=.004,eye_q=.569,brow_arch=.025,brow_angle=.012,mouth_width=.310,mouth_asym=-.007,chin_proj=.145,hairline=.775,part=-.25,hair=2,ear=.96,seed=2513),
 'ishita':dict(jaw=.805,chin=.405,cheek=.995,face_width=.968,nose_proj=.365,nose_width=.162,bridge=.155,eye_sep=.446,eye_width=.166,eye_height=.0260,eye_tilt=.016,eye_q=.578,brow_arch=.025,brow_angle=-.008,mouth_width=.302,mouth_asym=.004,chin_proj=.19,hairline=.792,part=.71,hair=4,ear=1.04,seed=3014),
}
QMIN=-.36
def profile(s):
 return [(0,.54),(.055,.64),(.115,.75),(.20,s['jaw']),(.29,.92*s['cheek']),(.40,1.00*s['cheek']),(.52,1.025),(.63,1.0),(.75,.91),(.85,.75),(.94,.46),(1,.045)]
def width(q,s):
 pr=profile(s);q=max(0,min(1,q))
 for i,((qa,ra),(qb,rb)) in enumerate(zip(pr,pr[1:])):
  if q<=qb:
   t=(q-qa)/(qb-qa);span=qb-qa
   qp,rp=pr[max(0,i-1)];qn,rn=pr[min(len(pr)-1,i+2)]
   da=(rb-rp)/max(.001,qb-qp);db=(rn-ra)/max(.001,qn-qa)
   return max(.045,(2*t*t*t-3*t*t+1)*ra+(t*t*t-2*t*t+t)*span*da+(-2*t*t*t+3*t*t)*rb+(t*t*t-t*t)*span*db)
 return .045
def mouth_q(xn,s):
 t=xn/max(s['mouth_width'],1e-6)
 return .265+s['mouth_asym']*t+.0045*math.exp(-((abs(t)-.35)/.26)**2)-.003*min(1,abs(t))**1.5
def head_uv(a,q):
 # UV source coordinates top half: horizontal angle full wrap, q neck through scalp.
 return (.007+.986*a/(2*pi),.507+.486*max(0,min(1,(q-QMIN)/(1-QMIN))))
def hair_uv(u,v):return (.007+.486*u,.007+.486*v)
def eye_uv(u,v):return (.507+.236*u,.257+.236*v)
def ear_uv(u,v):return (.757+.236*u,.257+.236*v)

def lid_uv(u,v):return (.507+.486*u,.007+.236*v)
