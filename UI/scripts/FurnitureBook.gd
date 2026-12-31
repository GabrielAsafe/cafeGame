class_name FurnitureBook
extends Control

# Signals
signal item_selected(item: Texture2D)

# Exports
@export_category("Items")
@export_dir var items_folder: String

# Node references
@onready var tab_container: TabContainer = %TabContainer

func _ready() -> void:
	load_categories()

func load_categories() -> void:
	var files = ResourceLoader.list_directory(items_folder)
	files.sort()

	create_category("General", load_directory(items_folder, false))

	for file in files:
		if file.ends_with("/"):
			var category_name = file.trim_suffix("/")
			var path = items_folder.path_join(category_name)

			create_category(
				category_name.capitalize(),
				load_directory(path)
			)

func create_category(category_name: String,	textures: Array[Texture2D]) -> void:
	if textures.is_empty():
		return

	var lista = ItemList.new()
	# Keep the tab within the existing panel; long categories scroll.
	lista.auto_height = false
	lista.auto_width = false
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lista.max_columns = 4
	lista.fixed_icon_size = Vector2i(96, 96)

	for texture in textures:
		lista.add_icon_item(texture)

	tab_container.add_child(lista)

	tab_container.set_tab_title(
		tab_container.get_tab_count() - 1,
		category_name
	)

	lista.item_clicked.connect(
		_on_item_list_item_clicked.bind(lista)
	)

func load_directory(folder: String,recursive: bool = true) -> Array[Texture2D]:

	var textures: Array[Texture2D] = []
	var files = ResourceLoader.list_directory(folder)
	files.sort()

	for file in files:
		var path = folder.path_join(file)

		if file.ends_with("/"):
			if recursive:
				textures.append_array(load_directory(path))

		elif file.get_extension().to_lower() == "png":
			var texture = load(path) as Texture2D

			if texture != null:
				textures.append(texture)

	return textures

func _on_item_list_item_clicked(	index: int,	_at_position: Vector2,	mouse_button_index: int,	lista: ItemList) -> void:
	if mouse_button_index == MOUSE_BUTTON_LEFT:
		item_selected.emit(lista.get_item_icon(index))
