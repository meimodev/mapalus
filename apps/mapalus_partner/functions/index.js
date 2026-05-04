const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();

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
        console.log("[sendPushNotification] resolved destination as topic:", req.data.destination);
    }

    const payload = {
        notification: {
            title: req.data.title,
            body: req.data.body,
        },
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