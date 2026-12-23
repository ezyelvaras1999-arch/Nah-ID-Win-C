#!/usr/bin/env python3
# Confere se cada chamada _MESSAGE / sprintf_s tem tantos valores como campos (%). Uso: python tools/check_printf.py
# (um erro destes na 0.49.1 fazia falhar TODOS os golpes e a protecao __try escondia a falha)
import re,sys,os
root=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','nahidwin')
bad=0
for fn in ('NahIDWin.cpp','KhaosHost.h'):
    s=open(os.path.join(root,fn),encoding='utf-8').read()
    for m in re.finditer(r'\b(_MESSAGE|_WARNING|_ERROR|sprintf_s|_snprintf_s|snprintf)\s*\(',s):
        i=m.end(); d=1; j=i; instr=False
        while d and j<len(s):
            c=s[j]
            if instr:
                if c=='\\': j+=1
                elif c=='"': instr=False
            else:
                if c=='"': instr=True
                elif c=="'": j+=2 if s[j+1]!='\\' else 3
                elif c=='(': d+=1
                elif c==')': d-=1
            j+=1
        call=s[i:j-1]; args=[]; d=0; cur=''; instr=False; k=0
        while k<len(call):
            c=call[k]
            if instr:
                cur+=c
                if c=='\\': cur+=call[k+1]; k+=1
                elif c=='"': instr=False
            else:
                if c=='"': instr=True; cur+=c
                elif c=="'":
                    n=3 if call[k+1]!='\\' else 4; cur+=call[k:k+n]; k+=n-1
                elif c in '([{': d+=1; cur+=c
                elif c in ')]}': d-=1; cur+=c
                elif c==',' and d==0: args.append(cur.strip()); cur=''
                else: cur+=c
            k+=1
        args.append(cur.strip())
        fi=next((a for a,x in enumerate(args) if x.startswith('"')),None)
        if fi is None: continue
        fmt=''; a=fi
        while a<len(args) and args[a].startswith('"'): fmt+=args[a][1:-1]; a+=1
        fmt=fmt.replace('%%','')
        n=len(re.findall(r'%[-+ #0]*(?:\d+|\*)?(?:\.\d+)?(?:hh|h|ll|l|I64|z)?[diouxXeEfgGcsSp]',fmt))
        if n!=len(args)-a:
            print(fn,'line',s[:m.start()].count('\n')+1,m.group(1),'campos',n,'valores',len(args)-a); bad+=1
print('OK: nenhuma chamada com campos a mais ou a menos' if not bad else '%d problema(s)'%bad)
sys.exit(1 if bad else 0)
