class_name PaperBox
extends StyleBox
## 纸张样式：圆角底色与描边照旧，内部平铺一层半透明纸纹。纸纹缺失时等同于底层的 StyleBoxFlat。

var base: StyleBoxFlat
var paper: Texture2D
var strength := 0.6


static func make(p_base: StyleBoxFlat, p_paper: Texture2D, p_strength: float) -> StyleBox:
	if p_paper == null:
		return p_base
	var sb := PaperBox.new()
	sb.base = p_base
	sb.paper = p_paper
	sb.strength = p_strength
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		sb.set_content_margin(side, p_base.get_content_margin(side))
	return sb


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	base.draw(to_canvas_item, rect)
	var inset := float(base.corner_radius_top_left) * 0.45 + float(base.border_width_left)
	var area := rect.grow(-inset)
	if area.size.x <= 0.0 or area.size.y <= 0.0:
		return
	var ts := paper.get_size()
	var col := Color(1, 1, 1, strength * base.bg_color.a)
	var y := area.position.y
	while y < area.end.y:
		var h := minf(ts.y, area.end.y - y)
		var x := area.position.x
		while x < area.end.x:
			var w := minf(ts.x, area.end.x - x)
			RenderingServer.canvas_item_add_texture_rect_region(to_canvas_item, Rect2(x, y, w, h), paper.get_rid(),
				Rect2(0, 0, w, h), col)
			x += ts.x
		y += ts.y
