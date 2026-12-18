# Simula la curva de progreso (Python normal, no Blender). Ver docs/progreso.md.
PROD=[0,2,6,15,40]; TOQUE=[3,5,8,12,20]; MB=[1,1.5,2,3]
PLAN=[('m',0),('fre',),('m',0),('caj',),('m',1),('fre',),('banda',),('m',0),('m',1),('m',2),('fre',),('m',0),('banda',),('m',2),('m',3),('m',1),('fre',),('m',3),('m',4),('m',2),('banda',),('m',1),('m',2),('m',3),('m',4),('m',3),('m',4),('ren',)]
def run(C_MEJ,C_FRE,C_CAJ,C_BANDA,REN,dem_k=2,show=True):
    t=0;plata=0;bun=12;fr=[1];caj=False;banda=0;log=[]
    for paso in PLAN:
        while True:
            n=max(fr);suma=sum(fr)
            C=[8,10,12,14,16][n-1]*(1.3 if caj else 1)
            dem=C*dem_k*(1+2*(suma-1))/60
            hand=TOQUE[n-1]*1.5/4*(0.5 if not caj else 0.7)
            sup=sum(PROD[l-1] for l in fr)/5*MB[banda]+hand
            sold=min(dem,sup+bun/30); bun=max(0,bun+sup-sold); plata+=sold*10*(1.25 if not caj else 1); t+=1
            k=paso[0]
            if k=='m':
                i=paso[1]; c=C_MEJ[fr[i]-1]
            elif k=='fre': c=C_FRE[len(fr)]
            elif k=='caj': c=C_CAJ
            elif k=='banda': c=C_BANDA[banda]
            else: c=REN
            if plata>=c:
                plata-=c
                if k=='m': fr[paso[1]]+=1
                elif k=='fre': fr.append(1)
                elif k=='caj': caj=True
                elif k=='banda': banda+=1
                log.append((t/60,k,c,list(fr),banda, round(dem*600)/10)); break
            if t>6*3600: return log
    if show:
        for x in log: print('%6.1f min %-6s cost=%-8d fr=%s banda=%d clientes_x10=%s'%x)
    return log
import sys
if __name__=='__main__':
    run([100,700,4000,35000],[0,800,5000,25000,120000],3000,[10000,80000,400000],1e6)
