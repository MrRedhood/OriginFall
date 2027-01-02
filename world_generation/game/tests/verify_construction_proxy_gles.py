"""Neutral GLES3 raster of actual original PBL mesh and material color multiplication. Not a Godot UI screenshot or physical device test."""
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
W=420;H=330
surf=fn(egl,'eglCreatePbufferSurface',P,[P,P,C.POINTER(I)])(d,cfg,(I*5)(0x3057,W,0x3056,H,0x3038))
assert ctx and surf and fn(egl,'eglMakeCurrent',U,[P,P,P,P])(d,surf,surf,ctx)
driver=g('glGetString',C.c_char_p,U)(0x1F01).decode()
version=g('glGetString',C.c_char_p,U)(0x1F02).decode()

base=pathlib.Path(__file__).parents[2]
vs="""#version 300 es
precision highp float;
uniform mat4 MVP;
layout(location=0) in vec3 point;
layout(location=1) in vec3 normal;
layout(location=2) in vec4 mesh_color;
out vec3 n;out vec4 c;
void main(){n=normal;c=mesh_color;gl_Position=MVP*vec4(point,1.0);}
"""
fs="""#version 300 es
precision highp float;
uniform vec4 tint;
uniform int vertex_color,unshaded;
in vec3 n;in vec4 c;out vec4 frag;
void main(){
vec4 albedo = tint*(vertex_color==1?c:vec4(1.0));
float light=unshaded==1?1.0:0.65+0.35*max(dot(normalize(n),normalize(vec3(.4,.8,.3))),0.0);
frag=vec4(albedo.rgb*light,albedo.a);
}
"""
def shader(kind,src):
    sh=g('glCreateShader',U,U)(kind);a=C.c_char_p(src.encode())
    g('glShaderSource',None,U,I,C.POINTER(C.c_char_p),P)(sh,1,C.byref(a),None)
    g('glCompileShader',None,U)(sh);ok=I();g('glGetShaderiv',None,U,U,C.POINTER(I))(sh,0x8B81,C.byref(ok))
    if not ok.value:
        b=C.create_string_buffer(8192);g('glGetShaderInfoLog',None,U,I,P,P)(sh,len(b),None,b);raise RuntimeError(b.value.decode())
    return sh
pr=g('glCreateProgram',U)()
for kind,src in [(0x8B31,vs),(0x8B30,fs)]:g('glAttachShader',None,U,U)(pr,shader(kind,src))
g('glLinkProgram',None,U)(pr);ok=I();g('glGetProgramiv',None,U,U,C.POINTER(I))(pr,0x8B82,C.byref(ok));assert ok.value
g('glUseProgram',None,U)(pr)
loc=g('glGetUniformLocation',I,U,C.c_char_p)
def u1(name,val):g('glUniform1f',None,I,F)(loc(pr,name.encode()),val)
def ub(name,val):g('glUniform1i',None,I,I)(loc(pr,name.encode()),int(val))
def u2(name,v):g('glUniform2f',None,I,F,F)(loc(pr,name.encode()),*v)
def u3(name,v):g('glUniform3f',None,I,F,F,F)(loc(pr,name.encode()),*v)
def u4(name,v):g('glUniform4f',None,I,F,F,F,F)(loc(pr,name.encode()),*v)
def matrix(name,m):
    a=np.ascontiguousarray(np.asarray(m,dtype=np.float32).T)
    g('glUniformMatrix4fv',None,I,I,U,P)(loc(pr,name.encode()),1,0,a.ctypes.data)

def glb(path,id):
    with open(path,'rb') as f:
        f.read(12);l,t=struct.unpack('<II',f.read(8));data=json.loads(f.read(l));l,t=struct.unpack('<II',f.read(8));binary=f.read(l)
    node=next(x for x in data['nodes'] if x.get('name')==id)
    parts=[]
    for p in data['meshes'][node['mesh']]['primitives']:
        def accessor(index):
            a=data['accessors'][index];v=data['bufferViews'][a['bufferView']]
            typ={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]
            num={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
            offset=v.get('byteOffset',0)+a.get('byteOffset',0)
            stride=v.get('byteStride',num*np.dtype(typ).itemsize)
            r=np.ascontiguousarray(np.ndarray((a['count'],num),dtype=typ,buffer=binary,offset=offset,strides=(stride,np.dtype(typ).itemsize)))
            return r.astype(np.float32)/np.iinfo(r.dtype).max if a.get('normalized') else r
        a=accessor(p['attributes']['POSITION']);n=accessor(p['attributes']['NORMAL']);c=accessor(p['attributes']['COLOR_0']);idx=accessor(p['indices']).astype(np.uint32)
        if c.shape[1]==3:c=np.column_stack([c,np.ones(len(c),np.float32)])
        parts.append((a,n,c,idx))
    return parts
def projection(parts):
    a=np.concatenate([p[0] for p in parts])
    forward=np.array([.66,.49,.71]);forward/=np.linalg.norm(forward)
    right=np.cross([0,1,0],forward);right/=np.linalg.norm(right)
    up=np.cross(forward,right);rot=np.stack([right,up,forward])
    proj=a@rot.T;lo=proj.min(0);hi=proj.max(0);center=(lo+hi)/2
    span=max(hi[0]-lo[0],hi[1]-lo[1])*0.60
    m=np.eye(4);m[:3,:3]=rot;m[:3,3]=-center
    return np.diag([1/span,W/(span*H),-1/max(1.,hi[2]-lo[2]),1])@m
source=(base/'game/scripts/building_presenter.gd').read_text()
assert 'Color(0.96,0.98,0.94,0.40)' in source
assert 'Color(0.98,0.99,0.97,0.75)' in source
assert 'Color(0.65,0.56,0.48)' in source
file=base/'game/building_assets/Priority_Industrial_002.glb'
r2=glb(file,'PBL-000014_R2');r1=glb(file,'PBL-000014_R1')
g('glViewport',None,I,I,I,I)(0,0,W,H);g('glEnable',None,U)(0x0B71)
g('glEnable',None,U)(0x0BE2);g('glBlendFunc',None,U,U)(0x0302,0x0303)
buf=(U*4)();g('glGenBuffers',None,I,C.POINTER(U))(4,buf)
def render(parts,tint,vertex,unshaded):
    g('glClearColor',None,F,F,F,F)(.15,.19,.23,1);g('glClear',None,U)(0x4100)
    matrix('MVP',projection(r1+r2));u4('tint',tint);ub('vertex_color',vertex);ub('unshaded',unshaded)
    for a,n,c,idx in parts:
        for i,d in enumerate([a,n,c]):
            d=np.ascontiguousarray(d,dtype=np.float32)
            g('glBindBuffer',None,U,U)(0x8892,buf[i]);g('glBufferData',None,U,C.c_ssize_t,P,U)(0x8892,d.nbytes,d.ctypes.data,0x88E4)
            g('glEnableVertexAttribArray',None,U)(i);g('glVertexAttribPointer',None,U,I,U,U,I,P)(i,d.shape[1],0x1406,0,0,None)
        g('glBindBuffer',None,U,U)(0x8893,buf[3]);g('glBufferData',None,U,C.c_ssize_t,P,U)(0x8893,idx.nbytes,idx.ctypes.data,0x88E4)
        g('glDrawElements',None,U,I,U,P)(0x0004,idx.size,0x1405,None)
    out=np.empty((H,W,4),dtype=np.uint8);g('glReadPixels',None,I,I,I,I,U,U,P)(0,0,W,H,0x1908,0x1401,out.ctypes.data)
    assert g('glGetError',U)()==0
    return np.flipud(out).copy()
renders=[render(r2,(.96,.98,.94,.40),False,True),render(r2,(.98,.99,.97,.75),False,True),render(r1,(1,1,1,1),True,False),render(r1,(.65,.56,.48,1),True,False)]
contact=Image.new('RGB',(W*2,(H+25)*2),(25,29,35));draw=ImageDraw.Draw(contact)
for i,(im,label) in enumerate(zip(renders,['Planned · translucent ivory architecture','Building · active ivory architecture','Complete · original R1 colors','Damaged · R1 shaded original colors'])):
    x=i%2*W;y=i//2*(H+25);contact.paste(Image.fromarray(im[:,:,:3]),(x,y+25));draw.text((x+8,y+5),label,fill=(244,244,244))
assert np.count_nonzero(np.any(renders[0]!=renders[1],axis=2))>1000
assert np.count_nonzero(np.any(renders[2]!=renders[3],axis=2))>1000
out=pathlib.Path(os.environ['CLARITY_QA_DIR']);out.mkdir(parents=True,exist_ok=True);contact.save(out/'construction_proxy_gles.jpg',quality=93)
result={"renderer":driver,"version":version,"actual_glb":"Priority_Industrial_002.glb","stable_id":"PBL-000014","R1_unique_vertex_colors":len(np.unique(np.concatenate([p[2] for p in r1]),axis=0)),"R2_unique_vertex_colors":len(np.unique(np.concatenate([p[2] for p in r2]),axis=0)),"plan_build_changed_pixels":int(np.count_nonzero(np.any(renders[0]!=renders[1],axis=2))),"complete_damage_changed_pixels":int(np.count_nonzero(np.any(renders[2]!=renders[3],axis=2))),"approximate_neutral_lighting_not_godot_screenshot":True,"physical_device":False}
(out/'construction_proxy_gles.json').write_text(json.dumps(result,indent=2)+'\n');print('CONSTRUCTION_PROXY_GLES '+json.dumps(result))
