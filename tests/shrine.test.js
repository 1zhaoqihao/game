import test from 'node:test'
import assert from 'node:assert/strict'
import {act,start,cfg,directions,route} from '../src/shrine/game.js'

test('repeatable, connected, distinct spawns',()=>{
  for(let i=1;i<=200;i++){
    const s=start(i)
    assert.deepEqual(s,start(i))
    const seen=new Set([s.p])
    for(const p of seen)for(const d of directions)if(s.tiles[p+d])seen.add(p+d)
    assert.equal(seen.size,s.tiles.filter(Boolean).length)
    assert.equal(new Set([s.p,s.exit,...[...s.loot,...s.enemies].map(e=>e.p)]).size,13)
  }
})
test('wall, pickup, use, drop, pursuit, defeat',()=>{
  const s=start(42)
  const wall=s.tiles.findIndex((v,p)=>v&&!s.tiles[p-1])
  const atWall={...s,p:wall}
  assert.equal(act(atWall,-1),atWall)
  assert.equal(act(s,1).bag.length,3)
  assert.equal(act({...s,hp:1},'use',0).hp,7)
  assert.equal(act(s,'drop',0).bag.length,1)
  s.enemies=[{id:0,p:s.p+2,hp:5}]
  const near=act(s,0)
  assert.equal(near.enemies[0].p,s.p+1)
  assert.equal(act(near,1).kills,1)
  assert.ok(act({...near,hp:1},0).end)
})
test('guard, ranged strike, dash',()=>{
  const s=start(42)
  const enemy=(id,d)=>act({...s,enemies:[{id,p:s.p+d,hp:10}],turn:1},0)
  assert.equal(enemy(2,2).enemies[0].p,s.p+2)
  assert.equal(enemy(5,2).hp,s.hp-3)
  const row=s.tiles.findIndex((v,p)=>v&&[1,2,3].every(d=>s.tiles[p+d]))
  s.p=row
  assert.equal(enemy(8,3).enemies[0].p,row+1)
})
test('complete all floors with ordinary moves and attacks',()=>{
  let s=start(21)
  for(let i=0;i<500&&!s.end;i++){
    const boss=s.enemies.find(e=>e.id===9)
    const path=route(s,boss?.p??s.exit)
    const heal=s.bag.findIndex(id=>cfg.items[id][1]==='疗伤')
    s=s.hp<s.max-6&&heal>=0?act(s,'use',heal):act(s,path[1]-s.p)
  }
  assert.equal(s.end,'封印完成')
})
