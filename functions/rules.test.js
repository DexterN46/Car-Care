// Local Firebase Emulator Suite only. Synthetic accounts, no production credentials.
'use strict';
const {before,after,test}=require('node:test');
const fs=require('node:fs');
const path=require('node:path');
const {initializeTestEnvironment,assertSucceeds,assertFails}=require('@firebase/rules-unit-testing');
const {doc,setDoc,getDoc,updateDoc,serverTimestamp,Timestamp}=require('firebase/firestore');
const {ref,uploadBytes,getMetadata}=require('firebase/storage');
let env;
const projectId='demo-carcare';
if(!process.env.FIRESTORE_EMULATOR_HOST || !process.env.FIREBASE_STORAGE_EMULATOR_HOST) throw new Error('Run only via Firebase emulators:exec.');
before(async()=>{
  env=await initializeTestEnvironment({projectId,firestore:{rules:fs.readFileSync(path.join(__dirname,'../firestore.rules'),'utf8')},storage:{rules:fs.readFileSync(path.join(__dirname,'../storage.rules'),'utf8')}});
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async ctx=>{
    const db=ctx.firestore();
    for(const uid of ['owner-a','owner-b','mechanic-a']){
      await setDoc(doc(db,'users',uid),{email:uid+'@example.test',name:uid,role:uid==='mechanic-a'?'mechanic':'owner',requestedRole:'owner',createdAt:Timestamp.now()});
    }
    await setDoc(doc(db,'users','owner-a','vehicles','car-a'),{brand:'Test',model:'A',mileage:100});
    await setDoc(doc(db,'users','owner-a','reminders','reminder-a'),{vehicleId:'car-a',title:'Test',body:'Local test',dueAt:Timestamp.now(),status:'pending',createdAt:Timestamp.now()});
  });
});
after(async()=>{await env?.cleanup();});
test('owner reads and updates own vehicle',async()=>{
  const db=env.authenticatedContext('owner-a').firestore();
  const ref=doc(db,'users','owner-a','vehicles','car-a');
  await assertSucceeds(getDoc(ref));
  await assertSucceeds(updateDoc(ref,{mileage:101}));
});
test('private data cannot be read by another or anonymous account',async()=>{
  for(const ctx of [env.authenticatedContext('owner-b'),env.unauthenticatedContext()]){
    await assertFails(getDoc(doc(ctx.firestore(),'users','owner-a','vehicles','car-a')));
  }
});
test('approved role is protected; ordinary profile changes work',async()=>{
  const db=env.authenticatedContext('owner-a').firestore();
  const ref=doc(db,'users','owner-a');
  await assertSucceeds(updateDoc(ref,{name:'Driver A'}));
  await assertFails(updateDoc(ref,{role:'mechanic'}));
});
test('new account creates owner profile only',async()=>{
  const db=env.authenticatedContext('new-owner',{email:'new@example.test'}).firestore();
  const ref=doc(db,'users','new-owner');
  const data={email:'new@example.test',name:'New user',requestedRole:'mechanic',createdAt:serverTimestamp()};
  await assertFails(setDoc(ref,{...data,role:'mechanic'}));
  await assertSucceeds(setDoc(ref,{...data,role:'owner'}));
});
test('reminder status is controlled by backend',async()=>{
  const db=env.authenticatedContext('owner-a').firestore();
  await assertFails(updateDoc(doc(db,'users','owner-a','reminders','reminder-a'),{status:'sent'}));
});

test('owner can store a bounded image; unrelated account cannot read it',async()=>{
  const owner=env.authenticatedContext('owner-a').storage();
  const foreign=env.authenticatedContext('owner-b').storage();
  const objectPath='users/owner-a/profile/avatar';
  // Synthetic local fixture, metadata only (not real image content validation).
  const bytes=new Uint8Array([137,80,78,71]);
  await assertSucceeds(uploadBytes(ref(owner,objectPath),bytes,{contentType:'image/png'}));
  await assertSucceeds(getMetadata(ref(owner,objectPath)));
  await assertFails(getMetadata(ref(foreign,objectPath)));
  await assertFails(uploadBytes(ref(owner,'users/owner-a/profile/invalid'),bytes,{contentType:'text/plain'}));
});

test('summary validates range and protects unrelated paths',async()=>{
  const db=env.authenticatedContext('owner-a').firestore();
  const summary=doc(db,'users','owner-a','dashboard','summary');
  await assertSucceeds(setDoc(summary,{monthlyExpenses:220}));
  await assertSucceeds(setDoc(summary,{healthScore:85},{merge:true}));
  await assertFails(updateDoc(summary,{healthScore:101}));
  await assertFails(setDoc(doc(db,'users','owner-a','internal','hidden'),{secret:true}));
});

test('only chat participants can read messages or upload chat images',async()=>{
  const owner=env.authenticatedContext('owner-a');
  const mechanic=env.authenticatedContext('mechanic-a');
  const outsider=env.authenticatedContext('owner-b');
  const chat=doc(owner.firestore(),'chats','test-chat');
  await assertSucceeds(setDoc(chat,{
    participants:['owner-a','mechanic-a'],ownerId:'owner-a',mechanicId:'mechanic-a',createdAt:serverTimestamp()
  }));
  await assertSucceeds(getDoc(doc(mechanic.firestore(),'chats','test-chat')));
  await assertFails(getDoc(doc(outsider.firestore(),'chats','test-chat')));
  const message=doc(owner.firestore(),'chats','test-chat','messages','m1');
  await assertSucceeds(setDoc(message,{senderId:'owner-a',text:'Local test',imagePath:'',createdAt:serverTimestamp()}));
  await assertFails(getDoc(doc(outsider.firestore(),'chats','test-chat','messages','m1')));
  const object='chats/test-chat/owner-a/img1';
  await assertSucceeds(uploadBytes(ref(owner.storage(),object),new Uint8Array([1,2]),{contentType:'image/png'}));
  await assertSucceeds(getMetadata(ref(mechanic.storage(),object)));
  await assertFails(getMetadata(ref(outsider.storage(),object)));
});

test('storage rejects unsupported path and oversized images; permits own deletion',async()=>{
  const {deleteObject}=require('firebase/storage');
  const owner=env.authenticatedContext('owner-a').storage();
  await assertFails(uploadBytes(ref(owner,'users/owner-a/profile/other'),new Uint8Array([1]),{contentType:'image/png'}));
  await assertFails(uploadBytes(ref(owner,'users/owner-a/vehicles/too_large'),new Uint8Array(5*1024*1024+1),{contentType:'image/png'}));
  await assertSucceeds(uploadBytes(ref(owner,'users/owner-a/vehicles/delete_me'),new Uint8Array([1]),{contentType:'image/jpeg'}));
  await assertSucceeds(deleteObject(ref(owner,'users/owner-a/vehicles/delete_me')));
});
