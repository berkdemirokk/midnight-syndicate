import re,sys
for f in sys.argv[1:]:
    n=0;bad=[];keys=set()
    for ln in open(f,encoding='utf8'):
        m=re.match(r'\s*"([^"]+)":\s*\{(.*)\},?\s*$',ln)
        if not m or '"en"' not in m.group(2): continue
        n+=1;k=m.group(1)
        if k in keys: bad.append(k+' dup')
        keys.add(k)
        langs=set(re.findall(r'"(tr|en|es|ca)":\s*"((?:[^"\\]|\\.)*)"',m.group(2)))
        d={a:b for a,b in langs}
        for L in('tr','en','es','ca'):
            if not d.get(L,'').strip(): bad.append(k+':'+L)
    print(f,n,'entries; bad:',bad[:20],len(bad))
