extends "user://foodscene/margherita/Margherita.gd"

func voice_for(cue: String) -> AudioStream:
	var clip := cue
	if clip == "PizzaRocker":
		clip = "TableKnife"
	elif clip == "KetchupBottle":
		clip = "PizzaSauce"
	var path := "user://foodscene/sausage_pizza/sound/%s.mp3" % clip
	if FileAccess.file_exists(path):
		return ModelLibrary.voice(path)
	return super.voice_for(cue)
