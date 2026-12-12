extends RefCounted

## Practice difficulty can change several times today. Only a *later*, due,
## independent success lengthens the spacing interval. These gaps are product
## defaults, not a prediction of how long a learner will remember an answer.
const GAPS=[1,3,7,14,30]

static func record(state:Dictionary,today:int,unaided:bool) -> bool:
	var last=int(state.get("review_day",-1))
	var due=int(state.get("due",0))
	var later=last>=0 and last<today and due<=today
	var passed=later and unaided and state.get("independent",false)
	var step=clampi(int(state.get("step",0)),0,GAPS.size()-1)
	if not unaided or last<0:
		step=0
		due=today+GAPS[0]
	elif later:
		step=mini(step+1,GAPS.size()-1) if passed else 0
		due=today+GAPS[step]
	state.step=step
	state.due=due
	state.review_day=today
	state.independent=unaided
	if later:
		state.later_attempts=int(state.get("later_attempts",0))+1
		state.later_correct=int(state.get("later_correct",0))+int(unaided)
	return passed
