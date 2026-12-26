class_name Order
extends Node

var element:Recipe

enum OrderState {
	PENDING,
	COMPLETE,
	CANCELD
}

var current_state:OrderState

var completed_steps:Array[Recipe.Step]

func setRecipe(rec:Recipe):
	element = rec 

func addStep(step:Recipe.Step):
	completed_steps.append(step)
