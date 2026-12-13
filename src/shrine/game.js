import { RNG, Path } from 'rot-js'
import cfg from '../../data/shrine.json' with { type:'json' }
export {cfg}
const W=cfg.width
export const directions=[-W,-1,1,W]

function floor(s){
  const rng=RNG.clone().setSeed(s.seed*31+s.level+1)
  const roll=n=>rng.getUniformInt(0,n-1)
  const tiles=Array(W*cfg.height).fill(0)
  const centers=[]
  for(let i=0;i<6;i++){
    const x=4+i%3*9+roll(3)-1,y=4+Math.floor(i/3)*8+roll(3)-1
    const p=y*W+x
    centers.push(p)
    const radius=Math.min(2+roll(2),x-1,W-x-2)
    for(let j=-2;j<=2;j++)for(let k=-radius;k<=radius;k++)tiles[p+j*W+k]=1
    if(!i) continue
    const parent=centers[i-(i%3===0 || (i>3 && roll(2))?3:1)]
    let q=p
    while(q%W!==parent%W){q+=Math.sign(parent%W-q%W);tiles[q]=1}
    while(q!==parent){q+=W*Math.sign(parent-q);tiles[q]=1}
  }
  const reserved=[...centers,centers[0]+1,centers[5]+1]
  const free=tiles.flatMap((v,p)=>v && !reserved.includes(p)?[p]:[])
  const spot=()=>free.splice(roll(free.length),1)[0]
  const enemies=centers.slice(1).map((p,i)=>{
    const id=i===4?s.level*2+1:roll(s.level*2+1)
    return {p,id,hp:cfg.enemies[id][1]}
  })
  return {...s,tiles,p:centers[0],exit:centers[5]+1,enemies,
    loot:centers.map((_,i)=>({p:i?spot():centers[0]+1,id:roll(cfg.items.length)})),
    log:[`踏入${cfg.floors[s.level]}，寻找朱红鸟居。`]}
}

export function start(seed){
  return floor({seed,turn:0,level:0,hp:cfg.health,max:cfg.health,atk:cfg.attack,
    shield:0,freeze:0,bag:[0,10],kills:0})
}

export function route(s,to,blocked=[]){
  const path=[]
  new Path.AStar(to%W,Math.floor(to/W),(x,y)=>!!s.tiles[y*W+x]&&!blocked.includes(y*W+x),
    {topology:4}).compute(s.p%W,Math.floor(s.p/W),(x,y)=>path.push(y*W+x))
  return path
}

export function act(state,action,index){
  if(state.end)return state
  const s=structuredClone(state)
  const log=t=>{s.log=[t,...s.log].slice(0,3)}
  const clean=()=>{
    s.enemies=s.enemies.filter(e=>{
      if(e.hp>0)return true
      s.kills++
      log(`净化了${cfg.enemies[e.id][0]}。`)
      return false
    })
  }
  if(action==='use'||action==='drop'){
    if(s.bag[index]===undefined)return state
    const [id]=s.bag.splice(index,1)
    const [name,type,v]=cfg.items[id]
    if(action==='drop'){
      if(s.loot.some(l=>l.p===s.p))return state
      s.loot.push({p:s.p,id})
      log(`放下${name}。`)
    }else{
      if(type==='生命上限')s.max+=v
      if(type==='疗伤'||type==='生命上限')s.hp=Math.min(s.max,s.hp+v)
      if(type==='攻击')s.atk+=v
      if(type==='护盾')s.shield+=v
      if(type==='冻结')s.freeze+=v
      if(type==='全场伤害')s.enemies.forEach(e=>e.hp-=v)
      log(`${name} · ${type} +${v}`)
    }
  }else{
    if(action!==0&&!directions.includes(action))return state
    const p=s.p+action
    if(!s.tiles[p])return state
    const target=s.enemies.find(e=>e.p===p)
    if(target){
      target.hp-=s.atk
      log(`击中${cfg.enemies[target.id][0]}，伤害 ${s.atk}。`)
    }else{
      s.p=p
      const i=s.loot.findIndex(l=>l.p===p)
      if(i>=0 && s.bag.length<cfg.capacity){
        s.bag.push(s.loot.splice(i,1)[0].id)
        log(`拾得${cfg.items[s.bag.at(-1)][0]}。`)
      }else if(i>=0)log('行囊已满。')
    }
  }
  s.turn++
  clean()
  if(s.p===s.exit){
    if(s.level===cfg.floors.length-1){
      if(!s.enemies.some(e=>e.id===cfg.enemies.length-1))return {...s,end:'封印完成'}
      log('荒神尚在，鸟居被封印。')
    }else return floor({...s,level:s.level+1,hp:Math.min(s.max,s.hp+cfg.rest)})
  }
  if(s.freeze){s.freeze--;return s}
  for(const e of s.enemies){
    const [name,,damage,range,period]=cfg.enemies[e.id]
    if(s.turn%period)continue
    const path=route(s,e.p,s.enemies.filter(m=>m!==e).map(m=>m.p))
    const ranged=e.id===5 && path.length===3 && Math.abs(e.p-s.p)!==W+1 && Math.abs(e.p-s.p)!==W-1
    if(e.id===2 && path.length>2)continue
    if(path.length===2||ranged){
      const hit=Math.max(0,damage-s.shield)
      s.shield=Math.max(0,s.shield-damage)
      s.hp=Math.max(0,s.hp-hit)
      log(`${name}袭来，损失 ${hit} 生命。`)
      if(!s.hp)return {...s,end:'魂归幽境',bag:[]}
    }else if(path.length>2&&path.length<=range+1){
      e.p=path.at(e.id===8&&path.length>3?-3:-2)
    }
  }
  return s
}
