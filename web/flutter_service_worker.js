// Service Worker for Family DOB & Special Dates Web Notifications
self.addEventListener('install', (event) => {
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(self.clients.claim());
});

// Handle scheduled background notifications
self.addEventListener('message', (event) => {
  if (event.data && event.data.type === 'SCHEDULE_NOTIFICATION') {
    const delay = event.data.delay || 10000;
    const title = event.data.title || '⏰ Reminder Alarm';
    const options = event.data.options || {
      body: 'Scheduled reminder triggered right on time!',
      icon: 'favicon.png',
      badge: 'favicon.png',
      vibrate: [200, 100, 200],
    };

    // Keep Service Worker alive until timer promise completes
    event.waitUntil(
      new Promise((resolve) => {
        setTimeout(async () => {
          try {
            await self.registration.showNotification(title, options);
          } catch (e) {
            console.error('SW showNotification error:', e);
          }

          try {
            const clients = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
            clients.forEach((client) => {
              client.postMessage({
                type: 'NOTIFICATION_TRIGGERED',
                title: title,
                body: options.body || '',
              });
            });
          } catch (_) {}

          resolve();
        }, delay);
      })
    );
  }
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  event.waitUntil(
    clients.matchAll({ type: 'window', includeUncontrolled: true }).then((clientList) => {
      for (const client of clientList) {
        if (client.url && 'focus' in client) {
          return client.focus();
        }
      }
      if (clients.openWindow) {
        return clients.openWindow('/');
      }
    })
  );
});
