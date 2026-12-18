# Firestore schema and integration permissions

All user IDs are Firebase Auth UID strings. Document IDs should be generated
by Firestore except fixed IDs specified below. Store all date fields as Firebase
Timestamp (use serverTimestamp for createdAt on security-validated creates).
Costs are EGP and mileage is km. See firestore.rules for enforced permissions.

| Document path | Fields and types | Writer | Read / write policy |
|---|---|---|---|
| users/{uid} | name:string 2–80, email:string, role:owner/mechanic, requestedRole:owner/mechanic, createdAt:Timestamp, photoPath?:string | M1 auth/profile; administrator approves mechanic | Same UID reads; client creates owner role only, changes name/photo/requestedRole only |
| users/{uid}/vehicles/{id} | brand:string, model:string, year:int, mileage:number, photoPath?:string | M2 | Owner role and same UID only |
| users/{uid}/maintenance/{id} | vehicleId:string, serviceType:string, date:Timestamp, cost:number, mileage:number, nextService:string or agreed Timestamp, invoicePath?:string | M2 | Owner role and same UID only |
| users/{uid}/fuel_records/{id} | vehicleId:string, liters:number, price:number, date:Timestamp, odometer:number, fullTank:bool | M2 | Owner role and same UID only |
| users/{uid}/dashboard/summary | monthlyExpenses:number >=0 (M2), healthScore:number 0–100, nextService:string max 240 (M4) | M2/M4 separate merge writes | Owner role and same UID; only summary ID and declared fields |
| users/{uid}/reminders/{id} | vehicleId:string, title:string 1–80, body:string <=240, dueAt:Timestamp, mileageTarget?:number >=0, status:'pending', createdAt:Timestamp | M4; scheduled function handles status | Same owner reads/writes pending before claim; server fields protected |
| users/{uid}/devices/{token} | token:string (same as document ID), updatedAt:Timestamp | M1 NotificationService; function deletes expired registrations | Same UID only, do not log/redistribute tokens |
| mechanics/{uid} | displayName:string, specialty:string, city:string | Trusted administrator | Authenticated reads; no client writes |
| chats/{id} | ownerId:string, mechanicId:string, participants:list<string> (exact owner and approved mechanic), createdAt:Timestamp | M3 | Participant reads; owner creates only; immutable participants |
| chats/{id}/messages/{id} | senderId:string, text:string <=4000, imagePath:string (empty or own chat image), createdAt:Timestamp | M3 | Participant reads; sender creates; immutable messages |
| chats/{id}/messages/{id}/receipts/{uid} | readAt:Timestamp | M3 | Participant reads, current UID writes own receipt |
| calls | Not enabled: SDK and signaling fields not agreed | M3 + M1 | Default deny until approved contract and server authorization exist |

Expenses derive from maintenance and fuel records; the aggregate is
monthlyExpenses. Do not create a redundant expenses collection.

## Field ownership
Dashboard summary is a collaborative document, not a role-escalation field.
The client is authorized by UID, not by team member identity. Both modules are
part of the same app/account. Each uses merge writes and only its agreed fields.
Example: M2 writes monthlyExpenses, M4 writes healthScore and nextService.
Do not overwrite the entire document.

Reminder function-owned fields: attempts:int, claimId:string, leaseUntil:Timestamp,
processedAt:Timestamp, deliveredCount:int and status values pending/sent/failed/no_device.
The client cannot set delivery metadata; after the first claim create a
replacement reminder to reschedule rather than clearing server fields.
If dueAt is an estimated date based on mileage, Member 4 owns recalculation.

## File storage
| Path | Policy |
|---|---|
| users/{uid}/profile/avatar | Only that user |
| users/{uid}/vehicles/{vehicleId} | Only that user |
| users/{uid}/invoices/{maintenanceId} | Only that user |
| chats/{chatId}/{senderUid}/{safeFileId} | Chat participants read, sender writes/deletes |
Files must have expected image MIME metadata and size >0 and <=5 MiB; this is
not malware scanning. Save a storage object path, never a public download URL.
Use StorageService upload/read/delete methods. Chat membership is checked with
Firestore in Storage rules. Avoid tokenized download URLs for this private data.
