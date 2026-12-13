import React,{useEffect,useRef,useState} from 'react'
import {ArrowLeft,ArrowRight,ArrowUp,ArrowDown,Hourglass,RotateCcw,Volume2,VolumeX,Heart,Backpack,Trash2,Moon} from 'lucide-react'
import {cfg,act,start,route} from './game'
import {paint} from './paint'
import './style.css'

const key='shrine-v1'
const fresh=()=>start(1+crypto.getRandomValues(new Uint32Array(1))[0]%999999)
function load(){
  try{return JSON.parse(localStorage.getItem(key))||fresh()}catch{return fresh()}
}
const W=cfg.width
const keys={ArrowLeft:-1,ArrowRight:1,ArrowUp:-W,ArrowDown:W,w:-W,a:-1,s:W,d:1,' ':0}
let audio
function note(freq){
  audio??=new AudioContext()
  const tone=audio.createOscillator(),gain=audio.createGain()
  tone.frequency.value=freq
  gain.gain.value=.06
  gain.gain.exponentialRampToValueAtTime(.0001,audio.currentTime+.65)
  tone.connect(gain).connect(audio.destination)
  tone.start()
  tone.stop(audio.currentTime+.7)
}
export default function Shrine(){
  const [s,set]=useState(load)
  const [sound,toggle]=useState(false)
  const canvas=useRef()
  useEffect(()=>{
    document.title='幽灯神隐'
    paint(canvas.current,s)
    try{localStorage.setItem(key,JSON.stringify(s))}catch{}
  },[s])
  useEffect(()=>{
    if(!sound)return
    let i=0
    const timer=setInterval(()=>note([220,330,440,494,392,330,294,330][i++%8]),850)
    return ()=>clearInterval(timer)
  },[sound])
  function move(a,i){
    const next=act(s,a,i)
    set(next)
    if(sound&&next!==s)note(next.hp<s.hp?110:next.p===s.p?180:600)
  }
  useEffect(()=>{
    function press(e){
      if(!Object.hasOwn(keys,e.key)||e.ctrlKey||e.metaKey||e.altKey)return
      e.preventDefault()
      move(keys[e.key])
    }
    window.addEventListener('keydown',press)
    return ()=>window.removeEventListener('keydown',press)
  })
  function point(e){
    const r=canvas.current.getBoundingClientRect()
    const p=Math.floor((e.clientX-r.left)*W/r.width)+W*Math.floor((e.clientY-r.top)*cfg.height/r.height)
    const path=route(s,p)
    if(s.tiles[p]&&path.length)move((path[1]??s.p)-s.p)
  }
  return <main>
    <header><Moon size={35}/><h1>幽灯神隐</h1><span>第{'一二三四五'[s.level]}层 · {cfg.floors[s.level]}</span>
      <button title={sound?'静音':'开启音乐和音效'} onClick={()=>{if(!sound)note(440);toggle(!sound)}}>{sound?<Volume2/>:<VolumeX/>}</button>
      <button title="新的一局" onClick={()=>{if(s.end||confirm('放弃本局并重新开始？'))set(fresh())}}><RotateCcw/></button>
    </header>
    <section>
      <div>
        <div className="board">
          <canvas ref={canvas} width={W*16} height={cfg.height*16} onClick={point}/>
          {s.end&&<article><h1>{s.end}</h1>第 {s.level+1} 层 · {s.turn} 回合 · 净化 {s.kills}
            <button onClick={()=>set(fresh())}>再入幽境</button></article>}
        </div>
        <footer><span>回合 {s.turn}</span>净化 {s.kills} · 种子 {s.seed}</footer>
      </div>
      <aside>
        <h2><Heart fill="#ff7774" size={18}/>生命 <span>{s.hp} / {s.max}</span></h2>
        <div className="meter"><div style={{width:s.hp/s.max*100+'%'}}/></div>
        攻击 {s.atk}　护盾 {s.shield}　冻结 {s.freeze}
        <h2><Backpack size={19}/>行囊 <span>{s.bag.length} / {cfg.capacity}</span></h2>
        <div className="bag">{s.bag.map((id,i)=>{
          const [name,type,v]=cfg.items[id]
          return <div key={i}><button disabled={!!s.end} title={`使用${name}`} onClick={()=>move('use',i)}>{name}<small>{type} +{v}</small></button>
          <button title="放下" disabled={!!s.end||s.loot.some(l=>l.p===s.p)} onClick={()=>move('drop',i)}><Trash2 size={16}/></button></div>
        })}</div>
        <div className="logs">{s.log.map((msg,i)=><p key={i}>{msg}</p>)}</div>
        <nav>{[[-1,ArrowLeft,'左'],[-W,ArrowUp,'上'],[W,ArrowDown,'下'],[1,ArrowRight,'右'],[0,Hourglass,'等待']].map(([d,Icon,title])=>
          <button key={d} title={title} onClick={()=>move(d)}><Icon size={19}/></button>)}</nav>
      </aside>
    </section>
  </main>
}
