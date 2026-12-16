function send(action,data){window.webkit.messageHandlers.club.postMessage({action:action,data:data})}
function decodeClub(s){
    let raw=atob(s),bytes=new Uint8Array(raw.length)
    for(let i=0;i<raw.length;i++)bytes[i]=raw.charCodeAt(i)
    if(typeof TextDecoder!=='undefined')return JSON.parse(new TextDecoder('utf-8').decode(bytes))
    return JSON.parse(decodeURIComponent(escape(raw)))
}
function importClub(s){
    try{
        const z=decodeClub(s),int=Number.isSafeInteger,str=x=>typeof x==='string',
        id=x=>int(x)&&x>=0&&x<z.bank.length,
        group=r=>r&&str(r.name)&&Array.isArray(r.ids)&&r.ids.every(id)&&Array.isArray(r.a)&&r.a.every(x=>x===null||int(x))
        if(!Array.isArray(z.bank)||!z.bank.length||!z.bank.every(q=>[q.q,q.h,q.e,q.f].every(str)&&[q.u,q.v,q.t,q.l,q.m].every(int)&&topics[q.t]&&levels[q.l]&&modes[q.m])||
           !Array.isArray(z.weak)||!z.weak.every(id)||!Array.isArray(z.log)||!z.log.every(r=>str(r.name)&&str(r.d)&&/^\d{4}-\d\d-\d\d$/.test(r.d)&&int(r.s)&&int(r.max)&&r.max>0&&r.s>=0&&r.s<=r.max&&(!r.ids||group(r))&&(!r.wrong||Array.isArray(r.wrong))&&(r.count==null||int(r.count)))||
           (z.test!=null&&(!group(z.test)||z.test.a.length>=z.test.ids.length)))throw Error()
        if(confirm('Заменить текущие данные данными из копии?')){
            db=z;selected=[];filters=['','','',''];historyFilter='';save();go(0)
        }
    }catch(e){alert('Файл не подходит. Выбери резервную копию Матклуба.')}
}
function fields(fd){let o={};fd.forEach((v,k)=>o[k]=v);return o}
const modal=document.querySelector('dialog')
if(!modal.showModal){
    modal.showModal=function(){modal.setAttribute('open','');document.body.classList.add('locked')}
    modal.close=function(){modal.removeAttribute('open');document.body.classList.remove('locked')}
}
