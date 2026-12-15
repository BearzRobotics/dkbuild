'use strict';
// Entry point of Signal Desktop on the system Electron (the package.json "main" of this
// installation; upstream's is bundles/main.js).
//
// Upstream's code takes `app.isPackaged` to mean "an installed release build": it then uses the
// production configuration (config/production.json and local-production.json) instead of
// NODE_ENV's, the packaged locale files, and the release behaviour of the updater and the
// polkit checks. Electron computes isPackaged from the executable's name ("electron" is not
// packaged), and this application runs under the system /usr/bin/electron, so the answer is
// fixed here before any application code reads it. The updater stays off through the
// configuration (updatesEnabled false in config/local-production.json), as this package is
// updated by the package manager.
const { app } = require('electron');

Object.defineProperty(app, 'isPackaged', {
  configurable: true,
  enumerable: true,
  get() {
    return true;
  },
});
if (app.isPackaged !== true) {
  throw new Error('fenriros-main: app.isPackaged could not be set');
}

require('./bundles/main.js');
