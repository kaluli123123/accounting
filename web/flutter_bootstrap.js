{{flutter_js}}
{{flutter_build_config}}

const serviceWorkerReadyTimeout = 5000;

async function startAccounting() {
  if ('serviceWorker' in navigator) {
    try {
      await navigator.serviceWorker.register('service_worker.js');
      await Promise.race([
        navigator.serviceWorker.ready,
        new Promise((_, reject) => {
          setTimeout(
            () => reject(new Error('Service worker activation timed out')),
            serviceWorkerReadyTimeout,
          );
        }),
      ]);
    } catch (error) {
      console.warn('Offline app shell is unavailable:', error);
    }
  }

  await _flutter.loader.load({
    config: {
      canvasKitBaseUrl: 'canvaskit/',
    },
  });
}

startAccounting();
