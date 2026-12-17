const { initializeApp } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");
const { onDocumentUpdated } = require("firebase-functions/v2/firestore");
const logger = require("firebase-functions/logger");

initializeApp();

exports.notifyReportStatus = onDocumentUpdated(
  "reports/{reportId}",
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();

    if (!before || !after || before.status === after.status) return;
    if (typeof after.ownerId !== "string") return;

    const recordings = await getFirestore()
      .collection("pushTokens")
      .where("uid", "==", after.ownerId)
      .get();

    const tokens = [...new Set(
      recordings.docs
        .map((document) => document.data().token)
        .filter((token) => typeof token === "string" && token.length > 0),
    )];

    for (let offset = 0; offset < tokens.length; offset += 500) {
      const result = await getMessaging().sendEachForMulticast({
        tokens: tokens.slice(offset, offset + 500),
        notification: {
          title: "ZitaConecta",
          body: "Hay una actualización en tus reportes. Abre Notificaciones.",
        },
        android: {
          priority: "high",
          notification: { tag: event.params.reportId },
        },
      });

      if (result.failureCount > 0) {
        logger.warn("Algunos avisos push no pudieron entregarse.", {
          reportId: event.params.reportId,
          failureCount: result.failureCount,
        });
      }
    }
  },
);
exports.suggestReport = require("./report_assistant").suggestReport;
