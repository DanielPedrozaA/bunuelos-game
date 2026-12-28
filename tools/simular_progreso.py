# Simula la curva de progreso (Python normal, no Blender). Ver docs/progreso.md.
# Cada freidora se compra aparte; con 5 puestas se guarda la de menor nivel. Ya no se fríe a mano
# y la banda está desactivada (Balance.Banda.Activa).
PROD=[0.2,0.4,1.2,3,8]  # buñuelos por segundo
# un número = comprar una freidora de ese nivel; sigue el orden de Objetivos.legacy.luau
PLAN=[2,2,3,'cajero',3,4,'boveda',4,5,5,5,5,5,'renacer']
def run(PRECIOS,C_CAJ,C_BOVEDA,REN,dem_k=2,puestos=5):
    t=0;plata=0;bun=12;fr=[1];caj=False;log=[]
    for paso in PLAN:
        while True:
            n=max(fr);suma=sum(fr)
            C=[8,10,12,14,16][n-1]*(1.3 if caj else 1)
            dem=C*dem_k*(1+2*(suma-1))/60
            sup=sum(PROD[l-1] for l in fr)
            sold=min(dem,sup+bun/30); bun=max(0,bun+sup-sold); plata+=sold*10*(1.25 if not caj else 1); t+=1
            if paso=='cajero': c=C_CAJ
            elif paso=='boveda': c=C_BOVEDA
            elif paso=='renacer': c=REN
            else: c=PRECIOS[paso-1]
            if plata>=c:
                plata-=c
                if paso=='cajero': caj=True
                elif isinstance(paso,int):
                    if len(fr)>=puestos: fr.remove(min(fr))
                    fr.append(paso)
                log.append((t/60,paso,c,list(fr))); break
            if t>6*3600: return log
    return log
if __name__=='__main__':
    for x in run([50,100,1200,12000,120000],3000,2000,1e6):
        print('%6.1f min %-8s cost=%-8d fr=%s'%x)
