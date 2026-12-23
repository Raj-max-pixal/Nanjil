// Browser alerts for the app. The browser asks for permission only after a tap.
(() => {
  const scope = '/alerts/';
  const able = 'serviceWorker' in navigator && 'PushManager' in window && 'Notification' in window;
  const apple = /iPhone|iPad|iPod/.test(navigator.userAgent) ||
    (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);

  const current = async () => {
    const reg = await navigator.serviceWorker.getRegistration(scope);
    return reg && reg.scope.endsWith(scope) ? reg.pushManager.getSubscription() : null;
  };
  const ready = async () => {
    const reg = await navigator.serviceWorker.register('/push-sw.js', { scope });
    const worker = reg.active || reg.waiting || reg.installing;
    if (worker.state !== 'activated') {
      await new Promise((done) => worker.addEventListener('statechange',
        () => worker.state === 'activated' && done()));
    }
    return reg;
  };
  const bytes = (text) => Uint8Array.from(
    atob(text.replace(/-/g, '+').replace(/_/g, '/')), (c) => c.charCodeAt(0));

  window.kumariPush = {
    // unsupported, install (iPhone, before Add to Home Screen), blocked, on or off
    async check() {
      if (!able) return apple ? 'install' : 'unsupported';
      if (Notification.permission === 'denied') return 'blocked';
      return Notification.permission === 'granted' && await current() ? 'on' : 'off';
    },
    // The subscription as JSON, or an empty string when permission was not given.
    async start(key) {
      if (await Notification.requestPermission() !== 'granted') return '';
      const reg = await ready();
      const old = await reg.pushManager.getSubscription();
      if (old) await old.unsubscribe();
      const sub = await reg.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: bytes(key) });
      return JSON.stringify(sub);
    },
    // The address that was switched off, or an empty string.
    async stop() {
      const sub = able ? await current() : null;
      if (!sub) return '';
      await sub.unsubscribe();
      return sub.endpoint;
    },
  };
})();
