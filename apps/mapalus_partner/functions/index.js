const functions = require("firebase-functions");
const {onSchedule} = require("firebase-functions/v2/scheduler");
const {onDocumentUpdated} = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");

admin.initializeApp();

// FCM topic every approved kurir subscribes to. Pool-entry broadcasts target
// all approved kurir for now; geo-scoping is later scope (CONTEXT.md
// "Notifikasi kurir").
const KURIR_TOPIC = "kurir";

exports.sendPushNotification = functions.https.onCall(async (req) => {
  console.log("[sendPushNotification] received request:", {
    title: req.data.title,
    body: req.data.body,
    destinationLength: req.data.destination?.length,
  });

  let destination = {topic: req.data.destination};
  if (req.data.destination && req.data.destination.length > 40) {
    destination = {token: req.data.destination};
    console.log("[sendPushNotification] resolved destination as token");
  } else {
    console.log(
        "[sendPushNotification] resolved destination as topic:",
        req.data.destination,
    );
  }

  // Forward any extra keys (e.g. order_id, type) as the FCM data payload so
  // the receiving app can deep-link on tap. FCM data values must be strings.
  const reserved = ["title", "body", "destination"];
  const data = {};
  for (const [key, value] of Object.entries(req.data)) {
    if (reserved.includes(key)) continue;
    if (value !== undefined && value !== null) data[key] = String(value);
  }

  const payload = {
    notification: {
      title: req.data.title,
      body: req.data.body,
    },
    ...(Object.keys(data).length > 0 ? {data} : {}),
  };

  try {
    console.log("[sendPushNotification] sending via FCM...");
    const response = await admin.messaging().send({...payload, ...destination});
    console.log("[sendPushNotification] sent successfully:", response);

    return {
      success: true,
      response: response,
      errorMessage: null,
      destination,
    };
  } catch (error) {
    console.error("[sendPushNotification] send failed:", error.message);
    console.error("[sendPushNotification] error details:", error);

    return {
      success: false,
      response: null,
      message: error.message,
      destination,
    };
  }
});

// 24h auto-finish backstop (ADR-0005): consumers finish a delivered order by
// rating it. This settles orders they never rate so they don't sit permanently
// in DELIVERED (which would otherwise be invisible/stuck on the partner side).
// Rating stays open after auto-finish — we do NOT write `rating` here.
exports.autoFinishDeliveredOrders = onSchedule("every 60 minutes", async () => {
  const db = admin.firestore();
  const FieldValue = admin.firestore.FieldValue;
  const Timestamp = admin.firestore.Timestamp;

  const cutoff = Timestamp.fromMillis(Date.now() - 24 * 60 * 60 * 1000);

  const snapshot = await db
      .collection("orders")
      .where("status", "==", "DELIVERED")
      .where("delivered_at", "<", cutoff)
      .limit(100)
      .get();

  if (snapshot.empty) {
    console.log("[autoFinishDeliveredOrders] nothing to finish");
    return;
  }

  const batch = db.batch();
  for (const doc of snapshot.docs) {
    batch.update(doc.ref, {
      status: "FINISHED",
      finished_at: FieldValue.serverTimestamp(),
      last_update: FieldValue.serverTimestamp(),
    });
  }
  await batch.commit();
  console.log(`[autoFinishDeliveredOrders] finished ${snapshot.size} order(s)`);

  // Notify each consumer to rate. Per-order try/catch so one bad token never
  // blocks the rest.
  for (const doc of snapshot.docs) {
    const token = doc.get("order_by")?.fcm_token;
    if (!token) continue;
    try {
      await admin.messaging().send({
        token,
        notification: {
          title: "Pesanan selesai",
          body: "Pesanan selesai — beri penilaianmu",
        },
        data: {order_id: doc.id, type: "order_finished"},
      });
    } catch (error) {
      console.error(
          `[autoFinishDeliveredOrders] notify failed for ${doc.id}:`,
          error.message,
      );
    }
  }
});

// ── Driver-fulfilled delivery (CONTEXT.md "Pengantaran lewat kurir") ──────

// Auto-release backstop: a needs-driver order CLAIMED but idle (no pickup) too
// long is returned to the pool, mirroring the auto-finish pattern. Bounded to
// CLAIMED only — IN_TRANSIT is a point of no return.
exports.autoReleaseStaleClaims = onSchedule("every 15 minutes", async () => {
  const db = admin.firestore();
  const FieldValue = admin.firestore.FieldValue;
  const Timestamp = admin.firestore.Timestamp;

  const cutoff = Timestamp.fromMillis(Date.now() - 20 * 60 * 1000);

  const snapshot = await db
      .collection("orders")
      .where("status", "==", "CLAIMED")
      .where("claimed_at", "<", cutoff)
      .limit(100)
      .get();

  if (snapshot.empty) {
    console.log("[autoReleaseStaleClaims] nothing to release");
    return;
  }

  const batch = db.batch();
  for (const doc of snapshot.docs) {
    batch.update(doc.ref, {
      status: "ACCEPTED",
      driver_id: "",
      driver_name: "",
      driver_phone: "",
      claimed_at: FieldValue.delete(),
      last_update: FieldValue.serverTimestamp(),
    });
  }
  await batch.commit();
  console.log(`[autoReleaseStaleClaims] released ${snapshot.size} order(s)`);
});

// Best-effort push to one token; never throws.
const notifyToken = async (token, title, body, data) => {
  if (!token) return;
  try {
    await admin.messaging().send({token, notification: {title, body}, data});
  } catch (error) {
    console.error("[notify] failed:", error.message);
  }
};

const lookupMerchantToken = async (partnerId) => {
  if (!partnerId) return null;
  const snap = await admin.firestore()
      .collection("partners").doc(partnerId).get();
  return snap.get("fcm_token") || null;
};

// Event-driven push on order status changes for driver-fulfilled orders.
exports.notifyOrderStatusChange = onDocumentUpdated(
    "orders/{orderId}",
    async (event) => {
      const before = event.data.before.data();
      const after = event.data.after.data();
      if (!before || !after) return;
      if (before.status === after.status) return;

      const orderId = event.params.orderId;
      const consumerToken = after.order_by?.fcm_token;
      const data = {order_id: orderId, type: "order_status"};

      // Pool entry: an order becomes claimable. Broadcast to approved kurir.
      const becamePoolable =
        after.status === "ACCEPTED" &&
        after.fulfillment === "NEEDS_DRIVER" &&
        !after.driver_id;
      if (becamePoolable) {
        try {
          await admin.messaging().send({
            topic: KURIR_TOPIC,
            notification: {
              title: "Pesanan baru",
              body: "Ada pesanan yang butuh kurir.",
            },
            data,
          });
        } catch (error) {
          console.error(
              "[notifyOrderStatusChange] topic send failed:",
              error.message,
          );
        }
        return;
      }

      switch (after.status) {
        case "CLAIMED": {
          const merchantToken = await lookupMerchantToken(after.partner_id);
          await notifyToken(merchantToken, "Kurir ditugaskan",
              "Seorang kurir akan menjemput pesanan.", data);
          await notifyToken(consumerToken, "Kurir ditugaskan",
              "Kurir akan menjemput pesananmu.", data);
          break;
        }
        case "IN_TRANSIT":
          await notifyToken(consumerToken, "Kurir dalam perjalanan",
              "Kurir sedang mengantar pesananmu.", data);
          break;
        case "DELIVERED": {
          const merchantToken = await lookupMerchantToken(after.partner_id);
          await notifyToken(merchantToken, "Pesanan diantar",
              "Kurir telah mengantar pesanan.", data);
          await notifyToken(consumerToken, "Pesanan diantar",
              "Pesananmu telah diantar — beri penilaianmu.", data);
          break;
        }
        default:
          break;
      }
    },
);
