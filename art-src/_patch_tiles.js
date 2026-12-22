const fs=require("fs");
let s=fs.readFileSync("Scenes/World/world_map.tscn","utf8");
const R=(a,b)=>{if(!s.includes(a))throw new Error("yok "+a);s=s.replace(a,b);};
R('[ext_resource type="Texture2D" uid="uid://ciqffttl10uo" path="res://Assets/Art/HexTiles/icon_dirt.png" id="1_1i5ab"]','[ext_resource type="Texture2D" path="res://Assets/Art/Hi/tile_dirt.png" id="1_1i5ab"]');
R('[ext_resource type="Texture2D" uid="uid://igva0mshu51j" path="res://Assets/Art/HexTiles/icon_grass.png" id="2_cd183"]','[ext_resource type="Texture2D" path="res://Assets/Art/Hi/tile_grass.png" id="2_cd183"]');
for (const k of ["b","c","d"]) R('path="res://Assets/Art/HexTiles/icon_dirt_'+k+'.png"','path="res://Assets/Art/Hi/tile_dirt_'+k+'.png"');
for (const id of ["1_1i5ab","2_cd183","dirt_b","dirt_c","dirt_d"]) {
  const a='texture = ExtResource("'+id+'")\ntexture_region_size = Vector2i(320, 320)';
  R(a,'texture = ExtResource("'+id+'")\ntexture_region_size = Vector2i(640, 640)');
}
R("tile_size = Vector2i(131, 110)","tile_size = Vector2i(262, 220)");
R("y_sort_enabled = true\ntile_map_data","y_sort_enabled = true\nscale = Vector2(0.5, 0.5)\ntile_map_data");
R("y_sort_origin = -25","y_sort_origin = -50");
fs.writeFileSync("Scenes/World/world_map.tscn",s);
let m=fs.readFileSync("main.gd","utf8");
const M=(a,b)=>{if(!m.includes(a))throw new Error("yok "+a);m=m.replace(a,b);};
M("\tn.position = tile_map.map_to_local(cell) - Vector2(82, 90) * RES_SCALE[type]","\tn.position = cell_to_world(cell) - Vector2(82, 90) * RES_SCALE[type]");
M("\t\tvar local_mouse_pos = tile_map.to_local(mouse_pos)\n\t\tvar grid_pos = tile_map.local_to_map(local_mouse_pos)\n\t\tvar world_pos = tile_map.map_to_local(grid_pos)\n","\t\tvar grid_pos = global_to_cell(mouse_pos)\n\t\tvar world_pos = cell_to_world(grid_pos)\n");
M("\t\t\t\t\tvar grid_pos = tile_map.local_to_map(mouse_pos)\n\t\t\t\t\tvar target_pos = tile_map.map_to_local(grid_pos)\n","\t\t\t\t\tvar grid_pos = global_to_cell(mouse_pos)\n\t\t\t\t\tvar target_pos = cell_to_world(grid_pos)\n");
M("\tvar target_grid_pos = tile_map.local_to_map(target_pos)  # target_pos zaten WorldMap-yerel (hayalet.position)","\tvar target_grid_pos = world_to_cell(target_pos)  # target_pos WorldMap-yerel (hayalet.position)");
M("func is_tile_free(target_pos: Vector2) -> bool:","# TileMapLayer 0.5 ölçekli (2x doku): hücre <-> WorldMap-yerel dönüşümleri\nfunc cell_to_world(c: Vector2i) -> Vector2:\n\treturn tile_map.position + tile_map.map_to_local(c) * tile_map.scale\n\nfunc world_to_cell(p: Vector2) -> Vector2i:\n\treturn tile_map.local_to_map((p - tile_map.position) / tile_map.scale)\n\nfunc global_to_cell(g: Vector2) -> Vector2i:\n\treturn tile_map.local_to_map(tile_map.to_local(g))\n\nfunc is_tile_free(target_pos: Vector2) -> bool:");
M("\tfog_layer.tile_set = tile_map.tile_set\n","\tfog_layer.tile_set = tile_map.tile_set\n\tfog_layer.scale = tile_map.scale\n\tfog_layer.position = tile_map.position\n");
fs.writeFileSync("main.gd",m);
console.log("ok");
