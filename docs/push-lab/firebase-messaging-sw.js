
importScripts(
  "https://www.gstatic.com/firebasejs/12.0.0/firebase-app-compat.js",
  "https://www.gstatic.com/firebasejs/12.0.0/firebase-messaging-compat.js",
  "./firebase-config.js"
);

firebase.initializeApp(self.FIREBASE_CONFIG);

const messaging = firebase.messaging();

self.addEventListener("install", (event) => {
  event.waitUntil(self.skipWaiting());
});

self.addEventListener("activate", (event) => {
  event.waitUntil(self.clients.claim());
});

async function heartbeat() {
  const clients = await self.clients.matchAll({
    type: "window",
    includeUncontrolled: false
  });

  for (const client of clients) {
    client.postMessage({
      type: "HEARTBEAT",
      timestamp: Date.now()
    });
  }
}

setInterval(heartbeat, 10000);

self.addEventListener("message", (event) => {
  if (event.data?.type === "START_HEARTBEAT") {
    event.waitUntil(heartbeat());
  }
});

messaging.onBackgroundMessage(async (payload) => {
  console.log("Background push:", payload);

  // Notification-сообщения Firebase
  // отображает автоматически.
  // Для data-сообщений показываем сами.

  if (!payload.notification) {
    await self.registration.showNotification(
      payload.data?.title || "Push notification",
      {
        body: payload.data?.body || ""
      }
    );
  }

  await heartbeat();
});
