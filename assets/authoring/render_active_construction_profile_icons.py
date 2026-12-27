#!/usr/bin/env python3
"""Render existing allowlisted construction R0 meshes into a compact transparent atlas.

Developer-only EGL/GLES3 + NumPy/Pillow; no Godot runtime dependency and no new
building geometry. Exact original pack hash and named node required for each icon.
"""
import argparse
import ctypes as C
import hashlib
import io
import json
import math
import os
from pathlib import Path
import struct
import numpy as np
from PIL import Image, ImageDraw

os.environ.setdefault("EGL_PLATFORM","surfaceless")
egl=C.CDLL("libEGL.so.1")
gl=C.CDLL("libGLESv2.so.2")
I=C.c_int;U=C.c_uint;P=C.c_void_p;F=C.c_float
W=H=192
TILE=96
COLS=10
def fn(lib,name,ret,args):
    f=getattr(lib,name);f.restype=ret;f.argtypes=args;return f
def g(name,ret,*args):return fn(gl,name,ret,list(args))
def sha(data):return hashlib.sha256(data).hexdigest()
def check(ok,message):
    if not ok:raise ValueError(message)

def setup():
    d=fn(egl,'eglGetDisplay',P,[P])(None);check(d,"EGL display unavailable")
    check(fn(egl,'eglInitialize',U,[P,C.POINTER(I),C.POINTER(I)])(d,None,None),"EGL init")
    check(fn(egl,'eglBindAPI',U,[U])(0x30A0),"EGL API")
    attrs=(I*15)(0x3033,1,0x3040,0x40,0x3024,8,0x3023,8,0x3022,8,0x3021,8,0x3025,24,0x3038)
    cfg=P();n=I()
    check(fn(egl,'eglChooseConfig',U,[P,C.POINTER(I),C.POINTER(P),I,C.POINTER(I)])(d,attrs,C.byref(cfg),1,C.byref(n)) and n.value,"RGBA8 GLES3 config")
    ctx=fn(egl,'eglCreateContext',P,[P,P,P,C.POINTER(I)])(d,cfg,None,(I*3)(0x3098,3,0x3038))
    surf=fn(egl,'eglCreatePbufferSurface',P,[P,P,C.POINTER(I)])(d,cfg,(I*5)(0x3057,W,0x3056,H,0x3038))
    check(ctx and surf and fn(egl,'eglMakeCurrent',U,[P,P,P,P])(d,surf,surf,ctx),"GLES3 pbuffer")
    return d,ctx,surf

VS="""#version 300 es
precision highp float;
uniform mat4 MVP;
layout(location=0) in vec3 point;
layout(location=1) in vec3 normal;
layout(location=2) in vec2 coord;
layout(location=3) in vec4 vertex_color;
out vec3 position_world,normal_world;
out vec2 uv;
out vec4 color_value;
void main(){position_world=point;normal_world=normal;uv=coord;color_value=vertex_color;gl_Position=MVP*vec4(point,1.0);}
"""
FS="""#version 300 es
precision highp float;
uniform bool use_texture,use_normal,use_vertex_color;
uniform sampler2D atlas,normal_atlas;
uniform vec4 factor;
uniform float normal_scale;
in vec3 position_world,normal_world;
in vec2 uv;
in vec4 color_value;
out vec4 frag;
void main(){
    vec4 base=factor;
    if(use_texture)base*=texture(atlas,uv);
    if(use_vertex_color)base*=color_value;
    vec3 n=normalize(normal_world);
    if(use_normal){
        vec3 dx=dFdx(position_world),dy=dFdy(position_world);
        vec2 tx=dFdx(uv),ty=dFdy(uv);
        vec3 tangent=dx*ty.y-dy*tx.y;
        vec3 bitangent=-dx*ty.x+dy*tx.x;
        float det=tx.x*ty.y-tx.y*ty.x;
        if(abs(det)>1e-8&&length(tangent)>1e-7&&length(bitangent)>1e-7){
            vec3 map_n=texture(normal_atlas,uv).xyz*2.0-1.0;
            map_n.xy*=normal_scale;
            n=normalize(mat3(normalize(tangent)*sign(det),normalize(bitangent)*sign(det),n)*map_n);
        }
    }
    float direct=max(dot(n,normalize(vec3(0.45,0.82,0.39))),0.0);
    float fill=max(dot(n,normalize(vec3(-0.6,0.22,-0.65))),0.0);
    vec3 lit=base.rgb*(vec3(0.45,0.48,0.51)+direct*vec3(0.70,0.66,0.59)+fill*vec3(0.13,0.16,0.20));
    frag=vec4(pow(clamp(lit,0.0,1.0),vec3(1.0/2.2)),1.0);
}
"""
def shader(kind,src):
    sh=g('glCreateShader',U,U)(kind);a=C.c_char_p(src.encode())
    g('glShaderSource',None,U,I,C.POINTER(C.c_char_p),P)(sh,1,C.byref(a),None)
    g('glCompileShader',None,U)(sh);ok=I();g('glGetShaderiv',None,U,U,C.POINTER(I))(sh,0x8B81,C.byref(ok))
    if not ok.value:
        b=C.create_string_buffer(8192);g('glGetShaderInfoLog',None,U,I,P,P)(sh,len(b),None,b);raise RuntimeError(b.value.decode())
    return sh

def program():
    pr=g('glCreateProgram',U)()
    for kind,src in [(0x8B31,VS),(0x8B30,FS)]:g('glAttachShader',None,U,U)(pr,shader(kind,src))
    g('glLinkProgram',None,U)(pr);ok=I();g('glGetProgramiv',None,U,U,C.POINTER(I))(pr,0x8B82,C.byref(ok));check(ok.value,"GLES shader link")
    g('glUseProgram',None,U)(pr)
    return pr

def load_glb(path,expected):
    raw=path.read_bytes()
    check(sha(raw)==expected,"source GLB SHA mismatch: "+str(path))
    magic,version,total=struct.unpack_from('<4sII',raw)
    check(magic==b'glTF' and version==2 and total==len(raw),"invalid GLB: "+str(path))
    length,kind=struct.unpack_from('<II',raw,12);check(kind==0x4e4f534a,"not JSON")
    j=json.loads(raw[20:20+length]);l,t=struct.unpack_from('<II',raw,20+length)
    check(t==0x004e4942,"not BIN")
    return j,raw[28+length:28+length+l]

def accessor(j,b,index):
    a=j['accessors'][index];v=j['bufferViews'][a['bufferView']]
    check('sparse' not in a and v.get('buffer',0)==0,"unsupported accessor")
    typ={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]
    n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
    offset=v.get('byteOffset',0)+a.get('byteOffset',0)
    stride=v.get('byteStride',n*np.dtype(typ).itemsize)
    arr=np.ascontiguousarray(np.ndarray((a['count'],n),dtype=typ,buffer=b,offset=offset,strides=(stride,np.dtype(typ).itemsize)))
    if a.get('normalized'):arr=arr.astype(np.float32)/np.iinfo(arr.dtype).max
    return arr

def texture_pixels(j,b,tid):
    img=j['images'][j['textures'][tid]['source']];v=j['bufferViews'][img['bufferView']];off=v.get('byteOffset',0)
    encoded=b[off:off+v['byteLength']]
    return np.ascontiguousarray(np.array(Image.open(io.BytesIO(encoded)).convert('RGBA'))),sha(encoded)

def geometry(j,b,node_name):
    nodes=[n for n in j['nodes'] if n.get('name')==node_name]
    check(len(nodes)==1 and 'mesh' in nodes[0],"missing or ambiguous named mesh "+node_name)
    n=nodes[0];check(not any(k in n for k in ['translation','scale','rotation','matrix']),"unexpected transform "+node_name)
    parts=[]
    for p in j['meshes'][n['mesh']]['primitives']:
        check(p.get('mode',4)==4,"non-triangles "+node_name)
        a=p['attributes'];pos=accessor(j,b,a['POSITION']);normal=accessor(j,b,a['NORMAL'])
        uv=accessor(j,b,a['TEXCOORD_0']) if 'TEXCOORD_0' in a else np.zeros((len(pos),2),dtype=np.float32)
        vc=accessor(j,b,a['COLOR_0']) if 'COLOR_0' in a else np.ones((len(pos),4),dtype=np.float32)
        if vc.shape[1]==3:vc=np.column_stack([vc,np.ones(len(pos),dtype=np.float32)])
        ind=accessor(j,b,p['indices']).astype(np.uint32)
        check(ind.size%3==0 and ind.max()<len(pos),"bad triangle index")
        mat=j['materials'][p['material']]
        check(mat.get('alphaMode','OPAQUE')=='OPAQUE',"unexpected alpha mode")
        pbr=mat.get('pbrMetallicRoughness',{})
        pix,texture_hash=texture_pixels(j,b,pbr['baseColorTexture']['index']) if 'baseColorTexture' in pbr else (None,None)
        nmap,nmap_hash=texture_pixels(j,b,mat['normalTexture']['index']) if 'normalTexture' in mat else (None,None)
        check(pix is not None or 'COLOR_0' in a,"no source albedo or vertex colors")
        parts.append({'pos':pos,'normal':normal,'uv':uv,'vc':vc,'ind':ind,'vertex_color': 'COLOR_0' in a,
                      'albedo':pix,'albedo_sha256':texture_hash,'normal_map':nmap,'normal_sha256':nmap_hash,
                      'normal_strength':float(mat.get('normalTexture',{}).get('scale',1.0)),
                      'factor':pbr.get('baseColorFactor',[1,1,1,1]),'material':mat.get('name','')})
    return parts

def projection(parts):
    a=np.concatenate([p['pos'] for p in parts])
    forward=np.array([.62,.47,.74]);forward/=np.linalg.norm(forward)
    right=np.cross([0,1,0],forward);right/=np.linalg.norm(right)
    up=np.cross(forward,right);rot=np.stack([right,up,forward])
    pp=a@rot.T;lo=pp.min(0);hi=pp.max(0);center=(lo+hi)/2
    span=max(hi[0]-lo[0],hi[1]-lo[1])*.60
    check(span>1e-6,"zero extent")
    m=np.eye(4);m[:3,:3]=rot;m[:3,3]=-center
    return np.diag([1/span,1/span,-1/max(1.,hi[2]-lo[2]),1])@m

class Renderer:
    def __init__(self):
        self.ctx=setup();self.pr=program()
        self.driver=g('glGetString',C.c_char_p,U)(0x1F01).decode()
        self.version=g('glGetString',C.c_char_p,U)(0x1F02).decode()
        self.buf=(U*5)();g('glGenBuffers',None,I,C.POINTER(U))(5,self.buf)
        self.tex=(U*2)();g('glGenTextures',None,I,C.POINTER(U))(2,self.tex)
        for slot in range(2):
            g('glActiveTexture',None,U)(0x84C0+slot);g('glBindTexture',None,U,U)(0x0DE1,self.tex[slot])
            for k,v in [(0x2801,0x2601),(0x2800,0x2601),(0x2802,0x812F),(0x2803,0x812F)]:g('glTexParameteri',None,U,U,I)(0x0DE1,k,v)
        self.u1i('atlas',0);self.u1i('normal_atlas',1)
        g('glViewport',None,I,I,I,I)(0,0,W,H);g('glEnable',None,U)(0x0B71)
        g('glClearColor',None,F,F,F,F)(0,0,0,0)
    def loc(self,n):return g('glGetUniformLocation',I,U,C.c_char_p)(self.pr,n.encode())
    def u1i(self,n,v):g('glUniform1i',None,I,I)(self.loc(n),int(v))
    def u1f(self,n,v):g('glUniform1f',None,I,F)(self.loc(n),v)
    def u4(self,n,v):g('glUniform4f',None,I,F,F,F,F)(self.loc(n),*v)
    def matrix(self,n,m):
        a=np.ascontiguousarray(np.asarray(m,dtype=np.float32).T);g('glUniformMatrix4fv',None,I,I,U,P)(self.loc(n),1,0,a.ctypes.data)
    def upload(self,slot,pix):
        g('glActiveTexture',None,U)(0x84C0+slot);g('glBindTexture',None,U,U)(0x0DE1,self.tex[slot])
        g('glTexImage2D',None,U,I,I,I,I,I,U,U,P)(0x0DE1,0,0x8C43 if slot==0 else 0x8058,pix.shape[1],pix.shape[0],0,0x1908,0x1401,pix.ctypes.data)
    def render(self,parts):
        g('glClear',None,U)(0x4100);self.matrix('MVP',projection(parts))
        for p in parts:
            self.u1i('use_texture',p['albedo'] is not None);self.u1i('use_normal',p['normal_map'] is not None);self.u1i('use_vertex_color',p['vertex_color']);self.u4('factor',p['factor']);self.u1f('normal_scale',p['normal_strength'])
            if p['albedo'] is not None:self.upload(0,p['albedo'])
            if p['normal_map'] is not None:self.upload(1,p['normal_map'])
            for i,key in enumerate(['pos','normal','uv','vc']):
                a=np.ascontiguousarray(p[key],dtype=np.float32)
                g('glBindBuffer',None,U,U)(0x8892,self.buf[i]);g('glBufferData',None,U,C.c_ssize_t,P,U)(0x8892,a.nbytes,a.ctypes.data,0x88E4)
                g('glEnableVertexAttribArray',None,U)(i);g('glVertexAttribPointer',None,U,I,U,U,I,P)(i,a.shape[1],0x1406,0,0,None)
            indices=p['ind'];g('glBindBuffer',None,U,U)(0x8893,self.buf[4]);g('glBufferData',None,U,C.c_ssize_t,P,U)(0x8893,indices.nbytes,indices.ctypes.data,0x88E4)
            g('glDrawElements',None,U,I,U,P)(0x0004,indices.size,0x1405,None)
        pixels=np.empty((H,W,4),dtype=np.uint8);g('glReadPixels',None,I,I,I,I,U,U,P)(0,0,W,H,0x1908,0x1401,pixels.ctypes.data)
        check(g('glGetError',U)()==0,"GLES rendering error")
        return Image.fromarray(np.flipud(pixels).copy()).resize((TILE,TILE),Image.Resampling.LANCZOS)

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--game',type=Path,required=True,help='world_generation/game with exact staged GLBs')
    p.add_argument('--output',type=Path,required=True)
    p.add_argument('--pack',default='active_construction_profiles_001.png')
    p.add_argument('--reproduce',action='store_true',help='render exactly the existing pack bindings to an independent output directory; compare checksum')
    args=p.parse_args();out=args.output;out.mkdir(parents=True,exist_ok=True)
    defs=json.loads((args.game/'data/building_definitions.json').read_text())['records']
    active=json.loads((args.game/'data/building_asset_manifest.json').read_text())
    old=json.loads((args.game/'data/resource_icon_bindings.json').read_text())
    packs={r['file']:r for r in active['packs']}
    check(len(packs)==len(active['packs']) and active['model_count']==len(defs),"active manifest count")
    check(len({r['id'] for r in defs})==len(defs),"duplicate construction definition")
    if args.reproduce:
        check(args.pack in old['packs'],"no existing pack to reproduce")
        missing=[r for r in sorted(defs,key=lambda x:x['id']) if old['assets'].get(r['id'],{}).get('pack')==args.pack]
        check(out.resolve()!= (args.game/'resource_icons').resolve(),"reproduction must use an independent output directory")
    else:
        check(args.pack not in old['packs'],"existing icon pack must not be overwritten")
        missing=[r for r in sorted(defs,key=lambda x:x['id']) if r['id'] not in old['assets']]
    check(len(missing)>0,"already bound; do not duplicate")
    render=Renderer();rows=math.ceil(len(missing)/COLS)
    atlas=Image.new('RGBA',(COLS*TILE,rows*TILE));contact=Image.new('RGB',(COLS*128,rows*135),(23,31,34));draw=ImageDraw.Draw(contact)
    assets={};evidence=[];hashes=set()
    for idx,d in enumerate(missing):
        identifier=d['id'];pack=packs[d['pack_file']]
        check(identifier in pack['model_ids'],"definition not active in named pack")
        name=identifier+'_'+d['mesh_roles']['near']
        check(name in pack['mesh_names'],"R0 not approved")
        source=args.game/'building_assets'/d['pack_file']
        j,b=load_glb(source,pack['sha256'])
        parts=geometry(j,b,name)
        tile=render.render(parts);alpha=np.asarray(tile)[:,:,3]
        visible=int(np.count_nonzero(alpha>16));bbox=tile.getbbox();tile_hash=sha(tile.tobytes())
        check(visible>100 and visible<TILE*TILE*.9 and bbox is not None and bbox[0]>0 and bbox[1]>0 and bbox[2]<TILE and bbox[3]<TILE,"bad framed alpha: "+identifier+str(bbox))
        check(tile_hash not in hashes,"duplicate visual thumbnail "+identifier)
        hashes.add(tile_hash)
        coverage_rgba=np.array(tile).copy();coverage_rgba[coverage_rgba[:,:,3]<255,:3]=0
        coverage_rgba_hash=sha(coverage_rgba.tobytes())
        x=(idx%COLS)*TILE;y=(idx//COLS)*TILE;rect=[x,y,TILE,TILE]
        atlas.paste(tile,(x,y))
        assets[identifier]={'pack':args.pack,'rect':rect,'asset_id':identifier}
        if args.reproduce:check(assets[identifier]==old['assets'][identifier], 'existing rect/binding changed for '+identifier)
        evidence.append({'id':identifier,'name':d['name'],'source_runtime_glb':pack['repository_path'],'source_glb_sha256':pack['sha256'],
                         'source_node':name,'source_triangles':sum(p['ind'].size//3 for p in parts),'source_vertices':sum(len(p['pos']) for p in parts),
                         'source_materials':[{'name':p['material'],'albedo_sha256':p['albedo_sha256'],'normal_sha256':p['normal_sha256'],'vertex_color':p['vertex_color']} for p in parts],
                         'rect':rect,'tile_rgba_sha256':tile_hash,'coverage_and_opaque_rgba_sha256':coverage_rgba_hash,'visible_pixels':visible,'alpha_bounds':bbox})
        px=idx%COLS*128;py=idx//COLS*135
        contact.paste(tile.resize((118,118),Image.Resampling.BICUBIC),(px+5,py),tile.resize((118,118),Image.Resampling.BICUBIC))
        draw.text((px+5,py+119),identifier,fill=(236,242,239))
    png=out/args.pack;atlas.save(png,optimize=True)
    check(png.stat().st_size<2*1024*1024,"atlas compressed budget")
    pack_entry={'repository_path':'assets/icons/buildings/'+args.pack,'sha256':sha(png.read_bytes())}
    if args.reproduce:check(pack_entry==old['packs'][args.pack], 'rendered PNG differs from existing source checksum (driver differences possible); never overwrite original')
    delta={'schema':1,'packs':{args.pack:pack_entry},'assets':assets,'resources':{}}
    (out/'icon_additions.json').write_text(json.dumps(delta,ensure_ascii=False,indent=2)+'\n')
    report={'schema':1,'renderer':render.driver,'version':render.version,'source_pack_count':len({r['source_runtime_glb'] for r in evidence}),'active_count':len(defs),'new_icon_count':len(evidence),
            'preexisting_active_icons_preserved':len(defs)-len(evidence),'preexisting_icon_bindings_untouched':len(old['assets']),'atlas_size_px':list(atlas.size),'raw_rgba_bytes':atlas.width*atlas.height*4,'png_bytes':png.stat().st_size,
            'atlas_sha256':pack_entry['sha256'],'unique_tiles':len(hashes),'geometry_source':'actual approved R0 original GLB positions, indices, normals, exact albedo/normal texture or vertex colors, neutral lighting',
            'records':evidence}
    (out/'icon_qa_manifest.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
    contact.save(out/'icon_contact.jpg',quality=93)
    print(json.dumps({k:v for k,v in report.items() if k!='records'},indent=2))
if __name__=='__main__':main()
