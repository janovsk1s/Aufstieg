extends RefCounted

## A matching prefix (3 in 35, or 0 in 0,5) can still be part of a
## different answer. Every edit replaces this candidate. While waiting,
## the ordinary clock runs. Only a confirmed match earns the original time.
const FAST=0.22
const PRACTICE=0.45
var text=""
var at=-1.
var left=0.

func arm(value:String,correct:bool,seconds:=0.,delay:=FAST):
	text=value if correct else ""
	at=seconds if correct else -1.
	left=delay if correct else 0.

func cancel():
	arm("",false)

func matches(value:String):
	return at>=0. and text==value

func ready(value:String,delta:float,deadline:=false):
	if not matches(value):
		cancel()
		return false
	left-=maxf(0.,delta)
	return deadline or left<=0.000001
