'use strict';
const {onSchedule}=require('firebase-functions/v2/scheduler');
const {initializeApp}=require('firebase-admin/app');
const {getFirestore,Timestamp,FieldValue}=require('firebase-admin/firestore');
const {getMessaging}=require('firebase-admin/messaging');
const {randomUUID}=require('node:crypto');
const {MAX_ATTEMPTS,canClaim,resultStatus}=require('./reminder_logic');
initializeApp();
const db=getFirestore();
const permanent=new Set(['messaging/registration-token-not-registered','messaging/invalid-registration-token']);
async function processReminder(ref) {
  const userRef=ref.parent.parent;
  if(!userRef || userRef.path.split('/').length!==2 || userRef.parent.id!=='users')return;
  const id=randomUUID();
  const data=await db.runTransaction(async tx=>{
    const snap=await tx.get(ref);
    if(!snap.exists)return null;
    const d=snap.data(), now=Date.now();
    if(d.status==='pending' && (d.attempts||0)>=MAX_ATTEMPTS && (!d.leaseUntil||d.leaseUntil.toMillis()<=now)){
      tx.update(ref,{status:'failed',leaseUntil:FieldValue.delete(),claimId:FieldValue.delete()});return null;
    }
    if(!canClaim(d,now))return null;
    const attempts=(d.attempts||0)+1;
    tx.update(ref,{attempts,claimId:id,leaseUntil:Timestamp.fromMillis(now+5*60*1000)});
    return {...d,attempts};
  });
  if(!data)return;
  let status='failed', delivered=0;
  try{
    const devices=await userRef.collection('devices').limit(100).get();
    if(devices.empty){status='no_device';}
    else{
      const tokens=devices.docs.map(d=>d.id);
      // Generic lock-screen text avoids disclosing private vehicle records.
      const response=await getMessaging().sendEachForMulticast({tokens,notification:{title:'CarCare maintenance reminder',body:'Open CarCare to review your scheduled service.'},data:{reminderId:ref.id}});
      delivered=response.successCount;
      let retryable=false;
      await Promise.all(response.responses.map(async(r,i)=>{
        if(!r.success){
          if(permanent.has(r.error?.code))await devices.docs[i].ref.delete();
          else retryable=true;
        }
      }));
      status=resultStatus(delivered,retryable,data.attempts);
    }
  }catch(error){
    console.error('Reminder delivery failed',error.code||'unknown');
    status=resultStatus(delivered,true,data.attempts);
  }
  await db.runTransaction(async tx=>{
    const snap=await tx.get(ref);
    if(!snap.exists||snap.data().claimId!==id)return;
    tx.update(ref,{status,deliveredCount:delivered,processedAt:FieldValue.serverTimestamp(),leaseUntil:FieldValue.delete(),claimId:FieldValue.delete()});
  });
}
exports.sendDueReminders=onSchedule({schedule:'every 5 minutes',timeZone:'Etc/UTC',maxInstances:1,timeoutSeconds:180},async()=>{
  const due=await db.collectionGroup('reminders').where('status','==','pending').where('dueAt','<=',Timestamp.now()).orderBy('dueAt').limit(100).get();
  for(let i=0;i<due.docs.length;i+=10){
    const results=await Promise.allSettled(due.docs.slice(i,i+10).map(doc=>processReminder(doc.ref)));
    for(const result of results) {
      if(result.status==='rejected') console.error('Reminder processing failed',result.reason?.code||'unknown');
    }
  }
});
