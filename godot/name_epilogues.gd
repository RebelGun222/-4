extends RefCounted

# The book changes the route and combat in Rust. These are the consequences shown
# only after a completed run; viewing one has no effect on unlocks or saved data.
const OUTCOMES := {
	"burn": {
		"id":"burn", "title":"Тёплый пустой дом", "accent":Color("#e7b177"),
		"decision":"ИМЯ СГОРЕЛО",
		"lines":[
			"В избе тепло, хотя дрова давно прогорели.",
			"Ты стучишь дважды, как просила Дарья.",
			"Отзываются только доски."
		]
	},
	"return": {
		"id":"return", "title":"Имя на косяке", "accent":Color("#a5d4c1"),
		"decision":"ИМЯ ВЕРНУЛОСЬ",
		"lines":[
			"Дарья дважды стучит в дверь.",
			"Изнутри ей стучат в ответ.",
			"На косяке снова можно прочесть её имя."
		]
	},
	"found": {
		"id":"found", "title":"Лист в кармане", "accent":Color("#b9d2d7"),
		"decision":"ИМЯ НЕ ТРОНУТО",
		"lines":[
			"Ты возвращаешься с нетронутым листом.",
			"Под деревней всё ещё горит окно.",
			"На берегу ты наконец читаешь имя."
		]
	},
}

static func for_result(snapshot: Dictionary) -> Dictionary:
	if snapshot.get("mode") != "win":
		return {}
	var fate := str(snapshot.get("name_fate","found"))
	return OUTCOMES.get(fate,OUTCOMES.found)
