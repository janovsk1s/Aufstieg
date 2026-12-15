extends RefCounted

## No expression evaluator. Parse a small grammar for linear equations in
## three named unknowns. Four fractional digits fit in scaled signed 64-bit
## integers even after cross multiplication by a normalised reference row.
const SCALE=10000

static func coefficient(raw):
	var decimal=raw.split(".")
	if decimal.size()>2 or decimal[0].length()>6 or not decimal[0]:return null
	if decimal.size()==2 and (not decimal[1] or decimal[1].length()>4):return null
	for digit in raw:
		if digit not in "0123456789.":return null
	var second=int(decimal[1].rpad(4,"0")) if decimal.size()==2 else 0
	return int(decimal[0])*SCALE+second

static func accumulate(side,variables,sign,values):
	if side.is_empty():return false
	var pos=0
	while pos<side.length():
		var direction=sign
		if side[pos] in "+-":
			if side[pos]=="-":direction*=-1
			pos+=1
		elif pos!=0:return false
		var begin=pos
		while pos<side.length() and side[pos] in "0123456789.":pos+=1
		var quantity=SCALE
		var numeric=pos>begin
		if numeric:
			quantity=coefficient(side.substr(begin,pos-begin))
			if quantity==null:return false
		var multiply=pos<side.length() and side[pos]=="*"
		if multiply:
			if not numeric:return false
			pos+=1
		if pos<side.length() and side[pos] in variables:
			values[variables.find(side[pos])]+=direction*quantity
			pos+=1
		elif numeric and not multiply:
			values[3]-=direction*quantity
		else:return false
	return true

static func parse(line,variables):
	if line.length()>96:return []
	var clean=""
	var separator=false
	for c in line.to_lower().replace("−","-").replace("·","*").replace(",","."):
		if c in " \t\r":
			separator=true
			continue
		if separator and clean and clean[-1] in "0123456789." and c in "0123456789.":return []
		separator=false
		clean+=c
	var pair=clean.split("=")
	var values=[0,0,0,0]
	if pair.size()!=2 or not accumulate(pair[0],variables,1,values) or not accumulate(pair[1],variables,-1,values):return []
	return values

static func equivalent(values,reference):
	var pivot=0
	while pivot<3 and int(reference[pivot])==0:pivot+=1
	if pivot==3 or values[pivot]==0:return false
	for i in 4:
		if values[i]*int(reference[pivot])!=values[pivot]*int(reference[i]):return false
	return true

static func check(row,raw):
	if raw.length()>300:return null
	var lines=[]
	for line in raw.split("\n"):
		if line.strip_edges().is_empty():continue
		var parsed=parse(line,row.variables)
		if parsed.is_empty():return null
		lines.append(parsed)
	if lines.size()!=3:return null
	# All referenced rows are independent, so each can match at most one
	# distinct condition. Two rewrites of a row never replace a missing row.
	var missing=[0,1,2]
	for values in lines:
		for i in missing.duplicate():
			if equivalent(values,row.key[i]):
				missing.erase(i)
				break
	return missing

static func draw(desk,p):
	var g=desk.g
	var en=g.english and not desk.german
	var ex="2x − y = 16" if desk.row.variables=="xyz" else "2a − b = 16"
	g.tag("Three equations   /   One per line" if en else "Drei Gleichungen   /   Eine pro Zeile",32,34,740,p,g.GREEN)
	var field=g.field(32,95,754,259,"Example     "+ex if en else "Beispiel     "+ex,desk.method,p,true)
	field.text_changed.connect(func():desk.method=field.text)
	field.text_changed.connect(desk.clear_error)
	g.txt(("Use %s. Expand brackets first. Use a dot or comma and up to four decimal places. Use decimals or multiply through to clear fractions." if en else "Verwende %s. Löse Klammern vorher auf. Komma oder Punkt und bis zu vier Nachkommastellen sind zulässig. Multipliziere Brüche weg.")%(", ".join(desk.row.variables.split(""))),34,367,743,147,21,g.MUTED,"body",p)
	field.grab_focus()

static func solution(desk,words,p):
	var g=desk.g
	var en=g.english and not desk.german
	var missing=check(desk.row,desk.method) if desk.result!="shown" else []
	var heads=[]
	for i in missing:heads.append(words[3][i])
	var title="Model" if en else "Musterlösung"
	if desk.result=="hit":title="All three conditions match" if en else "Alle drei Bedingungen stimmen"
	elif desk.result=="miss":title="Check the conditions" if en else "Bedingungen prüfen"
	g.txt(title,32,14,752,63,34,g.GREEN if desk.result=="hit" else g.SUN,"title",p)
	g.txt("\n".join(words[4]),32,90,750,142,27,g.PAPER,"strong",p)
	g.line(33,241,746,p)
	g.txt(words[2],33,254,747,166,23,g.PAPER,"body",p)
	var hint=("Compare each line to the original condition. No official marks are assigned." if en else "Vergleiche jede Zeile mit der Angabe. Die Übung vergibt keine Prüfungspunkte.")
	if heads:
		hint=("Direct match missing   /   " if en else "Keine direkte Zuordnung   /   ")+"  •  ".join(heads)
	g.txt(hint,34,432,746,134,22,g.GOLD if heads else g.MUTED,"strong",p)
	desk.next_controls(p)
