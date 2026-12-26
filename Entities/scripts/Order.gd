class_name Order
extends Node

var element:Recipe
var customer: Customer
enum OrderState {
	PENDING,
	COMPLETE,
	CANCELD
}

var current_state:OrderState

var completed_steps:Array[int]

func setRecipe(rec:Recipe):
	element = rec 

func addStep(step:int):
	completed_steps.append(step)
