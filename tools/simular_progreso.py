# Simula la curva de progreso (Python normal, no Blender). Ver docs/progreso.md.
# Cada freidora se compra aparte; con la cocina llena (5) sale la de menor nivel.
PROD=[0,2,6,15,40]; TOQUE=[3,5,8,12,20]; MB=[1,1.5,2,3]
# un número = comprar una freidora de ese nivel; sigue el orden de Objetivos.legacy.luau
PLAN=[2,2,3,'cajero',3,'banda',4,'boveda',4,5,'banda',5,'banda',5,5,5,'renacer']
def run(PRECIOS,C_CAJ,C_BANDA,C_BOVEDA,REN,dem_k=2,puestos=5):
    t=0;plata=0;bun=12;fr=[1];caj=False;banda=0;log=[]
    for paso in PLAN:
        while True:
            n=max(fr);suma=sum(fr)
            C=[8,10,12,14,16][n-1]*(1.3 if caj else 1)
            dem=C*dem_k*(1+2*(suma-1))/60
            hand=TOQUE[n-1]*1.5/4*(0.5 if not caj else 0.7)
            sup=sum(PROD[l-1] for l in fr)/5*MB[banda]+hand
            sold=min(dem,sup+bun/30); bun=max(0,bun+sup-sold); plata+=sold*10*(1.25 if not caj else 1); t+=1
            if paso=='cajero': c=C_CAJ
            elif paso=='banda': c=C_BANDA[banda]
            elif paso=='boveda': c=C_BOVEDA
            elif paso=='renacer': c=REN
            else: c=PRECIOS[paso-1]
            if plata>=c:
                plata-=c
                if paso=='cajero': caj=True
                elif paso=='banda': banda+=1
                elif isinstance(paso,int):
                    if len(fr)>=puestos: fr.remove(min(fr))
                    fr.append(paso)
                log.append((t/60,paso,c,list(fr),banda)); break
            if t>6*3600: return log
    return log
if __name__=='__main__':
    for x in run([50,100,1200,12000,120000],3000,[10000,80000,400000],2000,1e6):
        print('%6.1f min %-8s cost=%-8d fr=%s banda=%d'%x)
