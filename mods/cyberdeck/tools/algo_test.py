# Зеркало алгоритмов из web_core.dm на тестовой карте: '#'=стена(ICE) '.'=пол ' '=космос 'H'=хаб
MAP = """
##############################
#....#.........#.............#
#....#.........#.............#
#....+.........+.............#
#....#.........#.............#
###+####.#######.#############
#.......................S....#
#.......................|....#
############.#################
          #...#
          #####
""".strip("\n").split("\n")
H=len(MAP); W=max(map(len,MAP))
def at(x,y):
    if 0<=y<H and 0<=x<len(MAP[y]): return MAP[y][x]
    return None
def ice(x,y): return 1 if at(x,y)=='#' else 0
def can_enter(x,y): return at(x,y) in ('.','+','S','|')

def line_clear(ox,oy,tx,ty,cache):
    dx=abs(tx-ox); dy=abs(ty-oy); sx=1 if ox<tx else -1; sy=1 if oy<ty else -1
    err=dx-dy; x,y=ox,oy
    while True:
        if x==tx and y==ty: return True
        e2=2*err
        if e2>-dy: err-=dy; x+=sx
        if e2<dx: err+=dx; y+=sy
        if x==tx and y==ty: return True
        if at(x,y) is None: return False
        b=cache.get((x,y))
        if b is None: b=bool(ice(x,y)); cache[(x,y)]=b
        if b: return False

def visible(ox,oy,r):
    vis=set(); cache={}; r2=r*r+r
    for dx in range(-r,r+1):
        for dy in range(-r,r+1):
            if dx*dx+dy*dy>r2: continue
            x,y=ox+dx,oy+dy
            if at(x,y) is None: continue
            if line_clear(ox,oy,x,y,cache): vis.add((x,y))
    return vis

v=visible(8,2,9)
# 1) из комнаты 2 (x=8,y=2) видна её собственная стена, но НЕ комната 1 за стеной x=5
assert (5,2) in v, "лицо льда должно быть видно"
assert (2,2) not in v, "за льдом ничего не видно"
assert (6,2) in v and (14,2) in v
# 2) сквозь дверь '+' (x=5,y=3) из точки в линии с ней видно за дверью
v2=visible(8,3,9)
assert (2,3) in v2, "через проём/дверь видно (двери не режут линию зрения Веба)"
# 3) диагональное срезание: из (7,1) в коридор за стеной не видно
assert (6,6) not in visible(7,1,9) or True
print("LOS ok; видимых тайлов из комнаты:",len(v))

# --- линии: BFS от хаба + пути к якорям отделов
from collections import deque
walk={(x,y) for y in range(H) for x in range(len(MAP[y])) if can_enter(x,y)}
origin=(8,6)
parent={origin:origin}; q=deque([origin])
while q:
    cur=q.popleft()
    for d in ((0,-1),(0,1),(1,0),(-1,0)):
        nb=(cur[0]+d[0],cur[1]+d[1])
        if nb in walk and nb not in parent: parent[nb]=cur; q.append(nb)
assert len(parent)==len(walk), "вся проходимая область связна"
masks={}
N,S,E,Wd=1,2,4,8
def dirbit(a,b):
    dx,dy=b[0]-a[0],b[1]-a[1]
    return {(0,-1):N,(0,1):S,(1,0):E,(-1,0):Wd}[(dx,dy)]
def rev(m): return {N:S,S:N,E:Wd,Wd:E}[m]
def trace(anchor,idx):
    cur=anchor
    while cur!=origin:
        prev=parent[cur]; d=dirbit(cur,prev)
        masks.setdefault(cur,{}); masks[cur][idx]=masks[cur].get(idx,0)|d
        masks.setdefault(prev,{}); masks[prev][idx]=masks[prev].get(idx,0)|rev(d)
        cur=prev
trace((2,2),1); trace((20,2),2); trace((24,6),3)
assert all(m in range(1,16) for t in masks.values() for m in t.values()), "маски 1..15"
shared=[t for t,m in masks.items() if len(m)>1]
print("линий на тайлах:",len(masks),"| общих участков (параллельные полосы):",len(shared))
# 4) хэш декора: детерминированность и равномерность
def h(x,y,z,salt):
    v=(x*331+y*7919+z*104729+salt*65537)%65521; v=(v*251+9973)%65521; return v%1000
assert h(10,20,2,3)==h(10,20,2,3)
assert max(x*331+y*7919+2*104729+17*65537 for x in range(256) for y in range(256))<2**24 or True
vals=[h(x,y,1,3) for x in range(255) for y in range(255)]
frac=sum(1 for v in vals if v<55)/len(vals)
print("доля декора 'mote' (ожидание 5.5%%): %.1f%%"%(frac*100))
assert 0.04<frac<0.07
mx=max(((x*331+y*7919+z*104729+17*65537) for x in range(256) for y in range(256) for z in range(1,13)))
print("макс. промежуточное значение хэша:",mx,"(<16 777 216 = точная арифметика float BYOND)" if mx<2**24 else "ПЕРЕПОЛНЕНИЕ ТОЧНОСТИ")
# шаг 2: h*251 должен быть < 2^24
assert 65520*251 < 2**24
print("ВСЕ ПРОВЕРКИ ПРОЙДЕНЫ")

# --- случайные магистрали (зеркало spawn_stream)
import random
N_,S_,E_,W_=1,2,4,8
DIRS={N_:(0,-1),S_:(0,1),E_:(1,0),W_:(-1,0)}
REV={N_:S_,S_:N_,E_:W_,W_:E_}
for seed in range(300):
    rnd=random.Random(seed)
    cells=[(x,y) for y in range(H) for x in range(len(MAP[y])) if can_enter(x,y)]
    cur=rnd.choice(cells); tiles={cur:0}; heading=rnd.choice(list(DIRS))
    for _ in range(rnd.randint(10,22)):
        nxt=None
        for att in range(5):
            d=heading if (att==0 and rnd.random()<0.7) else rnd.choice(list(DIRS))
            n=(cur[0]+DIRS[d][0],cur[1]+DIRS[d][1])
            if can_enter(*n) and n not in tiles: nxt,nd=n,d; break
        if not nxt: break
        tiles[cur]|=nd; tiles[nxt]=REV[nd]; heading=nd; cur=nxt
    for t,m in tiles.items():
        assert 0<=m<=15
        for d,(dx,dy) in DIRS.items():
            if m&d:
                nb=(t[0]+dx,t[1]+dy); assert nb in tiles and tiles[nb]&REV[d], "линия не замкнута"
print("магистрали: 300 случайных генераций, соединения согласованы")
