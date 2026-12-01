{{flutter_js}}
{{flutter_build_config}}

// Custom bootstrap (decision D38). It differs from the default one in two
// ways:
//  - it does not pass `serviceWorkerSettings`, so Flutter does not register
//    its own `flutter_service_worker.js`, which only unregisters whatever
//    worker controls the page, ours included;
//  - it registers the app service worker, which keeps the app and the
//    images already seen for offline use.
_flutter.loader.load();

(function registerServiceWorker() {
  if (!('serviceWorker' in navigator)) return;

  // `flutter run` serves a debug build: caching it would only get in the
  // way of development.
  const builds = (_flutter.buildConfig && _flutter.buildConfig.builds) || [];
  if (builds.some((build) => build.compileTarget === 'dartdevc')) return;

  // A page that starts without a worker (first visit), or under a worker
  // that is replaced while it loads (new worker version, which drops the old
  // caches), makes requests the current worker never sees. Send it what was
  // loaded so far and let it store what it is missing.
  let needsWarm = navigator.serviceWorker.controller === null;
  navigator.serviceWorker.addEventListener('controllerchange', function () {
    needsWarm = true;
    warm();
  });
  function warm() {
    if (!needsWarm) return;
    navigator.serviceWorker.ready.then(function (registration) {
      if (!registration.active) return;
      const urls = performance
        .getEntriesByType('resource')
        .map(function (entry) { return entry.name; });
      urls.push(location.href);
      registration.active.postMessage({ type: 'warm', urls: urls });
    });
  }

  function register() {
    navigator.serviceWorker
      .register('pokedex_sw.js')
      .then(warm)
      .catch(function (error) {
        console.warn('Service worker registration failed:', error);
      });
  }
  // After `load`, so the registration does not compete with the app start.
  if (document.readyState === 'complete') {
    register();
  } else {
    window.addEventListener('load', register, { once: true });
  }
  // Again once the app draws: by then the engine and the fonts are loaded.
  window.addEventListener('flutter-first-frame', warm, { once: true });
})();
