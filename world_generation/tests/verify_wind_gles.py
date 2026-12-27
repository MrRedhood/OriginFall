"""Run exact spatial vertex equation in offscreen GLES3 transform feedback.
Not a Godot GPU renderer test; validates its arithmetic in actual Mesa GL ES.
"""
import ctypes as C, os, pathlib, re, math
os.environ['EGL_PLATFORM']='surfaceless'
egl=C.CDLL('libEGL.so.1'); gl=C.CDLL('libGLESv2.so.2')
I=C.c_int; U=C.c_uint; P=C.c_void_p; F=C.c_float
def fn(lib,name,ret,args):
 f=getattr(lib,name);f.restype=ret;f.argtypes=args;return f
get=fn(egl,'eglGetDisplay',P,[P]);d=get(None)
assert d
assert fn(egl,'eglInitialize',U,[P,C.POINTER(I),C.POINTER(I)])(d,None,None)
assert fn(egl,'eglBindAPI',U,[U])(0x30A0)
attrs=(I*9)(0x3033,1,0x3040,0x40,0x3024,8,0x3023,8,0x3038)
cfg=P(); n=I()
assert fn(egl,'eglChooseConfig',U,[P,C.POINTER(I),C.POINTER(P),I,C.POINTER(I)])(d,attrs,C.byref(cfg),1,C.byref(n)) and n.value
ctx=fn(egl,'eglCreateContext',P,[P,P,P,C.POINTER(I)])(d,cfg,None,(I*3)(0x3098,3,0x3038))
surf=fn(egl,'eglCreatePbufferSurface',P,[P,P,C.POINTER(I)])(d,cfg,(I*5)(0x3057,1,0x3056,1,0x3038))
assert ctx and surf and fn(egl,'eglMakeCurrent',U,[P,P,P,P])(d,surf,surf,ctx)
getstring=fn(gl,'glGetString',C.c_char_p,[U]);print(getstring(0x1F01).decode(),getstring(0x1F02).decode())
src=(pathlib.Path(__file__).parents[1]/'vegetation_wind.gdshader').read_text()
body=src.split('void vertex() {',1)[1].split('void fragment()',1)[0].rsplit('}',1)[0]
# Same expressions, GLES input naming replaces engine-provided builtins.
vsrc='''#version 300 es
precision highp float;
uniform float plant_bottom,plant_height,flex,response_exponent,flutter,wind_m_s,visual_seconds;
uniform vec2 wind_direction;
uniform bool moving;
uniform mat4 MODEL_MATRIX;
uniform vec4 INSTANCE_CUSTOM;
in vec3 point;
out vec3 result;
float instance_leaf_phase;
void main(){vec3 VERTEX=point;
'''+body+'\nresult=VERTEX; gl_Position=vec4(VERTEX,1.0);}'
def shader(kind,src):
 sh=fn(gl,'glCreateShader',U,[U])(kind); a=C.c_char_p(src.encode());fn(gl,'glShaderSource',None,[U,I,C.POINTER(C.c_char_p),P])(sh,1,C.byref(a),None);fn(gl,'glCompileShader',None,[U])(sh)
 ok=I();fn(gl,'glGetShaderiv',None,[U,U,C.POINTER(I)])(sh,0x8B81,C.byref(ok))
 if not ok.value:
  b=C.create_string_buffer(4096);fn(gl,'glGetShaderInfoLog',None,[U,I,P,P])(sh,4096,None,b);raise AssertionError(b.value)
 return sh
vs=shader(0x8B31,vsrc);fs=shader(0x8B30,'#version 300 es\nprecision highp float;out vec4 frag;void main(){frag=vec4(1.0);}')
p=fn(gl,'glCreateProgram',U,[])()
for s in [vs,fs]:fn(gl,'glAttachShader',None,[U,U])(p,s)
vary=(C.c_char_p*1)(b'result');fn(gl,'glTransformFeedbackVaryings',None,[U,I,C.POINTER(C.c_char_p),U])(p,1,vary,0x8C8C)
fn(gl,'glLinkProgram',None,[U])(p);ok=I();fn(gl,'glGetProgramiv',None,[U,U,C.POINTER(I)])(p,0x8B82,C.byref(ok));assert ok.value
fn(gl,'glUseProgram',None,[U])(p)
loc=fn(gl,'glGetUniformLocation',I,[U,C.c_char_p]); u1=fn(gl,'glUniform1f',None,[I,F])
def param(key,value):u1(loc(p,key.encode()),value)
for key,value in dict(plant_bottom=0,plant_height=2,flex=.065,response_exponent=2.8,flutter=.014,visual_seconds=0).items():param(key,value)
fn(gl,'glUniform2f',None,[I,F,F])(loc(p,b'wind_direction'),1,0)
fn(gl,'glUniform4f',None,[I,F,F,F,F])(loc(p,b'INSTANCE_CUSTOM'),.23,0,0,0)
fn(gl,'glUniform1i',None,[I,I])(loc(p,b'moving'),1)
fn(gl,'glUniformMatrix4fv',None,[I,I,U,C.POINTER(F)])(loc(p,b'MODEL_MATRIX'),1,0,(F*16)(1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1))
buf=(U*2)();fn(gl,'glGenBuffers',None,[I,C.POINTER(U)])(2,buf);bind=fn(gl,'glBindBuffer',None,[U,U]);data=fn(gl,'glBufferData',None,[U,C.c_ssize_t,P,U])
bind(0x8892,buf[0]);points=(F*9)(0,0,0,0,1,0,0,2,0);data(0x8892,36,points,0x88E4)
a=fn(gl,'glGetAttribLocation',I,[U,C.c_char_p])(p,b'point');fn(gl,'glEnableVertexAttribArray',None,[U])(a);fn(gl,'glVertexAttribPointer',None,[U,I,U,U,I,P])(a,3,0x1406,0,0,None)
bind(0x8C8E,buf[1]);data(0x8C8E,36,None,0x88E8);fn(gl,'glBindBufferBase',None,[U,U,U])(0x8C8E,0,buf[1]);fn(gl,'glEnable',None,[U])(0x8C89)
def run(speed,t,flex=.065):
 param('wind_m_s',speed);param('visual_seconds',t);param('flex',flex)
 fn(gl,'glBeginTransformFeedback',None,[U])(0)
 fn(gl,'glDrawArrays',None,[U,I,I])(0,0,3)
 fn(gl,'glEndTransformFeedback',None,[])()
 bind(0x8C8E,buf[1]);m=fn(gl,'glMapBufferRange',P,[U,C.c_ssize_t,C.c_ssize_t,U])(0x8C8E,0,36,1);assert m
 result=list((F*9).from_address(m));fn(gl,'glUnmapBuffer',U,[U])(0x8C8E)
 return result
def tip(a):return math.hypot(a[6],a[8])
calm=run(0,0);slow=run(4,0);fast=run(24,0);later=run(24,1);flexible=run(24,0,.29)
assert calm==list(points)
assert fast[:3]==list(points)[:3]
assert tip(fast)>tip(slow)>0
assert tip(flexible)>tip(fast)
assert later!=fast and run(24,0)==fast
print('GLES WIND: calm %.5f slow %.5f strong %.5f flexible %.5f; anchored root; temporal deformation distinct; repeat exact.'%(tip(calm),tip(slow),tip(fast),tip(flexible)))
