import Foundation
let suite = "praxis.mail.tests." + UUID().uuidString
let defaults = UserDefaults(suiteName: suite)!
defer { defaults.removePersistentDomain(forName:suite) }
let store = Mailbox(defaults:defaults)
let a="a@example.test", b="b@example.test", c="c@example.test"
store.register(LabContact(id:a,name:"A"));store.register(LabContact(id:b,name:"B"));store.register(LabContact(id:c,name:"C"))
let ab=store.start(a,kind:.personal,peer:b,title:"B")
assert(!store.send(a,thread:ab,text:"   ",russian:false))
assert(!store.send(a,thread:ab,text:String(repeating:"x",count:4001),russian:false))
assert(store.send(a,thread:ab,text:"hello",russian:false))
let ba="personal:"+a
assert(store.thread(b,ba)?.unread==1);assert(store.thread(b,ba)?.messages.first?.text=="hello");assert(store.threads(c).isEmpty)
store.markRead(b,ba);assert(store.thread(b,ba)?.unread==0)
assert(store.send(b,thread:ba,text:"hi",russian:false));assert(store.thread(a,ab)?.unread==1);assert(store.thread(a,ab)?.messages.count==2)
store.archive(a,ab,true);assert(store.thread(a,ab)?.archived==true);assert(store.thread(b,ba)?.archived==false)
assert(store.send(b,thread:ba,text:"follow up",russian:false));assert(store.thread(a,ab)?.archived==false)
let ai=store.start(a,kind:.assistant,peer:"assistant:local",title:"General")
let ai2=store.start(a,kind:.assistant,peer:"assistant:local",title:"Other")
assert(ai != ai2);assert(store.send(a,thread:ai,text:"feedback",russian:false));assert(store.thread(a,ai)?.messages.last?.text.contains("observation")==true);assert(store.thread(a,ai2)?.messages.isEmpty==true)
store.rename(a,ai,"Renamed");assert(store.thread(a,ai)?.title=="Renamed")
let demo=store.start(a,kind:.demo,peer:"npc:alex",title:"Alex");assert(store.send(a,thread:demo,text:"Hi",russian:true));assert(store.thread(a,demo)?.messages.count==2)
let reopened=Mailbox(defaults:defaults);assert(reopened.thread(a,ab)?.messages.count==3);assert(reopened.thread(a,ai)?.title=="Renamed")
store.delete(a,ab);assert(store.thread(a,ab)==nil);assert(store.thread(b,ba)?.messages.count==3)
store.erase(a);assert(store.threads(a).isEmpty);assert(!store.contacts.contains{$0.id==a});assert(!store.send(b,thread:ba,text:"test",russian:false))
print("PASS: local delivery, unread counts, isolation, archive, persistence, assistant, rename, deletion, validation")
