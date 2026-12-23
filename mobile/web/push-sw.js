// Shows alerts about bookings and orders. It does nothing else.
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (e) => e.waitUntil(self.clients.claim()));

self.addEventListener('push', (e) => {
  let m = {};
  try { m = e.data.json(); } catch (_) { /* Show the plain message below. */ }
  e.waitUntil(self.registration.showNotification(m.title || 'Namma Kumari', {
    body: m.body || '',
    icon: '/icons/Icon-192.png',
    data: { go: String(m.go || 'alerts') },
  }));
});

self.addEventListener('notificationclick', (e) => {
  e.notification.close();
  e.waitUntil(self.clients.openWindow('/?go=' + encodeURIComponent(e.notification.data.go)));
});
