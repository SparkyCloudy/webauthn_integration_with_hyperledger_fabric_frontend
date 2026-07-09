(function () {
  let backendApiUrl = 'https://siakad.local.org:8080';

  // Automatically determine the backend API URL based on the current origin to avoid protocol/port mismatch
  if (window.location.hostname) {
    if (window.location.hostname.includes('ngrok')) {
      backendApiUrl = window.location.origin;
    } else if (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1') {
      backendApiUrl = 'https://siakad.local.org:8080';
    } else {
      backendApiUrl = window.location.protocol + '//' + window.location.hostname + ':8080';
    }
  }

  window.siakadWebAuthnDebug = {
    setApiUrl: function (url) {
      if (url && url.endsWith('/')) {
        url = url.slice(0, -1);
      }
      if (url && url.endsWith('/api')) {
        url = url.slice(0, -4);
      }
      // Replace localhost/127.0.0.1 with siakad.local.org
      if (url) {
        url = url.replace('localhost', 'siakad.local.org').replace('127.0.0.1', 'siakad.local.org');
        // Force HTTPS if it is not already
        if (url.startsWith('http://')) {
          url = url.replace('http://', 'https://');
        }
      }
      console.log("[DEBUG] Overriding backend API URL from Dart:", url);
      backendApiUrl = url;
    },

    saveEnrollmentKeys: async function (enrollmentId, privateKeyPem, publicKeyPem, csrPem) {
      try {
        console.log("[DEBUG] Saving enrollment keys for:", enrollmentId);
        const url = backendApiUrl + '/api/fabric/debug/save-keys';
        console.log("[DEBUG] Posting to:", url);
        const response = await fetch(url, {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json'
          },
          body: JSON.stringify({
            enrollmentId: enrollmentId,
            privateKeyPem: privateKeyPem,
            publicKeyPem: publicKeyPem,
            csrPem: csrPem
          })
        });
        const data = await response.json();
        console.log("[DEBUG] Save keys response:", data);
      } catch (e) {
        console.error("[DEBUG] Failed to save enrollment keys:", e);
      }
    },

    compareDecryptedKey: async function (enrollmentId, decryptedPrivateKeyPem) {
      try {
        console.log("[DEBUG] Comparing decrypted key for:", enrollmentId);
        const url = backendApiUrl + '/api/fabric/debug/compare-key';
        console.log("[DEBUG] Posting to:", url);
        const response = await fetch(url, {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json'
          },
          body: JSON.stringify({
            enrollmentId: enrollmentId,
            decryptedPrivateKeyPem: decryptedPrivateKeyPem
          })
        });
        const data = await response.json();
        console.log("[DEBUG] Compare key response:", data);
        if (data.data && data.data.match) {
          console.log("%c[DEBUG] SUCCESS: Decrypted private key matches enrollment private key!", "color: green; font-weight: bold;");
        } else {
          console.error("[DEBUG] ERROR: Decrypted private key DOES NOT match enrollment private key!", data);
        }
      } catch (e) {
        console.error("[DEBUG] Failed to compare keys:", e);
      }
    }
  };
})();
