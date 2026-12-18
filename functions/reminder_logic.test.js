'use strict';
const test=require('node:test');
const assert=require('node:assert/strict');
const {canClaim,resultStatus}=require('./reminder_logic');
const stamp=n=>({toMillis:()=>n});
test('only due pending reminders qualify',()=>{
  assert.equal(canClaim({status:'pending',dueAt:stamp(100)},100),true);
  assert.equal(canClaim({status:'sent',dueAt:stamp(100)},100),false);
  assert.equal(canClaim({status:'pending',dueAt:stamp(101)},100),false);
});
test('lease and retry bounds',()=>{
  assert.equal(canClaim({status:'pending',dueAt:stamp(1),leaseUntil:stamp(200)},100),false);
  assert.equal(canClaim({status:'pending',dueAt:stamp(1),leaseUntil:stamp(50)},100),true);
  assert.equal(canClaim({status:'pending',dueAt:stamp(1),attempts:4},100),false);
});
test('delivery result',()=>{
  assert.equal(resultStatus(1,true,1),'sent');
  assert.equal(resultStatus(0,true,1),'pending');
  assert.equal(resultStatus(0,true,4),'failed');
  assert.equal(resultStatus(0,false,1),'failed');
});
test('missing or malformed due time is not eligible',()=>{
  assert.equal(canClaim({status:'pending'},100),false);
  assert.equal(canClaim({status:'pending',dueAt:'yesterday'},100),false);
  assert.equal(canClaim({status:'pending',dueAt:stamp(1),attempts:-1},100),false);
});
test('expired lease is eligible, but an active lease is not',()=>{
  assert.equal(canClaim({status:'pending',dueAt:stamp(1),leaseUntil:stamp(100)},100),true);
  assert.equal(canClaim({status:'pending',dueAt:stamp(1),leaseUntil:stamp(101)},100),false);
});
