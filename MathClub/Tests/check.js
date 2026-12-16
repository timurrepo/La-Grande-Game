// Run with Node 18+ from the project root.
const vm=require('node:vm'), fs=require('node:fs'), assert=require('node:assert/strict')
const source=['mobile','math','app'].map(n=>fs.readFileSync('Web/'+n+'.js','utf8')).join('\n')
let saved,exported
function launch(base64){
  const elements={}
  const context=vm.createContext({
    document:{querySelector:s=>elements[s]||(elements[s]={parentNode:{},offsetLeft:0}),querySelectorAll:()=>[]},
    window:{savedClub:base64,webkit:{messageHandlers:{club:{postMessage({action,data}){
      if(action==='save')saved=Buffer.from(data).toString('base64')
      if(action==='share')exported=Buffer.from(data).toString('base64')
    }}}}},
    scrollTo(){},atob,TextDecoder,confirm:()=>true,alert:s=>{throw Error(s)},assert
  })
  vm.runInContext(source,context)
  return code=>vm.runInContext(code,context)
}
let run=launch()
run(`
assert.equal(db.bank.length,72)
assert.equal(new Set(db.bank.map(q=>q.q)).size,72)
for(let t=0;t<6;t++)for(let l=0;l<3;l++)for(let m=0;m<2;m++){
 assert.equal(db.bank.filter(q=>q.t===t&&q.l===l&&q.m===m).length,2)
 for(let n=0;n<117;n++){
   let q=make(t,l,m,n)
   assert.ok(Number.isSafeInteger(q.u)&&Number.isSafeInteger(q.v))
   assert.equal(points(q),3+2*l)
 }
}
for(let i=0;i<5;i++)go(i)
exam()
assert.equal(new Set(db.test.ids).size,30)
db.test.ids.forEach((id,j)=>assert.equal(db.bank[id].l,Math.floor(j/10)))
$('input').value=db.bank[idx].v
$('form').onsubmit({preventDefault(){}})
`)
run=launch(saved)
run(`
assert.equal(db.test.a.length,1)
exam()
while(db.test){
 $('input').value=db.bank[idx].v
 $('form').onsubmit({preventDefault(){}})
}
assert.equal(db.log[0].s,150)
assert.equal(db.log[0].max,150)
assert.equal(db.weak.length,0)
start([0,6,12],'Проверка')
$('input').value=db.bank[idx].v
$('form').onsubmit({preventDefault(){}})
early()
assert.equal(db.log[0].s,3)
assert.equal(db.log[0].max,15)
assert.equal(db.weak.length,2)
solve(6)
for(let a of [db.bank[6].u,db.bank[6].v]){
 $('input').value=a
 $('form').onsubmit({preventDefault(){}})
}
assert.equal(db.weak.length,1)
backup()
`)
run=launch()
run("importClub('"+exported+"');assert.equal(db.log.length,3);assert.equal(db.weak.length,1);assert.equal(db.log[1].name,'Проверка')")
console.log('OK: 72 unique tasks, 4212 parameter sets, scoring, resume, review, JSON round trip')
