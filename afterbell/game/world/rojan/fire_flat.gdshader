shader_type canvas_item;
// The first screen's flames (TitleStage), drawn flat behind the fighter: a
// see-through 3D view keeps too little alpha on a phone for a soft edge.
#include "res://world/rojan/fire.gdshaderinc"

void fragment() {
	vec4 f = flame((UV.x - 0.5) * 2.0, 1.0 - UV.y, 0.37, 1.0, TIME);
	COLOR = vec4(f.rgb * vec3(1.0, 0.94, 0.8), f.a);
}
