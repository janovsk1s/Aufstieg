extends RefCounted

# Per item in fragen.json. Reading and recall (r), short calculation (c),
# linked operations (m), or an extended model/tool calculation (x). The
# German and English views of the same item receive the same exercise time.
# These are adjustable practice defaults, never exam cut-offs.
const WORK={
	"ma0":"cmmmcmxx", "ma1":"cmccc", "ma2":"ccmc", "ma3":"mmmc",
	"ma4":"cmcmm", "ma5":"mmmcmm", "ma6":"ccrm", "ma7":"ccccm",
	"ma8":"mcmx", "ma9":"rccc", "ma10":"cmcc", "ma11":"mcrcxx",
	"ma12":"cmccxmm", "ma13":"ccccm", "ma14":"mcmcm", "ma15":"mmcm",
	"ma16":"cccc", "ma17":"mccc", "ma18":"cccm", "ma19":"rxmm",
	"ma20":"mmcc", "ma21":"ccmm", "ma22":"ccccm", "ma23":"ccmx",
	"ma24":"crrc", "ma25":"mrcm", "ma26":"rrcc", "ma27":"cccm",
	"ma28":"cccc", "ma29":"ccmm", "ma30":"mmmx", "ma31":"rrrm",
	"ma32":"cccm", "ma33":"rrxm",
	"bw0":"mmc", "bw1":"mccm", "bw3":"mccc", "bw4":"rcmr",
	"bw5":"mcrm", "bw7":"ccm", "bw8":"cmmm", "bw9":"mcr",
	"bw10":"mcm", "bw11":"cmmm", "bw12":"rrrm", "bw13":"cmr", "bw15":"rrcm",
	"de10":"cmcc", "en1":"rrrc", "en2":"rrrm", "en3":"crrc",
	"en5":"rrrm", "en8":"rrrm", "en10":"rrrc"
}
const SECONDS={"ma":{"r":18,"c":20,"m":32,"x":48},
	"bw":{"r":25,"c":32,"m":45,"x":60},
	"language":{"r":30,"c":35,"m":45,"x":60}}

static func category(id,index):
	var row=WORK.get(id,"")
	return row[index] if index>=0 and index<row.length() else "r"

static func seconds(q):
	var group=str(q.id).left(2)
	if not SECONDS.has(group):group="language"
	var level=category(q.id,int(q.variant))
	# Also protects saves carried over from an older bank revision.
	if q.has("number") and level=="r":level="c"
	return SECONDS[group][level]
