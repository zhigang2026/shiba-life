class_name ArtBook
extends Modal
var records: Array = []
var coat := "red"

func setup(cgs: Array = [], fur: String = "red") -> void:
	records = CGArt.personal_records(cgs)
	coat = fur
	build("绘本收藏 · 美术手记", 720, 510)
	body.add_child(UI.wrap_label("这里收录画作与影片，不会变成你拍过的照片，也不会改写你们的人生。", 17, UI.INK, 660))
	for pair in [["插画手记", "cg"], ["小镇与四季", "scene"], ["立绘手记", "dog"], ["历史原画", "history"], ["影片手记", "film"]]:
		var button := UI.button(pair[0], 18, 650, 48)
		button.pressed.connect(_open.bind(String(pair[1])))
		if pair[1] == "film": button.disabled = G.memorial.get("lives", []).is_empty()
		body.add_child(button)
	body.add_child(UI.wrap_label("首次游玩只开放已见剧情；完成一生后可欣赏其他毛色、分支与告别原画。", 14, UI.INK_SOFT, 660))

func _open(kind: String) -> void:
	if get_children().any(func(c): return c is Modal): return
	match kind:
		"cg":
			var book := CGBook.new()
			add_child(book)
			book.setup(records, coat)
		"scene":
			var book := SceneBook.new()
			add_child(book)
			book.setup()
		"dog":
			var book := DogArtBook.new()
			add_child(book)
			book.setup(coat)
		"history":
			var book := HistoryBook.new()
			add_child(book)
			book.setup()
		"film":
			if G.memorial.get("lives", []).is_empty(): return
			var book := FilmBook.new()
			add_child(book)
			book.setup()

func _unhandled_input(event: InputEvent) -> void:
	if get_children().any(func(c): return c is Modal): return
	super._unhandled_input(event)
