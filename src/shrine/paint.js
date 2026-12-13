import { cfg } from './game'

const hero=[
'   rr    rr','  rrrrwwrrrr','  rwwwwwwwr','  wwwwwwwww','  wkwwwwwkw',
'  wkwwwwwkw','   wwrkrww','  rrrrrrrrr',' rrwwryrwwrr',' rwwwryrwwwr','   rrwwwrr','   kk   kk']
const spirit=[
'       c','     cc  c','  c ccccc','   ccccccc','  ccwwwwwcc',
' ccwkkwkkwcc',' ccwkkwkkwcc','  ccwwwwwcc','   ccccccc','  cc  cc cc']
const gate=['kkkkkkkkkkkkkk','rrrrrrrrrrrrrr','  rr  yy  rr','  rr  yy  rr',' rrrrrrrrrrrr','  rr      rr','  rr      rr','  rr      rr','  rr      rr','  kk      kk',' kkkk    kkkk']
const bag=['    y y','   yyyyy','    rrr','   yyyyy','  yyywyyy','  yywwwyy','  yyywyyy','   ooooo']
export function paint(canvas,s){
  const ctx=canvas.getContext('2d')
  const W=cfg.width
  let x,y
  const at=p=>{x=p%W*16;y=Math.floor(p/W)*16}
  const rect=(color,a,b,w,h)=>{
    ctx.fillStyle=color
    ctx.fillRect(x+a,y+b,w,h)
  }
  function sprite(rows,c){
    const colors={r:'#ff564c',w:'#fff4d9',y:'#ffcb53',k:'#251831',o:'#ba602d',c}
    rect('#16132699',2,12,12,3)
    for(const outline of [true,false])rows.forEach((row,j)=>[...row].forEach((v,i)=>{
      if(v===' ')return
      const a=i+(rows===gate?1:2),b=j+14-rows.length
      if(outline)rect('#151228',a-1,b-1,3,3)
      else rect(colors[v],a,b,1,1)
    }))
  }
  s.tiles.forEach((tile,p)=>{
    at(p)
    const n=(p*9311+s.seed*17)%107
    rect('#161527',0,0,16,16)
    if(tile){
      rect('#36334b',0,0,16,16)
      rect(['#57566a','#525367','#545469'][n%3],0,0,15,15)
      rect('#68687b',1,0,13,1)
      rect('#414155',n%10+1,n%11+2,3,1)
      if(!s.tiles[p-W])rect('#201d394d',0,0,16,4)
      if(n%4===0)rect('#eb96a6',10,10,2,1)
    }else if(s.tiles[p+W]){
      rect('#30283e',0,1,16,14)
      for(let j=0;j<2;j++)rect('#463850',j*8,7,7,6)
      rect('#645069',0,2,15,4)
      rect('#a56574',0,1,15,1)
      if(n%5===0){
        rect('#ff693c',5,5,6,7)
        rect('#ffdd79',6,5,4,6)
        rect('#24192e',4,3,8,2)
      }
    }else{
      for(let j=0;j<12;j++){
        const a=(n+j*7)%14,b=(n*j+j*j)%14
        rect(['#221d36','#30243f','#412843','#652f50','#ac4964'][n%8?j%3:j%5],a,b,3,2)
      }
    }
  })
  at(s.exit);sprite(gate)
  for(const l of s.loot){at(l.p);sprite(bag)}
  for(const e of s.enemies){
    at(e.p)
    sprite(spirit,['#46d6c7','#ff785c','#aba3f0','#7fbaff','#fca34d','#92edff','#b3d96a','#dc75df','#c098fe','#ff334e'][e.id])
    rect('#22152a',2,0,12,2)
    rect('#ff696a',2,0,Math.ceil(12*e.hp/cfg.enemies[e.id][1]),1)
  }
  at(s.p)
  rect('#ffda80',6,-2,4,1)
  rect('#ffda80',7,-1,2,1)
  sprite(hero)
}
