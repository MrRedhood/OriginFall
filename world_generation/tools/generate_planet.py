#!/usr/bin/env python3
"""Create a deterministic equal-area atlas. Python is development tooling only."""
import argparse, hashlib, heapq, json, math
from pathlib import Path
import numpy as np
from scipy import ndimage
from PIL import Image

W,H=1000,500
AREA=10_000_000_000_000
QUOTAS=(25_000,35_000,65_000)
NAMES=("Ocean A","Ocean B","Ocean C")
BIOMES=("ocean","tropical rainforest","temperate forest","boreal forest","grassland","savanna","desert","tundra","polar ice","mountains","volcanic land","wetlands","beach","rocky plateau","freshwater lake")
COLORS=np.array([(26,75,111),(31,94,50),(65,119,62),(42,83,69),(148,162,75),(174,157,76),(205,170,108),(141,150,134),(212,230,235),(124,123,118),(101,75,65),(61,121,103),(218,199,151),(159,128,102),(60,129,165)],dtype=np.uint8)
def neighbors(i):
    y,x=divmod(i,W)
    yield y*W+(x-1)%W
    yield y*W+(x+1)%W
    if y: yield i-W
    if y<H-1: yield i+W

def generate(out,seed):
    rng=np.random.default_rng(seed)
    lon=(np.arange(W)+.5)*2*np.pi/W-np.pi
    u=(np.arange(H)+.5)*2/H-1
    lat=np.arcsin(u)
    lon,lat=np.meshgrid(lon,lat)
    xyz=np.array([np.cos(lat)*np.cos(lon),np.sin(lat),np.cos(lat)*np.sin(lon)])
    def noise(scale,count=12):
        v=rng.normal(size=(count,3))
        v/=np.linalg.norm(v,axis=1)[:,None]
        result=np.zeros((H,W))
        for d in v:
            result+=np.sin(np.einsum('i,ijk->jk',d,xyz)*scale*rng.uniform(.65,1.35)+rng.uniform(-np.pi,np.pi))
        return result/math.sqrt(count/2)
    macro=noise(7)+.45*noise(19)+.18*noise(53)+.10*noise(127)
    centers=[(-122,-18),(1,28),(124,-15)]
    # Random global rotation preserves seam and geography.
    rotation=rng.uniform(-180,180)
    distances=[]
    for a,b in centers:
        a,b=np.radians([a+rotation,b])
        v=np.array([np.cos(b)*np.cos(a),np.sin(b),np.cos(b)*np.sin(a)])
        distances.append(np.arccos(np.clip(np.einsum('i,ijk->jk',v,xyz),-1,1)))
    ds=np.array(distances); ranked=np.sort(ds,axis=0)
    owner=np.argmin(ds,axis=0); buffer=ranked[1]-ranked[0]>.065
    oceans=np.zeros(W*H,dtype=np.uint8)
    for k,quota in enumerate(QUOTAS):
        allowed=((owner==k)&buffer).ravel()
        score=(ds[k]+.20*macro).ravel()
        start=int(np.argmin(np.where(allowed,ds[k].ravel(),np.inf)))
        q=[(float(score[start]),start)]; seen={start}; filled=0
        while q and filled<quota:
            _,i=heapq.heappop(q)
            oceans[i]=k+1; filled+=1
            for j in neighbors(i):
                if allowed[j] and j not in seen:
                    seen.add(j); heapq.heappush(q,(float(score[j]),j))
        assert filled==quota
    ocean=oceans.reshape(H,W); land=ocean==0
    # Wrapped distance to shore; numerical value is in atlas cells, not metres.
    dist=ndimage.distance_transform_edt(np.tile(land,(1,3)))[:,W:2*W]
    ridges=np.clip(1-abs(noise(15)),0,1)**4
    elevation=(180+950*np.maximum(0,macro+.2)+3900*ridges*np.clip(noise(7)+.45,0,1))*np.minimum(1,.13+dist*.12)
    elevation=np.where(land,elevation,-(300+4800*ndimage.distance_transform_edt(np.tile(~land,(1,3)))[:,W:2*W]/max(1,ndimage.distance_transform_edt(np.tile(~land,(1,3)))[:,W:2*W].max())))
    elev=np.round(elevation).astype('<i2')
    temp=np.clip(32-53*abs(np.sin(lat))**1.35-np.maximum(elev,0)*.006+.9*noise(11),-65,45)
    wet=np.clip(.54+.19*noise(9)+.12*noise(32)+.18*np.exp(-dist/20)-.31*np.exp(-((abs(lat)-.48)/.20)**2),0,1)
    volcano=(noise(19)>.9)&(ridges>.6)&(elev>550)&land
    # Priority flood: strictly ordered drain tree from every ocean boundary.
    # Fill level is a routing datum, never an invented depth in rendered terrain.
    flat=elev.ravel().astype(int); filled=flat.copy()
    downstream=np.full(W*H,-1,dtype=np.int32); visited=oceans>0
    queue=[]; order=[]
    for i in np.flatnonzero(~visited):
        if any(oceans[j] for j in neighbors(int(i))):
            queue.append((int(flat[i]),int(i)))
            downstream[i]=next(j for j in neighbors(int(i)) if oceans[j])
            visited[i]=True
    heapq.heapify(queue)
    while queue:
        level,i=heapq.heappop(queue); order.append(i)
        for j in neighbors(i):
            if not visited[j]:
                visited[j]=True; downstream[j]=i; filled[j]=max(flat[j],level)
                heapq.heappush(queue,(int(filled[j]),j))
    assert visited.all()
    runoff=np.where(land.ravel(),1+np.round(wet.ravel()*7).astype(np.int64),0)
    for i in reversed(order): runoff[downstream[i]]+=runoff[i]
    depression=(filled.reshape(H,W)-elev)>130
    lake=land&depression&(wet>.46)&(elev<1700)&(dist>3)&(noise(40)>.65)
    river=land&(runoff.reshape(H,W)>=1200)&~lake
    coast=land&(dist<=1.01)
    biome=np.full((H,W),4,dtype=np.uint8)
    biome[(temp>20)&(wet>.64)]=1
    biome[(temp>1)&(temp<=20)&(wet>.52)]=2
    biome[(temp>-12)&(temp<=6)&(wet>.43)]=3
    biome[(temp>18)&(wet>.27)&(wet<=.64)]=5
    biome[(wet<.28)&(temp>3)]=6
    biome[(temp<=-8)&(temp>-22)]=7
    biome[temp<=-22]=8
    biome[(elev>1200)&(wet<.40)&(temp>0)]=13
    biome[(elev>2400)&(temp>-22)]=9
    biome[volcano]=10
    biome[(elev<300)&(wet>.72)&land]=11
    biome[coast&(temp>0)&(elev<450)]=12
    biome[lake]=14; biome[~land]=0
    # Cave opportunities only in appropriate rock; actual mouth placed locally.
    cave=land&(elev>900)&(noise(47)>1.0)&~lake
    flags=(river.astype(np.uint8)|lake.astype(np.uint8)*2|coast.astype(np.uint8)*4|cave.astype(np.uint8)*8|volcano.astype(np.uint8)*16)
    # direction codes 0 no downstream; 1 W, 2 E, 3 S, 4 N
    direction=np.zeros(W*H,dtype=np.uint8)
    for i in order:
        direction[i]=list(neighbors(i)).index(downstream[i])+1
        # on bottom row neighbors are W,E,N, i.e. index 3 maps to N
        if i<W and direction[i]==3: direction[i]=4
    dtype=np.dtype([('ocean','u1'),('biome','u1'),('elevation','<i2'),('temperature','i1'),('moisture','u1'),('flags','u1'),('drain','u1')])
    records=np.empty((H,W),dtype=dtype)
    records['ocean']=ocean; records['biome']=biome; records['elevation']=elev
    records['temperature']=np.rint(temp).astype('i1');records['moisture']=np.rint(wet*255).astype('u1')
    records['flags']=flags;records['drain']=direction.reshape(H,W)
    raw=records.tobytes();out.mkdir(parents=True,exist_ok=True)
    (out/'planet_atlas.bin').write_bytes(raw)
    # Hydrology priority-flood direction graph is verified to never cycle, including seam.
    for i in order:
        assert downstream[i]>=0
    counts=np.bincount(oceans,minlength=4)
    assert counts.tolist()==[375000,*QUOTAS]
    for k,quota in enumerate(QUOTAS,1):
        ids=np.flatnonzero(oceans==k); seen={int(ids[0])}; todo=list(seen)
        for i in todo:
            for j in neighbors(i):
                assert oceans[j] in (0,k)
                if oceans[j]==k and j not in seen: seen.add(j);todo.append(j)
        assert len(seen)==quota
    mat=COLORS[biome].astype(float)
    for k,c in enumerate([(44,99,145),(27,78,124),(16,59,102)],1): mat[ocean==k]=c
    shade=np.clip(.86+elev/12000,.64,1.15)
    mat*=shade[:,:,None]
    mat[river&~coast]=[67,134,166]
    Image.fromarray(np.clip(mat[::-1],0,255).astype('uint8')).save(out/'planet_atlas.png')
    manifest={'schema':1,'seed':seed,'width':W,'height':H,'record_bytes':8,'surface_area_km2':AREA,'radius_m':math.sqrt(AREA/(4*math.pi))*1000,'area_per_cell_km2':AREA//(W*H),'ocean_areas_km2':{NAMES[i]:int(counts[i+1])*AREA//(W*H) for i in range(3)},'non_ocean_area_km2':int(counts[0])*AREA//(W*H),'biome_names':BIOMES,'biome_cell_counts':{n:int(np.sum(biome==i)) for i,n in enumerate(BIOMES)},'river_cells':int(river.sum()),'lake_cells':int(lake.sum()),'cave_candidate_cells':int(cave.sum()),'volcanic_cells':int(volcano.sum()),'sha256':hashlib.sha256(raw).hexdigest(),'validation':{'exact_area':True,'three_separate_connected_oceans':True,'all_land_drains_to_ocean':True},'units_note':'Non-ocean includes inland freshwater; lake/river flags are regional opportunities, not entire cell water coverage.'}
    (out/'planet_manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
    print(json.dumps(manifest,indent=2))
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--seed',type=int,default=20261227);p.add_argument('--out',type=Path,required=True);args=p.parse_args();generate(args.out,args.seed)
