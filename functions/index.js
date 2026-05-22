const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();

exports.sendPushOnNotificationCreate = functions.firestore
  .document("notificaciones/{id}")
  .onCreate(async (snap) => {
    const data = snap.data();

    const userId = data.userId;
    const rolDestino = data.rolDestino;
    const titulo = data.titulo;
    const mensaje = data.mensaje;

    let tokens = [];

    // 🔔 Notificación a usuario específico
    if (userId) {
      const userDoc = await admin.firestore()
        .collection("users")
        .doc(userId)
        .get();

      if (userDoc.exists && userDoc.data().fcmTokens) {
        // Cambié fcmToken → fcmTokens (array)
        const userTokens = userDoc.data().fcmTokens || [];
        tokens = tokens.concat(userTokens);
      }
    }

    // 🔔 Notificación a administradores
    if (rolDestino === "Administrador") {
      const admins = await admin.firestore()
        .collection("users")
        .where("rol", "==", "Administrador")
        .get();

      admins.forEach(doc => {
        const userTokens = doc.data().fcmTokens || [];
        tokens = tokens.concat(userTokens);
      });
    }

    // Eliminar duplicados
    tokens = [...new Set(tokens)];
    
    if (tokens.length === 0) {
      console.log("No hay tokens FCM para enviar notificación");
      return;
    }

    console.log(`Enviando notificación a ${tokens.length} dispositivos`);

    const payload = {
      notification: {
        title: titulo || "Nueva notificación",
        body: mensaje || "Tienes una nueva notificación",
      },
      data: data.data || {}, // Datos adicionales para la app
      android: {
        priority: "high",
        notification: {
          sound: "default",
          channelId: "default"
        }
      },
      apns: {
        payload: {
          aps: {
            sound: "default",
            badge: 1
          }
        }
      }
    };

    try {
      const response = await admin.messaging().sendEachForMulticast({
        tokens: tokens,
        ...payload,
      });
      
      console.log(`Notificación enviada: ${response.successCount} exitosas, ${response.failureCount} fallidas`);
      
      // Si algún token es inválido, removerlo de Firestore
      response.responses.forEach((resp, idx) => {
        if (resp.error) {
          console.error(`Error con token ${tokens[idx]}: ${resp.error.message}`);
          // Aquí podrías llamar a una función para remover token inválido
        }
      });
      
    } catch (error) {
      console.error("Error enviando notificación:", error);
    }
  });