// Thin browser-side wrapper around navigator.credentials.
// Input and output use JSON strings so dart:js_interop can stay simple.
// Wire format matches Spring Security 7's PublicKeyCredentialCreationOptions /
// PublicKeyCredentialRequestOptions serialization (base64url for all
// BufferSource fields, no padding).
(function () {
  let sessionPrivateKey = null;

  // Helper to concatenate Uint8Arrays
  function concat(...arrays) {
    let totalLength = 0;
    for (const arr of arrays) totalLength += arr.length;
    const result = new Uint8Array(totalLength);
    let offset = 0;
    for (const arr of arrays) {
      result.set(arr, offset);
      offset += arr.length;
    }
    return result;
  }

  // ASN.1 DER length helper
  function derLength(len) {
    if (len < 128) return [len];
    const bytes = [];
    let temp = len;
    while (temp > 0) {
      bytes.unshift(temp & 0xFF);
      temp >>= 8;
    }
    return [0x80 | bytes.length, ...bytes];
  }

  // ASN.1 DER TLV helper
  function tlv(type, content) {
    const bytes = new Uint8Array(content);
    const lenBytes = derLength(bytes.length);
    const res = new Uint8Array(1 + lenBytes.length + bytes.length);
    res[0] = type;
    res.set(lenBytes, 1);
    res.set(bytes, 1 + lenBytes.length);
    return res;
  }

  // Encode Common Name (CN) into ASN.1 DER Subject Sequence
  function encodeCN(cn) {
    const cnBytes = new TextEncoder().encode(cn);
    const cnSeq = tlv(0x30, concat(
      new Uint8Array([0x06, 0x03, 0x55, 0x04, 0x03]), // Common Name OID
      tlv(0x0c, cnBytes) // UTF8String
    ));
    const cnSet = tlv(0x31, cnSeq);
    const subjectSeq = tlv(0x30, cnSet);
    return subjectSeq;
  }

  // Convert raw 64-byte signature to DER Sequence with low-S normalization
  function rawSignatureToDer(rawSig) {
    const r = new Uint8Array(rawSig.slice(0, 32));
    let s = new Uint8Array(rawSig.slice(32, 64));

    // secp256r1 curve order N
    const N = BigInt("0xFFFFFFFF00000000FFFFFFFFFFFFFFFFBCE6FAADA7179E84F3B9CAC2FC632551");
    const halfN = N / 2n;

    // Convert s to BigInt to check if it is low-S
    const sHex = bufToHex(s);
    let sVal = BigInt("0x" + sHex);

    if (sVal > halfN) {
      sVal = N - sVal;
      // Convert sVal back to 32-byte big-endian Uint8Array
      let newSHex = sVal.toString(16);
      if (newSHex.length % 2 !== 0) newSHex = '0' + newSHex;
      const newS = new Uint8Array(32);
      const sBuf = new Uint8Array(newSHex.match(/.{1,2}/g).map(byte => parseInt(byte, 16)));
      newS.set(sBuf, 32 - sBuf.length);
      s = newS;
    }

    function encodeInteger(bytes) {
      let start = 0;
      while (start < bytes.length - 1 && bytes[start] === 0) {
        start++;
      }
      let content = bytes.slice(start);
      if ((content[0] & 0x80) !== 0) {
        const padded = new Uint8Array(content.length + 1);
        padded.set(content, 1);
        content = padded;
      }
      return tlv(0x02, content);
    }

    const rDer = encodeInteger(r);
    const sDer = encodeInteger(s);
    return tlv(0x30, concat(rDer, sDer));
  }

  function arrayBufferToBase64(buffer) {
    var binary = '';
    var bytes = new Uint8Array(buffer);
    var len = bytes.byteLength;
    for (var i = 0; i < len; i++) {
      binary += String.fromCharCode(bytes[i]);
    }
    return btoa(binary);
  }

  function toPem(label, derBytes) {
    const b64 = arrayBufferToBase64(derBytes);
    const lines = [];
    for (let i = 0; i < b64.length; i += 64) {
      lines.push(b64.slice(i, i + 64));
    }
    return `-----BEGIN ${label}-----\n${lines.join('\n')}\n-----END ${label}-----`;
  }

  function bufToHex(buffer) {
    return Array.prototype.map.call(new Uint8Array(buffer), x => ('00' + x.toString(16)).slice(-2)).join('');
  }

  function hexToBuf(hexString) {
    return new Uint8Array(hexString.match(/.{1,2}/g).map(byte => parseInt(byte, 16))).buffer;
  }

  function b64uToBuf(s) {
    if (s == null) return null;
    const padded = s + '='.repeat((4 - (s.length % 4)) % 4);
    const b64 = padded.replace(/-/g, '+').replace(/_/g, '/');
    const bin = atob(b64);
    const buf = new Uint8Array(bin.length);
    for (let i = 0; i < bin.length; i++) buf[i] = bin.charCodeAt(i);
    return buf.buffer;
  }

  function bufToB64u(b) {
    if (b == null) return null;
    const bytes = new Uint8Array(b);
    let bin = '';
    for (let i = 0; i < bytes.length; i++) bin += String.fromCharCode(bytes[i]);
    return btoa(bin).replace(/\+/g, '-').replace(/\//g, '_').replace(/=/g, '');
  }

  function decodeCreationOptions(opts) {
    opts.challenge = b64uToBuf(opts.challenge);
    if (opts.user && opts.user.id) opts.user.id = b64uToBuf(opts.user.id);
    if (Array.isArray(opts.excludeCredentials)) {
      opts.excludeCredentials = opts.excludeCredentials.map(function (c) {
        return Object.assign({}, c, { id: b64uToBuf(c.id) });
      });
    }
    return opts;
  }

  function decodeRequestOptions(opts) {
    opts.challenge = b64uToBuf(opts.challenge);
    if (Array.isArray(opts.allowCredentials)) {
      opts.allowCredentials = opts.allowCredentials.map(function (c) {
        return Object.assign({}, c, { id: b64uToBuf(c.id) });
      });
    }
    return opts;
  }

  function encodeRegistrationResponse(cred) {
    var transports = [];
    if (cred.response && typeof cred.response.getTransports === 'function') {
      try { transports = cred.response.getTransports() || []; } catch (e) { transports = []; }
    }
    return {
      id: cred.id,
      rawId: bufToB64u(cred.rawId),
      type: cred.type,
      authenticatorAttachment: cred.authenticatorAttachment || null,
      clientExtensionResults: typeof cred.getClientExtensionResults === 'function' ? cred.getClientExtensionResults() : {},
      response: {
        clientDataJSON: bufToB64u(cred.response.clientDataJSON),
        attestationObject: bufToB64u(cred.response.attestationObject),
        transports: transports,
      },
    };
  }

  function encodeAssertionResponse(cred) {
    return {
      id: cred.id,
      rawId: bufToB64u(cred.rawId),
      type: cred.type,
      authenticatorAttachment: cred.authenticatorAttachment || null,
      clientExtensionResults: typeof cred.getClientExtensionResults === 'function' ? cred.getClientExtensionResults() : {},
      response: {
        clientDataJSON: bufToB64u(cred.response.clientDataJSON),
        authenticatorData: bufToB64u(cred.response.authenticatorData),
        signature: bufToB64u(cred.response.signature),
        userHandle: cred.response.userHandle ? bufToB64u(cred.response.userHandle) : null,
      },
    };
  }

  window.siakadWebAuthn = {
    isSupported: function () {
      return !!(window.PublicKeyCredential && navigator.credentials && typeof navigator.credentials.create === 'function');
    },
    create: async function (optionsJsonString) {
      try {
        const publicKey = decodeCreationOptions(JSON.parse(optionsJsonString));
        if (!publicKey.extensions) {
          publicKey.extensions = {};
        }
        publicKey.extensions.prf = {};
        console.log("WebAuthn Create options:", publicKey);
        const cred = await navigator.credentials.create({ publicKey: publicKey });
        if (!cred) return JSON.stringify({ ok: false, errorName: 'NoCredential', errorMessage: 'navigator.credentials.create returned null' });
        const extResults = cred.getClientExtensionResults();
        console.log("WebAuthn Create extension results:", extResults);
        return JSON.stringify({ ok: true, credential: encodeRegistrationResponse(cred) });
      } catch (e) {
        console.error("WebAuthn Create failed:", e);
        return JSON.stringify({ ok: false, errorName: (e && e.name) || 'Error', errorMessage: (e && e.message) || String(e) });
      }
    },
    get: async function (optionsJsonString) {
      try {
        const publicKey = decodeRequestOptions(JSON.parse(optionsJsonString));
        const cred = await navigator.credentials.get({ publicKey: publicKey });
        if (!cred) return JSON.stringify({ ok: false, errorName: 'NoCredential', errorMessage: 'navigator.credentials.get returned null' });
        return JSON.stringify({ ok: true, credential: encodeAssertionResponse(cred) });
      } catch (e) {
        return JSON.stringify({ ok: false, errorName: (e && e.name) || 'Error', errorMessage: (e && e.message) || String(e) });
      }
    },
    generateEnrollmentKeysAndCsr: async function (commonName) {
      try {
        const keyPair = await window.crypto.subtle.generateKey(
          { name: "ECDSA", namedCurve: "P-256" },
          true,
          ["sign", "verify"]
        );

        const spkiBuf = await window.crypto.subtle.exportKey("spki", keyPair.publicKey);
        const spkiBytes = new Uint8Array(spkiBuf);

        // Construct CertificationRequestInfo (cri)
        const cri = tlv(0x30, concat(
          new Uint8Array([0x02, 0x01, 0x00]), // version 0
          encodeCN(commonName),
          spkiBytes,
          new Uint8Array([0xA0, 0x00]) // attributes (empty set)
        ));

        // Sign the cri
        const sigBuf = await window.crypto.subtle.sign(
          { name: "ECDSA", hash: { name: "SHA-256" } },
          keyPair.privateKey,
          cri
        );
        const sigDer = rawSignatureToDer(new Uint8Array(sigBuf));

        // Construct final CSR DER
        const csrDer = tlv(0x30, concat(
          cri,
          tlv(0x30, new Uint8Array([0x06, 0x08, 0x2A, 0x86, 0x48, 0xCE, 0x3D, 0x04, 0x03, 0x02])), // sig OID ecdsa-with-SHA256
          tlv(0x03, concat(new Uint8Array([0x00]), sigDer)) // signature bit string
        ));

        const csrPem = toPem("CERTIFICATE REQUEST", csrDer);
        const pubKeyPem = toPem("PUBLIC KEY", spkiBytes);

        // Export private key in pkcs8 format
        const pkcs8Buf = await window.crypto.subtle.exportKey("pkcs8", keyPair.privateKey);
        const pkcs8Bytes = new Uint8Array(pkcs8Buf);
        const privKeyPem = toPem("PRIVATE KEY", pkcs8Bytes);

        // Call the debug helper if available
        /*
        if (window.siakadWebAuthnDebug && typeof window.siakadWebAuthnDebug.saveEnrollmentKeys === 'function') {
          await window.siakadWebAuthnDebug.saveEnrollmentKeys(commonName, privKeyPem, pubKeyPem, csrPem);
        }
        */

        // Generate random 32-byte DEK
        const dekBytes = window.crypto.getRandomValues(new Uint8Array(32));

        // Encrypt private key using DEK with AES-GCM
        const pkeyIv = window.crypto.getRandomValues(new Uint8Array(12));
        const aesKey = await window.crypto.subtle.importKey(
          "raw", dekBytes, { name: "AES-GCM" }, false, ["encrypt"]
        );
        const cipherBuf = await window.crypto.subtle.encrypt(
          { name: "AES-GCM", iv: pkeyIv, tagLength: 128 },
          aesKey,
          pkcs8Bytes
        );
        const cipherBytes = new Uint8Array(cipherBuf);
        const tagLength = 16;
        const ciphertextBytes = cipherBytes.slice(0, cipherBytes.length - tagLength);
        const tagBytes = cipherBytes.slice(cipherBytes.length - tagLength);

        return JSON.stringify({
          ok: true,
          publicKeyPem: pubKeyPem,
          certificateSigningRequest: csrPem,
          encryptedPrivateKey: {
            ciphertext: arrayBufferToBase64(ciphertextBytes),
            iv: arrayBufferToBase64(pkeyIv),
            tag: arrayBufferToBase64(tagBytes)
          },
          dekHex: bufToHex(dekBytes)
        });
      } catch (e) {
        return JSON.stringify({ ok: false, errorName: (e && e.name) || 'Error', errorMessage: (e && e.message) || String(e) });
      }
    },
    derivePrfKeyAndEncryptDek: async function (paramsJsonString) {
      try {
        const params = JSON.parse(paramsJsonString);
        const authOptions = decodeRequestOptions(params.authOptions);
        const dekBytes = new Uint8Array(hexToBuf(params.dekHex));

        // Inject the prf extension evaluated with a static salt
        const prfSalt = new TextEncoder().encode("fabric-enrollment-salt-evaluation-key");
        const hashBuf = await window.crypto.subtle.digest("SHA-256", prfSalt);
        const prfOptions = Object.assign({}, authOptions, {
          extensions: {
            prf: {
              eval: {
                first: hashBuf
              }
            }
          }
        });
        console.log("WebAuthn Get (PRF) options:", prfOptions);

        // Prompt the user to authenticate with their passkey to derive the PRF key
        const cred = await navigator.credentials.get({ publicKey: prfOptions });
        if (!cred) {
          console.error("WebAuthn Get (PRF) returned null credential");
          return JSON.stringify({ ok: false, errorName: "NoCredential", errorMessage: "WebAuthn credentials authentication returned null" });
        }

        const extResults = cred.getClientExtensionResults();
        console.log("WebAuthn Get (PRF) extension results:", extResults);
        if (!extResults || !extResults.prf || !extResults.prf.results || !extResults.prf.results.first) {
          console.error("WebAuthn Get (PRF) extension results are missing PRF first results", extResults);
          return JSON.stringify({ ok: false, errorName: "PrfUnsupported", errorMessage: "WebAuthn PRF extension results not returned by authenticator" });
        }

        const prfKeySeed = new Uint8Array(extResults.prf.results.first);

        // Derive KEK using HKDF-SHA256
        const seedKey = await window.crypto.subtle.importKey(
          "raw", prfKeySeed, { name: "HKDF" }, false, ["deriveKey"]
        );
        const kek = await window.crypto.subtle.deriveKey(
          {
            name: "HKDF",
            hash: "SHA-256",
            salt: new Uint8Array(32), // empty salt
            info: new TextEncoder().encode("fabric-dek-encryption")
          },
          seedKey,
          { name: "AES-GCM", length: 256 },
          false,
          ["encrypt"]
        );

        // Encrypt DEK with KEK using AES-GCM
        const dekIv = window.crypto.getRandomValues(new Uint8Array(12));
        const encDekBuf = await window.crypto.subtle.encrypt(
          { name: "AES-GCM", iv: dekIv, tagLength: 128 },
          kek,
          dekBytes
        );
        const encDekBytes = new Uint8Array(encDekBuf);
        const tagLength = 16;
        const dekCiphertextBytes = encDekBytes.slice(0, encDekBytes.length - tagLength);
        const dekTagBytes = encDekBytes.slice(encDekBytes.length - tagLength);

        return JSON.stringify({
          ok: true,
          encryptedDek: {
            ciphertext: arrayBufferToBase64(dekCiphertextBytes),
            iv: arrayBufferToBase64(dekIv),
            tag: arrayBufferToBase64(dekTagBytes)
          },
          credentialId: cred.id
        });
      } catch (e) {
        console.error("WebAuthn Get (PRF) failed:", e);
        return JSON.stringify({ ok: false, errorName: (e && e.name) || 'Error', errorMessage: (e && e.message) || String(e) });
      }
    },
    decryptPrivateKey: async function (paramsJsonString) {
      try {
        const params = JSON.parse(paramsJsonString);
        const authOptions = decodeRequestOptions(params.authOptions);
        const encryptedPrivateKey = params.encryptedPrivateKey;
        const encryptedDek = params.encryptedDek;
        const webauthnCredentialId = params.webauthnCredentialId;
        const enrollmentId = params.enrollmentId;

        // Force credential ID limit
        authOptions.allowCredentials = [{
          type: 'public-key',
          id: b64uToBuf(webauthnCredentialId)
        }];

        // Inject PRF extension
        const prfSalt = new TextEncoder().encode("fabric-enrollment-salt-evaluation-key");
        const hashBuf = await window.crypto.subtle.digest("SHA-256", prfSalt);
        authOptions.extensions = {
          prf: {
            eval: {
              first: hashBuf
            }
          }
        };

        console.log("WebAuthn Decrypt Key (PRF) options:", authOptions);
        const cred = await navigator.credentials.get({ publicKey: authOptions });
        if (!cred) {
          return JSON.stringify({ ok: false, errorName: 'NoCredential', errorMessage: 'navigator.credentials.get returned null' });
        }

        const extResults = cred.getClientExtensionResults();
        console.log("WebAuthn Decrypt Key (PRF) extensions:", extResults);
        if (!extResults || !extResults.prf || !extResults.prf.results || !extResults.prf.results.first) {
          return JSON.stringify({ ok: false, errorName: 'PrfUnsupported', errorMessage: 'WebAuthn PRF extension results not returned by authenticator' });
        }

        const prfKeySeed = new Uint8Array(extResults.prf.results.first);

        // 1. Derive KEK via HKDF-SHA256
        const seedKey = await window.crypto.subtle.importKey(
          "raw", prfKeySeed, { name: "HKDF" }, false, ["deriveKey"]
        );
        const kek = await window.crypto.subtle.deriveKey(
          {
            name: "HKDF",
            hash: "SHA-256",
            salt: new Uint8Array(32),
            info: new TextEncoder().encode("fabric-dek-encryption")
          },
          seedKey,
          { name: "AES-GCM", length: 256 },
          false,
          ["decrypt"]
        );

        // 2. Decrypt DEK using KEK
        const encDekCiphertext = new Uint8Array(b64uToBuf(encryptedDek.ciphertext));
        const encDekIv = new Uint8Array(b64uToBuf(encryptedDek.iv));
        const encDekTag = new Uint8Array(b64uToBuf(encryptedDek.tag));
        const encDekBuffer = concat(encDekCiphertext, encDekTag);

        const dekBuf = await window.crypto.subtle.decrypt(
          { name: "AES-GCM", iv: encDekIv, tagLength: 128 },
          kek,
          encDekBuffer
        );
        const dekBytes = new Uint8Array(dekBuf);

        // 3. Decrypt private key using DEK
        const aesKey = await window.crypto.subtle.importKey(
          "raw", dekBytes, { name: "AES-GCM" }, false, ["decrypt"]
        );
        const encKeyCiphertext = new Uint8Array(b64uToBuf(encryptedPrivateKey.ciphertext));
        const encKeyIv = new Uint8Array(b64uToBuf(encryptedPrivateKey.iv));
        const encKeyTag = new Uint8Array(b64uToBuf(encryptedPrivateKey.tag));
        const encKeyBuffer = concat(encKeyCiphertext, encKeyTag);

        const pkcs8Buf = await window.crypto.subtle.decrypt(
          { name: "AES-GCM", iv: encKeyIv, tagLength: 128 },
          aesKey,
          encKeyBuffer
        );

        // Export decrypted private key to PEM for debugging
        /*
        if (window.siakadWebAuthnDebug && typeof window.siakadWebAuthnDebug.compareDecryptedKey === 'function' && enrollmentId) {
          const decryptedPrivPem = toPem("PRIVATE KEY", new Uint8Array(pkcs8Buf));
          await window.siakadWebAuthnDebug.compareDecryptedKey(enrollmentId, decryptedPrivPem);
        }
        */

        // 4. Import the ECDSA P-256 private key for signing
        sessionPrivateKey = await window.crypto.subtle.importKey(
          "pkcs8",
          pkcs8Buf,
          { name: "ECDSA", namedCurve: "P-256" },
          false,
          ["sign"]
        );

        return JSON.stringify({ ok: true });
      } catch (e) {
        console.error("WebAuthn Decrypt Key failed:", e);
        return JSON.stringify({ ok: false, errorName: (e && e.name) || 'Error', errorMessage: (e && e.message) || String(e) });
      }
    },
    signData: async function (dataBase64) {
      try {
        if (!sessionPrivateKey) {
          return JSON.stringify({ ok: false, errorName: 'StateError', errorMessage: 'No session private key available. Decrypt it first.' });
        }

        const dataBuf = b64uToBuf(dataBase64);
        const sigBuf = await window.crypto.subtle.sign(
          { name: "ECDSA", hash: { name: "SHA-256" } },
          sessionPrivateKey,
          new Uint8Array(dataBuf)
        );

        const sigDer = rawSignatureToDer(new Uint8Array(sigBuf));
        return JSON.stringify({ ok: true, signatureHex: bufToHex(sigDer) });
      } catch (e) {
        console.error("WebAuthn Sign failed:", e);
        return JSON.stringify({ ok: false, errorName: (e && e.name) || 'Error', errorMessage: (e && e.message) || String(e) });
      }
    },
    clearPrivateKey: async function () {
      sessionPrivateKey = null;
      return JSON.stringify({ ok: true });
    }
  };
})();
