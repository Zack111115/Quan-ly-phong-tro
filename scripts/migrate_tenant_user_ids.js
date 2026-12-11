// Chạy một lần bằng Firebase Admin SDK từ máy quản trị đáng tin cậy.
// Không đưa service-account key lên GitHub hoặc vào Flutter app.
// Cài: npm install firebase-admin
// Chạy: node scripts/migrate_tenant_user_ids.js
const admin = require('firebase-admin');
const serviceAccount = require(process.env.GOOGLE_APPLICATION_CREDENTIALS);
admin.initializeApp({ credential: admin.credential.cert(serviceAccount) });
const db = admin.firestore();

async function main() {
  const tenantSnapshot = await db.collection('tenants').get();
  const userIdsByTenantId = new Map();
  for (const doc of tenantSnapshot.docs) {
    const uid = doc.get('userId');
    if (typeof uid !== 'string' || !uid.trim()) {
      userIdsByTenantId.set(doc.id, null);
      continue;
    }
    const userSnapshot = await db.collection('users').doc(uid.trim()).get();
    const user = userSnapshot.data();
    const tenantEmail = String(doc.get('email') || '').trim().toLowerCase();
    const userEmail = String(user?.email || '').trim().toLowerCase();
    const emailCompatible = !tenantEmail || !userEmail || tenantEmail === userEmail;
    const valid = userSnapshot.exists && user?.role === 'tenant' && user?.status === 'active'
      && emailCompatible;
    userIdsByTenantId.set(doc.id, valid ? uid.trim() : null);
    if (!valid) console.warn(`Skipped invalid tenant link: tenants/${doc.id}`);
  }

  for (const collectionName of ['contracts', 'invoices', 'payments']) {
    const snapshot = await db.collection(collectionName).get();
    let batch = db.batch();
    let count = 0;
    for (const doc of snapshot.docs) {
      const tenantIds = Array.isArray(doc.get('tenantIds')) ? doc.get('tenantIds') : [];
      const tenantUserIds = [...new Set(tenantIds.map(id => userIdsByTenantId.get(id)).filter(Boolean))];
      batch.update(doc.ref, { tenantUserIds });
      count++;
      if (count % 400 === 0) { await batch.commit(); batch = db.batch(); }
    }
    if (count % 400 !== 0) await batch.commit();
    console.log(`${collectionName}: migrated ${count} documents`);
  }
}
main().then(() => process.exit(0)).catch(error => { console.error(error); process.exit(1); });
