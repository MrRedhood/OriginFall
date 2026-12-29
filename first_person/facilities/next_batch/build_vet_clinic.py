"""Selective functional facility: veterinary field clinic, grounded in canonical footprint."""
import os,sys,math
from pathlib import Path
os.environ["FACILITY_ID"]="PBL-000106_FP_PILOT";os.environ["FACILITY_FOLDER"]="vet_clinic_pilot"
sys.path.insert(0,str(Path(__file__).resolve().parent))
from facility_common import *
add_materials()
box("Clinic entry pavement",(0,0,.02),(7.35,5.85,.04),"concrete","Exterior")
box("Clinic sealed floor",(0,0,.055),(7.1,5.6,.11),"floor","Ground",coll=True)
for side,a,b in [(-1,-3.57,-.85),(1,.85,3.57)]:
 windowwall("Clinic front flank","x",-2.78,a,b,[(a+.35,b-.35)],"Exterior")
doorwall("Clinic central entry","x",-2.78,-.85,.85,[(-.72,.72)],"Exterior",thick=.22,m="ext")
for x in (-3.57,3.57):windowwall("Clinic side wall","y",x,-2.78,2.78,[(-2.1,-.7),(.9,2.1)],"Exterior")
windowwall("Clinic rear","x",2.78,-3.57,3.57,[(-2.95,-1.65),(1.65,2.95)],"Exterior")
# Open southwest waiting area. Two distinct quiet exam and stock rooms to the rear.
doorwall("Rear service partition","x",-.1,-3.42,3.42,[(-1.95,-.65),(.65,1.95)],"Ground")
segwall("Rear separation","y",0,-.1,2.65,.08,3.0,.16,"wall","Ground")
box("Clinic ceiling",(0,0,3.08),(7.15,5.65,.13),"ceiling","Roof")
roof_gable("Clinic shallow roof",3.67,2.91,3.16,3.94,"Roof","roof")
box("Entrance canopy",(0,-2.99,2.52),(2.05,.72,.13),"roof","Exterior",.015)
sign("Clinic sign","VETERINARY CLINIC",(0,-2.92,2.89),(math.pi/2,0,0),.19,"Exterior","teal")
# Waiting seats and reception counter, with a clear entrance and two doors.
for y in (-2.15,-1.22):
 box("Waiting seat",(-3.02,y,.48),(.69,.67,.16),"blue","Waiting",.035,True)
 box("Waiting backrest",(-3.30,y,.85),(.14,.67,.68),"blue","Waiting",.03,True)
box("Reception desk",(2.58,-1.70,.59),(1.08,.67,1.05),"white","Waiting",.025,True)
box("Reception desk top",(2.58,-1.70,1.16),(1.18,.75,.07),"wood","Waiting",.02)
box("Reception terminal",(2.8,-1.61,1.32),(.37,.18,.27),"black","Waiting",.02)
# Inert veterinary examination furniture, not a medical procedure.
box("Examination table",(-2.43,1.68,.86),(1.1,.70,.10),"slate","Exam",.035,True)
for x in (-2.85,-2.02):
 box("Table leg",(x,1.68,.48),(.08,.59,.72),"slate","Exam",.008,True)
box("Exam worktop",(-3.04,.69,.87),(.7,.62,.09),"white","Exam",.02,True)
shelf(2.65,2.35,"Supply",width=1.12)
for y in (.66,1.56):box("Closed supply cabinet",(3.05,y,.65),(.64,.67,1.25),"white","Supply",.024,True)
for x,y,z in [(-1.4,-1.35,"Waiting"),(1.4,-1.35,"Waiting"),(-1.7,1.25,"Exam"),(1.7,1.25,"Supply")]:light_fixture(x,y,z)
rooms={"Waiting":(0,-1.35),"Exam":(-1.35,.65),"Supply":(1.35,.65)}
finalize("PBL-000106",[7.35,5.85],[0,-2.3,.12],rooms,[-3.3,3.3,-2.6,2.6],[{"name":"Exterior","position":[11,-12,7],"target":[0,0,1.5]},{"name":"Waiting","position":[0,-2.2,1.65],"target":[0,-.3,1.3]},{"name":"Exam","position":[-1.22,.60,1.65],"target":[-2.7,1.6,.9]},{"name":"Cutaway","position":[0,0,13],"target":[0,0,0],"cutaway":True}])
