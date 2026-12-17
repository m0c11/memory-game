"""Offline SVG and native paper-puppet animation authoring. Not run by Godot."""
from pathlib import Path
R=Path(__file__).resolve().parents[2];S=R/'scenes/studvesna'
import sys
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import portraits
portraits.stage()
def track(i,p,t,v):
 return f'tracks/{i}/type = "value"\ntracks/{i}/path = NodePath("{p}")\ntracks/{i}/interp = 1\ntracks/{i}/enabled = true\ntracks/{i}/keys = {{"times": PackedFloat32Array({", ".join(map(str,t))}), "transitions": PackedFloat32Array({", ".join("1" for _ in t)}), "update": 0, "values": [{", ".join(map(str,v))}]}}\n'
animations=''
for name,length,times,angles in [('idle',3,[0,1.5,3],[0,.025,0]),('walk',.65,[0,.1625,.325,.4875,.65],[-.28,0,.28,0,-.28]),('dance',8,[0,1,2,3,4,5,6,7,8],[.1,1.1,.6,-.3,-1.1,-.4,.3,.9,.1]),('cheer',1.4,[0,.35,.7,1.05,1.4],[1.8,2.4,1.8,2.4,1.8])]:
 animations+=f'\n[sub_resource type="Animation" id="{name}"]\nresource_name = "{name}"\nlength = {length}\nloop_mode = 1\n'
 for i,part in enumerate(['LeftArm','RightArm','LeftLeg','RightLeg']):
  factor=(-1 if i%2==0 else 1)*(1 if i<2 else (.15 if name in ['dance','cheer'] else .6))
  animations+=track(i,'Facing/Rig/'+part+':rotation:z',times,[round(a*factor,4) for a in angles])
 animations+=track(4,'Facing/Rig:position:y',times,[round(.025*abs(a),4) for a in angles])
 animations+=track(5,'Facing/Rig:rotation:z',times,[round(a*.09 if name=='dance' else 0,4) for a in angles])
animations+='\n[sub_resource type="AnimationLibrary" id="Library"]\n_data = {"idle": SubResource("idle"), "walk": SubResource("walk"), "dance": SubResource("dance"), "cheer": SubResource("cheer")}\n'
for name in ['dasha','marina','gleb','ensemble_a','ensemble_b','ensemble_c']:
 s='[gd_scene format=3]\n[ext_resource type="Script" path="res://scripts/studvesna/actor.gd" id="script"]\n'
 for part in ['torso','arm','leg','scarf','bow',name+'_head']:s+=f'[ext_resource type="Texture2D" path="res://assets/studvesna/characters/{part}.svg" id="{part}"]\n'
 if name=='dasha':s+='[ext_resource type="Texture2D" path="res://assets/studvesna/characters/dasha_rehearsal.svg" id="rehearsal"]\n'
 s+=animations+f'\n[node name="{name.title()}" type="Node3D"]\nscript = ExtResource("script")\nscarf = {str(name=="dasha").lower()}\n'
 if name=='dasha':s+='rehearsal_head = ExtResource("rehearsal")\n'
 s+='\n[node name="Facing" type="Node3D" parent="."]\n\n[node name="Rig" type="Node3D" parent="Facing"]\n'
 def sprite(n,p,tex,pos,offset='Vector2(0, 0)',pix=.0045):return f'\n[node name="{n}" type="Sprite3D" parent="{p}"]\nposition = Vector3{pos}\npixel_size = {pix}\ntexture = ExtResource("{tex}")\noffset = {offset}\nshaded = false\nalpha_cut = 1\ntexture_filter = 4\n'
 for i,part in enumerate(['LeftLeg','RightLeg','LeftArm','RightArm']):
  x=(-1 if i%2==0 else 1)*(.13 if i<2 else .26);y=.73 if i<2 else 1.28
  s+=f'\n[node name="{part}" type="Node3D" parent="Facing/Rig"]\nposition = Vector3({x}, {y}, 0)\n'
  s+=sprite('Sprite','Facing/Rig/'+part,'leg' if i<2 else 'arm','(0, 0, 0.004)',f'Vector2(0, {-75 if i<2 else -65})')
 s+=sprite('Torso','Facing/Rig','torso','(0, 1.05, 0.018)')+sprite('Head','Facing/Rig',name+'_head','(0, 1.56, 0.025)',pix=.0042)+sprite('Scarf','Facing/Rig','scarf','(0.16, 0.69, 0.035)')
 if name=='gleb':s+=sprite('Bow','Facing/Rig','bow','(0, 1.35, 0.04)',pix=.0025)
 s+='\n[node name="AnimationPlayer" type="AnimationPlayer" parent="."]\nlibraries = {&"": SubResource("Library")}\nautoplay = "idle"\n'
 (S/(name+'.tscn')).write_text(s)
