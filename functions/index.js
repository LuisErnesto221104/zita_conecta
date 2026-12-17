const { initializeApp } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");
const {
  onDocumentCreated,
  onDocumentUpdated,
} = require("firebase-functions/v2/firestore");
const logger = require("firebase-functions/logger");

initializeApp();

// Envía un aviso push a todos los dispositivos registrados de un usuario.
async function notifyUser(uid, { title, body, tag }, context) {
  const recordings = await getFirestore()
    .collection("pushTokens")
    .where("uid", "==", uid)
    .get();

  const tokens = [...new Set(
    recordings.docs
      .map((document) => document.data().token)
      .filter((token) => typeof token === "string" && token.length > 0),
  )];

  for (let offset = 0; offset < tokens.length; offset += 500) {
    const result = await getMessaging().sendEachForMulticast({
      tokens: tokens.slice(offset, offset + 500),
      notification: { title, body },
      android: {
        priority: "high",
        notification: { tag },
      },
    });

    if (result.failureCount > 0) {
      logger.warn("Algunos avisos push no pudieron entregarse.", {
        ...context,
        failureCount: result.failureCount,
      });
    }
  }
}

exports.notifyReportStatus = onDocumentUpdated(
  "reports/{reportId}",
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();

    if (!before || !after || before.status === after.status) return;
    if (typeof after.ownerId !== "string") return;

    await notifyUser(
      after.ownerId,
      {
        title: "ZitaConecta",
        body: "Hay una actualización en tus reportes. Abre Notificaciones.",
        tag: event.params.reportId,
      },
      { reportId: event.params.reportId },
    );
  },
);

// Avisa al dueño del reporte cuando el personal deja un comentario.
exports.notifyReportComment = onDocumentCreated(
  "reports/{reportId}/comments/{commentId}",
  async (event) => {
    const comment = event.data?.data();
    if (!comment) return;

    const report = await getFirestore()
      .collection("reports")
      .doc(event.params.reportId)
      .get();
    const ownerId = report.data()?.ownerId;

    if (typeof ownerId !== "string" || comment.authorId === ownerId) return;

    await notifyUser(
      ownerId,
      {
        title: "Nuevo comentario en tu reporte",
        body: `${report.data()?.folio ?? "Tu reporte"}: abre Comentarios ` +
          "de mis reportes para leerlo.",
        tag: `comment-${event.params.reportId}`,
      },
      { reportId: event.params.reportId, commentId: event.params.commentId },
    );
  },
);

exports.suggestReport = require("./report_assistant").suggestReport;
