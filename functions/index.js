const crypto = require("crypto");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();

function normalizeDoi(raw) {
  if (!raw) return null;
  return raw
    .trim()
    .toLowerCase()
    .replace(/^https?:\/\/(dx\.)?doi\.org\//, "")
    .replace(/^doi:\s*/, "");
}

function stableId(work) {
  const doi = normalizeDoi(work.doi);
  if (doi) {
    return "doi_" + crypto.createHash("sha1").update(doi).digest("hex").slice(0, 16);
  }
  return "ext_" + crypto.createHash("sha1").update(work.id || work.title || "").digest("hex").slice(0, 16);
}

/**
 * Scheduled daily sync of new agricultural genomics publications from OpenAlex
 * into Firestore `publications` with deterministic DOI deduplication,
 * then dispatches deduplicated alerts to matching users.
 */
exports.dailyPublicationSync = onSchedule("0 6 * * *", async () => {
  const query = encodeURIComponent("Oryza sativa OR genomic selection OR QTL mapping");
  const url = `https://api.openalex.org/works?search=${query}&sort=publication_date:desc&per-page=25&mailto=support@agriresearcher.app`;
  const res = await fetch(url);
  if (!res.ok) {
    console.error("OpenAlex sync failed:", res.status);
    return;
  }
  const data = await res.json();
  const batch = db.batch();
  const newPapers = [];

  for (const w of data.results || []) {
    const id = stableId(w);
    const ref = db.collection("publications").doc(id);
    const doc = {
      id,
      title: w.display_name || "",
      doi: normalizeDoi(w.doi),
      journal: w.primary_location?.source?.display_name || "OpenAlex",
      publishedDate: w.publication_date || null,
      citationCount: w.cited_by_count || 0,
      isOpenAccess: Boolean(w.open_access?.is_oa),
      source: "OpenAlex",
      syncedAt: admin.firestore.FieldValue.serverTimestamp(),
    };
    batch.set(ref, doc, { merge: true });
    newPapers.push(doc);
  }
  await batch.commit();

  // Match against active daily alerts and write deduplicated notifications
  const alertsSnap = await db
    .collection("alerts")
    .where("enabled", "==", true)
    .where("frequency", "==", "daily")
    .get();

  for (const alertDoc of alertsSnap.docs) {
    const alert = alertDoc.data();
    const term = (alert.query || "").toLowerCase();
    if (!term) continue;
    const match = newPapers.find((p) => (p.title || "").toLowerCase().includes(term));
    if (!match) continue;

    const notifId = `notif_${alertDoc.id}_${match.id}`;
    const notifRef = db.collection("notifications").doc(notifId);
    const existing = await notifRef.get();
    if (existing.exists) continue;

    await notifRef.set({
      userId: alert.userId,
      title: `New paper for "${alert.query}"`,
      body: `${match.title} (${match.journal})`,
      publicationId: match.id,
      isRead: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }
});
