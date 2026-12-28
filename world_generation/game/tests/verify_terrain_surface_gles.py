"""Raster actual sampled Godot mesh + extracted material GLSL math on EGL GLES3.
Not a Godot screenshot or physical-device performance result; approximated direct
and ambient lighting is the same across before/after, using actual solar state.
"""
import ctypes as C
import json, math, os, pathlib
import numpy as np
from PIL import Image, ImageDraw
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
W=600;H=360
surf=fn(egl,'eglCreatePbufferSurface',P,[P,P,C.POINTER(I)])(d,cfg,(I*5)(0x3057,W,0x3056,H,0x3038))
assert ctx and surf and fn(egl,'eglMakeCurrent',U,[P,P,P,P])(d,surf,surf,ctx)
driver=g('glGetString',C.c_char_p,U)(0x1F01).decode()
version=g('glGetString',C.c_char_p,U)(0x1F02).decode()
base=pathlib.Path(__file__).parents[2]
qa=pathlib.Path(os.environ['TERRAIN_QA_DIR'])
fixture=json.loads((qa/'terrain_fixture.json').read_text())
# Compile the actual terrain fragment body without duplicating its material
# equations. Godot's engine-owned lighting pass is approximated below.
source=(base/'terrain_surface.gdshader').read_text()
body=source.split('void fragment() {',1)[1].rsplit('}',1)[0]
vs="""#version 300 es
precision highp float;
uniform mat4 MV, MVP;
uniform vec2 detail_phase;
layout(location=0) in vec3 point;
layout(location=1) in vec3 normal;
layout(location=2) in vec4 mesh_color;
layout(location=3) in vec2 conditions;
out vec2 surface_xz;
out float slope_factor;
out vec3 v_pos,v_normal;
out vec4 v_color;
out vec2 v_conditions;
void main(){
  surface_xz=point.xz+detail_phase;
  slope_factor=1.0-abs(normalize(normal).y);
  v_pos=(MV*vec4(point,1.)).xyz;
  v_normal=normalize(mat3(MV)*normal);
  v_color=mesh_color;
  v_conditions=conditions;
  gl_Position=MVP*vec4(point,1.);
}
"""
fs="""#version 300 es
precision highp float;
precision highp int;
uniform sampler2D detail_texture;
uniform int detail_level, prior_material;
uniform vec3 ambient_color,sun_color,sun_direction;
uniform float ambient_energy,sun_energy;
in vec2 surface_xz;
in float slope_factor;
in vec3 v_pos,v_normal;
in vec4 v_color;
in vec2 v_conditions;
out vec4 frag;
void main(){
  vec3 VERTEX=v_pos;
  vec3 NORMAL=normalize(v_normal);
  vec4 COLOR=v_color;
  vec2 UV2=v_conditions;
  vec3 ALBEDO=COLOR.rgb;
  float ROUGHNESS=.95;
  float METALLIC=0.;
  if(prior_material==0){
"""+body+"""
  }
  // Same neutral approximation of diffuse lighting in both panels. The
  // actual Godot shader uses Burley diffuse and Schlick GGX specular.
  vec3 lighting=ambient_color*ambient_energy + sun_color*sun_energy*max(dot(NORMAL,sun_direction),0.0)*0.55;
  frag=vec4(clamp(ALBEDO*lighting,0.,1.),1.);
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
def location(name):return loc(pr,name.encode())
def u1(name,val):g('glUniform1f',None,I,F)(location(name),val)
def ub(name,val):g('glUniform1i',None,I,I)(location(name),int(val))
def u2(name,v):g('glUniform2f',None,I,F,F)(location(name),*v)
def u3(name,v):g('glUniform3f',None,I,F,F,F)(location(name),*v)
def matrix(name,m):
    a=np.ascontiguousarray(np.asarray(m,dtype=np.float32).T)
    g('glUniformMatrix4fv',None,I,I,U,P)(location(name),1,0,a.ctypes.data)
tex=U();g('glGenTextures',None,I,C.POINTER(U))(1,C.byref(tex))
g('glBindTexture',None,U,U)(0x0DE1,tex)
image=np.ascontiguousarray(Image.open(base/'game/assets/terrain_detail.png').convert('RGB'))
g('glTexImage2D',None,U,I,I,I,I,I,U,U,P)(0x0DE1,0,0x8051,image.shape[1],image.shape[0],0,0x1907,0x1401,image.ctypes.data)
for p,v in [(0x2801,0x2703),(0x2800,0x2601),(0x2802,0x2901),(0x2803,0x2901)]:g('glTexParameteri',None,U,U,I)(0x0DE1,p,v)
g('glGenerateMipmap',None,U)(0x0DE1);ub('detail_texture',0)
g('glViewport',None,I,I,I,I)(0,0,W,H);g('glEnable',None,U)(0x0B71)
buf=(U*5)();g('glGenBuffers',None,I,C.POINTER(U))(5,buf)
def camera(zoom):
    eye=np.array([0,zoom*.8,zoom*.78]);forward=eye/np.linalg.norm(eye)
    right=np.cross([0,1,0],forward);right/=np.linalg.norm(right);up=np.cross(forward,right)
    mv=np.eye(4);mv[:3,:3]=np.stack([right,up,forward]);mv[:3,3]=-mv[:3,:3]@eye
    focal=1/math.tan(math.radians(52)/2);near=.5;far=2500
    projection=np.zeros((4,4));projection[0,0]=focal/(W/H);projection[1,1]=focal;projection[2,2]=-(far+near)/(far-near);projection[2,3]=-2*far*near/(far-near);projection[3,2]=-1
    return mv,projection@mv
def render(row,light_name,zoom,prior,quality):
    light=row[light_name];mv,mvp=camera(zoom)
    g('glClearColor',None,F,F,F,F)(*light['sky']);g('glClear',None,U)(0x4100)
    matrix('MV',mv);matrix('MVP',mvp);u2('detail_phase',row['phase'])
    ub('prior_material',prior);ub('detail_level',quality)
    u3('sun_direction',mv[:3,:3]@np.array(light['direction']))
    u3('sun_color',light['sun_color'][:3]);u3('ambient_color',light['ambient_color'][:3])
    u1('sun_energy',light['sun']);u1('ambient_energy',light['ambient'])
    for mesh in row['chunks']:
        for i,k in enumerate(('vertices','normals','colors','conditions')):
            a=np.ascontiguousarray(mesh[k],dtype=np.float32)
            g('glBindBuffer',None,U,U)(0x8892,buf[i]);g('glBufferData',None,U,C.c_ssize_t,P,U)(0x8892,a.nbytes,a.ctypes.data,0x88E4)
            g('glEnableVertexAttribArray',None,U)(i);g('glVertexAttribPointer',None,U,I,U,U,I,P)(i,a.shape[1],0x1406,0,0,None)
        idx=np.ascontiguousarray(mesh['indices'],dtype=np.uint32)
        g('glBindBuffer',None,U,U)(0x8893,buf[4]);g('glBufferData',None,U,C.c_ssize_t,P,U)(0x8893,idx.nbytes,idx.ctypes.data,0x88E4)
        g('glDrawElements',None,U,I,U,P)(0x0004,idx.size,0x1405,None)
    out=np.empty((H,W,4),dtype=np.uint8)
    g('glReadPixels',None,I,I,I,I,U,U,P)(0,0,W,H,0x1908,0x1401,out.ctypes.data)
    assert g('glGetError',U)()==0
    return np.flipud(out).copy()
cases=[('snow','noon',260),('snow','night',260),('snow','noon',80),('woodland','noon',80),('desert','noon',80)]
sheet=Image.new('RGB',(W*4,(H+28)*len(cases)),(25,29,35));draw=ImageDraw.Draw(sheet)
results=[]
for r,(site,light,zoom) in enumerate(cases):
    row=fixture[site]
    outputs=[render(row,light,zoom,prior,quality) for prior,quality in [(1,0),(0,0),(0,1),(0,2)]]
    changes=[int(np.count_nonzero(np.any(x[:,:,:3]!=outputs[0][:,:,:3],axis=2))) for x in outputs[1:]]
    assert all(v>1000 for v in changes),(site,light,changes)
    for c,(im,label) in enumerate(zip(outputs,['Prior vertex color','Performance','Balanced','Detail'])):
        x=c*W;y=r*(H+28);sheet.paste(Image.fromarray(im[:,:,:3]),(x,y+28))
        draw.text((x+8,y+5),f'{site} {light}, zoom {zoom} | {label}',fill=(244,244,244))
    results.append(dict(site=site,light=light,zoom=zoom,temperature=row['temperature'],snow=row['snow'],humidity=row['humidity'],changed_pixels=changes))
sheet.save(qa/'terrain_surface_gles.jpg',quality=93)
report={'renderer':driver,'version':version,'actual_meshes':25,'vertices_per_mesh':289,'indices_per_mesh':1536,'material_equations_compiled_from_shader':True,'approximate_neutral_lighting_not_godot_screenshot':True,'physical_device':False,'cases':results}
(qa/'terrain_surface_gles.json').write_text(json.dumps(report,indent=2)+'\n')
print('TERRAIN SURFACE GLES '+json.dumps(report))
