'use strict';
// Stand-in for @signalapp/ringrtc's native module (dist/ringrtc/Native.js loads
// build/<platform>/libringrtc-<arch>.node, a binary of Signal's WebRTC fork that this
// distribution cannot build). Installed over that file by the signal-desktop recipe
// (see its header). Calling is not available: nothing here ever places or answers a call.
//
// - The call manager's setup and bookkeeping functions do nothing, so the application starts
//   and its calling service initialises.
// - Anything that would start or join a call throws a clear error.
// - cm_getAudioInputs/Outputs report no devices.
// - Incoming offers (cm_receivedOffer ...) are dropped: the caller's phone keeps ringing and
//   gets no answer.
// - callIdFromEra is the real function (RingId::from_era_id in RingRTC's Rust).
// - CallLinkRootKey_* (call links) throw: RingRTC's key formats are not reimplemented.

const crypto = require('node:crypto');

const UNAVAILABLE =
  'Calling is not available in this build of Signal Desktop (RingRTC is not built for this system)';

const refuse = name =>
  function refused() {
    throw new Error(`${UNAVAILABLE}: ${name}`);
  };

const THROWING = new Set([
  'cm_createOutgoingCall',
  'cm_createGroupCallClient',
  'cm_createCallLinkCallClient',
  'cm_createCallLink',
  'cm_readCallLink',
  'cm_updateCallLink',
  'cm_deleteCallLink',
  'cm_accept',
  'cm_connect',
  'cm_join',
  'CallLinkRootKey_parse',
  'CallLinkRootKey_validate',
  'CallLinkRootKey_generate',
  'CallLinkRootKey_generateAdminPasskey',
  'CallLinkRootKey_deriveRoomId',
  'CallLinkRootKey_toFormattedString',
  'CallLinkRootKey_toRedactedString',
]);

// RingRTC: group_call::RingId::from_era_id, as the u64 the JavaScript expects
function callIdFromEra(era) {
  if (era.length === 16 && /^[0-9a-fA-F]{16}$/.test(era)) {
    const i = BigInt(`0x${era}`);
    return i === 0n ? BigInt.asUintN(64, -1n) : i;
  }
  const digest = crypto.createHash('sha256').update(era, 'utf8').digest();
  return digest.readBigUInt64LE(0);
}

const fixed = {
  callEndpointPropertyKey: 'ringrtcCallEndpoint',
  createCallEndpoint: () => ({}),
  callIdFromEra,
  cm_getAudioInputs: () => [],
  cm_getAudioOutputs: () => [],
};

const native = new Proxy(fixed, {
  get(target, name) {
    if (typeof name !== 'string') {
      return undefined;
    }
    if (Object.hasOwn(target, name)) {
      return target[name];
    }
    // not cached in `target`: a Proxy `get` for an unknown name must stay stable per name
    const fn = THROWING.has(name) ? refuse(name) : function noop() {};
    target[name] = fn;
    return fn;
  },
});

module.exports = { __esModule: true, default: native };
