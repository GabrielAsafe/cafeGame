class_name ResearchPage
extends Resource

@export var page_id: String
@export var title: String
@export var keywords: Array[String] = []
@export_multiline var content: String
@export var required_event: String = ""
