extends RefCounted

## Same protocol read by the offline report. Oral phase lengths are practice
## choices. Completing a paper suspiciously early triggers a local review flag.
const German=preload("res://learning/german_rubric.gd")
const LIMITS={
	"M":[16200], "D":[18000], "E":[1800,240,120,120,120], "DM":[1200,300,120,120,120],
	"B":[], "BP":[360,60,60,60], "BM":[900,180,180,180,180]
}
const MINIMUM={
	"M":[4050], "D":[4500], "E":[0,180,10,10,10], "DM":[0,240,10,10,10],
	"B":[], "BP":[300,10,10,10], "BM":[0,120,10,10,10]
}

const MathMarks=preload("res://learning/math_marks.gd")
const Project=preload("res://learning/project_review.gd")

static func whole(value):
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value)) and float(value)==floor(float(value))

static func timed(r):
	var key=r.get("key","")
	var lengths=r.get("durations")
	if not r.get("time_ok",false) or not r.get("done",false) or not key in LIMITS:return false
	if not lengths is Array or lengths.size()!=LIMITS[key].size():return false
	for i in lengths.size():
		if not whole(lengths[i]) or lengths[i]<MINIMUM[key][i] or lengths[i]>LIMITS[key][i]:return false
	return true

static func score(raw):
	var value=str(raw).strip_edges().replace(",",".")
	var parts=value.split(".")
	if parts.size()>2 or parts[0].length()<1 or parts[0].length()>2:return -1.
	for p in parts:
		if p=="":return -1.
		for ch in p:
			if not ch in "0123456789":return -1.
	if parts.size()==2:
		if parts[1][0] not in ["0","5"] or parts[1].substr(1).replace("0","")!="":return -1.
	var n=value.to_float()
	return n if n<=42. else -1.

static func identity(r):
	return " ".join(str(r.get("title","")).to_lower().split(" ",false))

static func eligible(r,day):
	if not r is Dictionary or r.get("valid")!=true or r.get("fair")!=true or not timed(r):return false
	if identity(r).length()<3 or typeof(r.get("passed"))!=TYPE_BOOL:return false
	var when=str(r.get("day",""))
	if when.length()!=10 or when>day or Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(when+"T12:00:00"))!=when:return false
	var key=r.key
	if key=="DM" and (r.has("stimulus") or identity(r).begins_with("flux dm /")):return false
	if key in ["M","D"]:
		var title=str(r.title).strip_edges()
		if title.length()!=7 or title[4]!="-" or title>when.left(7):return false
		if title<("2024-05" if key=="M" else "2017-01"):return false
		var m=int(title.right(2))
		if m<1 or m>12 or title!="%04d-%02d"%[int(title.left(4)),m]:return false
	if key=="M":
		var n=score(r.get("score",""))
		var flags=r.get("flags")
		return n>=0 and MathMarks.reconciles(r,n) and r.passed==(n>=20) and flags is Array and flags.size()>=1 and flags[0]==true
	if not whole(r.get("grade")) or int(r.grade) not in [0,1] or r.passed!=(r.grade==1):return false
	if key=="B":return Project.supports(r)
	if key=="D":
		var grid=r.get("rubric")
		if not grid is Array or grid.size()!=2:return false
		for row in grid:
			if not row is Array or row.size()!=4:return false
			for rating in row:
				if not whole(rating) or rating<0 or rating>4:return false
		return German.consistent(r)
	return true
