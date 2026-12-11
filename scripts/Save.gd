extends Node

class_name Saver;

var saveFilePath = "user://save_game.dat";

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if Input.is_action_just_pressed("Save"):
			saveGame();
		elif Input.is_action_just_pressed("Load"):
			loadGame();

func loadGame() -> void:
	if (FileAccess.file_exists(saveFilePath)):
		var saveFile := FileAccess.open(saveFilePath, FileAccess.READ);
		var buffer := saveFile.get_buffer(saveFile.get_length());
		var dict: Dictionary = bytes_to_var_with_objects(buffer);

		print(dict.get("action"));
		print(dict.get("players")[0].getName());

		get_tree().change_scene_to_file("res://scenes/GameScene.tscn");

func saveGame() -> void:
	var players := get_tree().get_nodes_in_group("players");
	var dict := {};
	dict.set("action", Global._action);
	dict.set("subAction", Global._subAction);
	dict.set("phase", TurnController.phase);
	dict.set("execution_step", TurnController.execution_step);
	dict.set("turn_number", TurnController.turn_number);
	dict.set("action_step", TurnController.action_step);
	dict.set("players", players);

	var player = Player.new();
	player.initiate("Test", 0, false)

	players[0].set_script(player)
	print(players[0].getName());

	var buffer = var_to_bytes_with_objects(dict);
	if (FileAccess.file_exists(saveFilePath)):
		DirAccess.remove_absolute(saveFilePath);

	var saveFile = FileAccess.open(saveFilePath, FileAccess.WRITE);
	print(players[0].getName());
	saveFile.store_buffer(buffer);

	saveFile.close();
