"""Offscreen GLES3 compilation/raster of exact weather shader. Synthetic camera fixture, not Godot viewport or Android performance."""
import ctypes as C
import io,json,math,os,pathlib,struct
import numpy as np
from PIL import Image,ImageDraw
os.environ['EGL_PLATFORM']='surfaceless'
egl=C.CDLL('libEGL.so.1');gl=C.CDLL('libGLESv2.so.2')
I=C.c_int;U=C.c_uint;P=C.c_void_p;F=C.c_float
def fn(lib,name,ret,args):
    f=getattr(lib,name);f.restype=ret;f.argtypes=args;return f
def g(name,ret,*args):return fn(gl,name,ret,list(args))
d=fn(egl,'eglGetDisplay',P,[P])(None);assert d
assert fn(egl,'eglInitialize',U,[P,C.POINTER(I),C.POINTER(I)])(d,None,None)
assert fn(egl,'eglBindAPI',U,[U])(0x30A0)
attrs=(I*13)(0x3033,1,0x3040,0x40,0x3024,8,0x3023,8,0x3022,8,0x3025,24,0x3038)
cfg=P();n=I()
assert fn(egl,'eglChooseConfig',U,[P,C.POINTER(I),C.POINTER(P),I,C.POINTER(I)])(d,attrs,C.byref(cfg),1,C.byref(n)) and n.value
ctx=fn(egl,'eglCreateContext',P,[P,P,P,C.POINTER(I)])(d,cfg,None,(I*3)(0x3098,3,0x3038))
W=640;H=340
surf=fn(egl,'eglCreatePbufferSurface',P,[P,P,C.POINTER(I)])(d,cfg,(I*5)(0x3057,W,0x3056,H,0x3038))
assert ctx and surf and fn(egl,'eglMakeCurrent',U,[P,P,P,P])(d,surf,surf,ctx)
driver=g('glGetString',C.c_char_p,U)(0x1F01).decode()
version=g('glGetString',C.c_char_p,U)(0x1F02).decode()


def shader(kind,src):
    sh=g('glCreateShader',U,U)(kind);a=C.c_char_p(src.encode())
    g('glShaderSource',None,U,I,C.POINTER(C.c_char_p),P)(sh,1,C.byref(a),None)
    g('glCompileShader',None,U)(sh);ok=I();g('glGetShaderiv',None,U,U,C.POINTER(I))(sh,0x8B81,C.byref(ok))
    if not ok.value:
        b=C.create_string_buffer(8192);g('glGetShaderInfoLog',None,U,I,P,P)(sh,len(b),None,b);raise RuntimeError(b.value.decode())
    return sh

base=pathlib.Path(__file__).parents[1]
source=(base/'weather_particles.gdshader').read_text()
vbody=source.split('void vertex() {',1)[1].split('void fragment()',1)[0].rsplit('}',1)[0]
fbody=source.split('void fragment() {',1)[1].rsplit('}',1)[0]
vs="""#version 300 es
precision highp float;
uniform mat4 projection;
uniform vec3 drift;
uniform float TIME;
uniform bool snow;
layout(location=0) in vec3 point;
layout(location=1) in vec2 uv;
layout(location=2) in vec4 INSTANCE_CUSTOM;
out float particle_alpha;
out vec2 UV;
void main(){vec3 VERTEX=point;
"""+vbody+"""
UV=uv;
gl_Position=projection*vec4(VERTEX,1.0);}
"""
fs="""#version 300 es
precision highp float;
uniform bool snow;
uniform float strength,luminance;
in float particle_alpha;
in vec2 UV;
out vec4 frag;
void main(){
vec3 ALBEDO=vec3(0.0);float ALPHA=0.0;
"""+fbody+"""
frag=vec4(ALBEDO,ALPHA);}
"""
pr=g('glCreateProgram',U)()
for kind,src in [(0x8B31,vs),(0x8B30,fs)]:g('glAttachShader',None,U,U)(pr,shader(kind,src))
g('glLinkProgram',None,U)(pr);ok=I();g('glGetProgramiv',None,U,U,C.POINTER(I))(pr,0x8B82,C.byref(ok));assert ok.value
g('glUseProgram',None,U)(pr)
loc=g('glGetUniformLocation',I,U,C.c_char_p)
def u1(name,val):g('glUniform1f',None,I,F)(loc(pr,name.encode()),val)
def u3(name,v):g('glUniform3f',None,I,F,F,F)(loc(pr,name.encode()),*v)
def ub(name,val):g('glUniform1i',None,I,I)(loc(pr,name.encode()),int(val))
f=1/math.tan(math.radians(52)/2); aspect=W/H; near=.5; far=2500.
proj=np.eye(4,dtype=np.float32)
proj[:]=[[f/aspect,0,0,0],[0,f,0,0],[0,0,-(far+near)/(far-near),-2*far*near/(far-near)],[0,0,-1,0]]
proj=np.ascontiguousarray(proj.T)
g('glUniformMatrix4fv',None,I,I,U,P)(loc(pr,b'projection'),1,0,proj.ctypes.data)
g('glViewport',None,I,I,I,I)(0,0,W,H)
g('glEnable',None,U)(0x0BE2)
g('glBlendFunc',None,U,U)(0x0302,0x0303)
buf=(U*3)();g('glGenBuffers',None,I,C.POINTER(U))(3,buf)
quad=np.array([[-.5,-.5,0],[.5,-.5,0],[.5,.5,0],[-.5,-.5,0],[.5,.5,0],[-.5,.5,0]],dtype='f')
uv=quad[:,:2]+.5
data=np.random.default_rng(92371).random((420,4),dtype=np.float32)
for i,raw in enumerate([quad,uv,data]):
    a=np.ascontiguousarray(raw)
    g('glBindBuffer',None,U)(0x8892,buf[i])
    g('glBufferData',None,U,C.c_ssize_t,P,U)(0x8892,a.nbytes,a.ctypes.data,0x88E4)
    g('glEnableVertexAttribArray',None,U)(i)
    g('glVertexAttribPointer',None,U,I,U,U,I,P)(i,a.shape[1],0x1406,0,0,None)
    g('glVertexAttribDivisor',None,U,U)(i,1 if i==2 else 0)
def render(count,snow,time):
    u1('TIME',time);ub('snow',snow)
    u3('drift',(2.0,-2.2,-2.0) if snow else (6.0,-10.8,-10.0))
    u1('strength',.92);u1('luminance',.8)
    g('glClearColor',None,F,F,F,F)(.14,.22,.28,1)
    g('glClear',None,U)(0x4000)
    if count:g('glDrawArraysInstanced',None,U,I,I,I)(0x0004,0,6,count)
    out=np.empty((H,W,4),dtype=np.uint8)
    g('glReadPixels',None,I,I,I,I,U,U,P)(0,0,W,H,0x1908,0x1401,out.ctypes.data)
    assert g('glGetError',U)()==0
    return np.flipud(out).copy()
clear=render(0,False,0);assert np.array_equal(clear,render(0,False,1))
rain=render(420,False,0);rain_later=render(420,False,1)
snow=render(420,True,0);snow_later=render(420,True,1)
def changed(a,b):return int(np.count_nonzero(np.any(a!=b,axis=2)))
assert changed(rain,clear)>60 and changed(rain,rain_later)>60
assert changed(snow,clear)>60 and changed(snow,snow_later)>60
assert changed(rain,snow)>60
out=pathlib.Path(os.environ['WEATHER_QA_DIR']);out.mkdir(parents=True,exist_ok=True)
gallery=Image.new('RGB',(3*W,H))
for i,im in enumerate([clear,rain,snow]):gallery.paste(Image.fromarray(im[:,:,:3]),(i*W,0))
gallery.save(out/'weather_particle_gles.png')
report={"renderer":driver,"version":version,"shader_compile_link":True,"clear_changed_pixels":0,"rain_changed":changed(rain,clear),"rain_time_changed":changed(rain,rain_later),"snow_changed":changed(snow,clear),"snow_time_changed":changed(snow,snow_later),"phase_difference":changed(rain,snow),"count_max":420,"actual_godot_render":False,"physical_device":False}
(out/'weather_particle_gles.json').write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps(report))
