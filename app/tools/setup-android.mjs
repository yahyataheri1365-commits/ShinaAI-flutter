// The parts of building an app that need no database: edits to the generated Android project and the
// app's features. Used by the editor's own builds (builder.js) and by the GitHub build runner (runner/build.mjs),
// so both produce the same APK.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
export const TEMPLATE_DIR = here;

export function setApplicationId(appDir, pkg) {
  const kts = path.join(appDir, 'android/app/build.gradle.kts');
  const groovy = path.join(appDir, 'android/app/build.gradle');
  if (fs.existsSync(kts)) {
    const src = fs.readFileSync(kts, 'utf8');
    // compileSdk 37: current androidx libraries (pulled in by plugins) refuse to build against 36.
    fs.writeFileSync(kts, src.replace(/applicationId\s*=\s*"[^"]*"/, `applicationId = "${pkg}"`)
      .replace(/compileSdk\s*=\s*flutter\.compileSdkVersion/, `compileSdk = ${COMPILE_SDK}`));
  } else if (fs.existsSync(groovy)) {
    const src = fs.readFileSync(groovy, 'utf8');
    fs.writeFileSync(groovy, src.replace(/applicationId\s*=?\s*"[^"]*"/, `applicationId "${pkg}"`));
  } else {
    throw new Error('Android gradle file not found after flutter create');
  }
  skipReleaseLint(appDir);
}

// Android's release lint ("lintVital") can crash on plugin code (seen with webview_flutter_android:
// NoSuchMethodError List.removeLast on JDK 17). It only checks code style, never changes the APK, so it is off.
export function skipReleaseLint(appDir) {
  const app = path.join(appDir, 'android/app/build.gradle.kts');
  if (fs.existsSync(app)) {
    const src = fs.readFileSync(app, 'utf8');
    if (!src.includes('checkReleaseBuilds')) fs.writeFileSync(app, `${src}\nandroid {\n    lint {\n        checkReleaseBuilds = false\n        abortOnError = false\n    }\n}\n`);
  }
  for (const name of ['build.gradle.kts', 'build.gradle']) {
    const root = path.join(appDir, 'android', name);
    if (!fs.existsSync(root)) continue;
    const src = fs.readFileSync(root, 'utf8');
    if (!src.includes('lintVital')) {
      fs.writeFileSync(root, `${src}\nsubprojects {\n    tasks.configureEach {\n        if (name.startsWith("lintVital")) enabled = false\n    }\n}\n`);
    }
    break;
  }
}

export function setAppLabel(appDir, label) {
  const manifest = path.join(appDir, 'android/app/src/main/AndroidManifest.xml');
  const safe = label.replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&apos;' })[c]);
  const src = fs.readFileSync(manifest, 'utf8');
  let out = src.replace(/android:label="[^"]*"/, `android:label="${safe}"`);
  // Sidebar / footer links open websites: Android 11+ needs to be told the app looks for browsers.
  const browsers = '<intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>'
    + '<intent><action android:name="android.intent.action.VIEW"/><data android:scheme="http"/></intent>';
  if (!out.includes('android:scheme="https"')) {
    out = out.includes('<queries>') ? out.replace('<queries>', `<queries>${browsers}`) : out.replace('</manifest>', `<queries>${browsers}</queries></manifest>`);
  }
  fs.writeFileSync(manifest, out);
}

const DENSITIES = ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi'];

/**
 * The app's logo becomes its launcher icon (every density, so no phone falls back to the Flutter logo), and the
 * publisher name is written into the manifest and pubspec. The icon is a PNG already squared to 192 px by the editor.
 */
export function applyBranding(appDir, project, uploads) {
  const b = project.schema?.branding || {};
  const icon = b.iconUpload && uploads.find((u) => String(u.id) === String(b.iconUpload));
  if (icon && icon.mime === 'image/png') {
    const res = path.join(appDir, 'android/app/src/main/res');
    for (const d of DENSITIES) {
      const dir = path.join(res, `mipmap-${d}`);
      fs.mkdirSync(dir, { recursive: true });
      fs.writeFileSync(path.join(dir, 'ic_launcher.png'), icon.data);
    }
  }
  const publisher = String(b.publisher || '').replace(/[\u0000-\u001f<>"'&]/g, '').trim().slice(0, 60);
  if (publisher) {
    const manifest = path.join(appDir, 'android/app/src/main/AndroidManifest.xml');
    const src = fs.readFileSync(manifest, 'utf8');
    if (!src.includes('app.publisher')) {
      fs.writeFileSync(manifest, src.replace('</application>', `    <meta-data android:name="app.publisher" android:value="${publisher}"/>\n    </application>`));
    }
    const pub = path.join(appDir, 'pubspec.yaml');
    fs.writeFileSync(pub, fs.readFileSync(pub, 'utf8').replace(/^description:.*$/m, `description: "${project.name.replace(/["\\]/g, '')} by ${publisher}"`));
  }
}

// Live Preview app: talks to the computer over plain http on the local network.
export function allowNetwork(appDir) {
  const manifest = path.join(appDir, 'android/app/src/main/AndroidManifest.xml');
  let src = fs.readFileSync(manifest, 'utf8');
  if (!src.includes('android.permission.INTERNET')) {
    src = src.replace(/<manifest([^>]*)>/, '<manifest$1>\n    <uses-permission android:name="android.permission.INTERNET"/>');
  }
  if (!src.includes('usesCleartextTraffic')) src = src.replace('<application', '<application android:usesCleartextTraffic="true"');
  fs.writeFileSync(manifest, src);
}

// Custom navbar icons are stored in MongoDB; the app loads them as bundled assets
// (assets/uploads/<id>), so the APK works offline and never calls this server.
// Every upload the app uses: keys named customIcon or ending in "Upload" (logos, images, icons).
export function collectUploadIds(value, out = new Set()) {
  if (Array.isArray(value)) value.forEach((v) => collectUploadIds(v, out));
  else if (value && typeof value === 'object') {
    for (const [k, v] of Object.entries(value)) {
      if ((k === 'customIcon' || k.endsWith('Upload')) && typeof v === 'string' && v) out.add(v);
      else if (typeof v === 'string' && v) {
        const m = /\/api\/(?:assets|uploads)\/([a-f0-9]{24})/i.exec(v);
        if (m) out.add(m[1]);
      } else collectUploadIds(v, out);
    }
  }
  return out;
}

// Optional app features. Each has a real implementation (template/lib/features/<name>.dart) and a stub
// (template/stubs/<name>.dart). Apps get the packages and Android permissions of the features they use only,
// so a simple app stays small and asks for no camera or location access.
export const FEATURES = {
  video: { perms: [] },
  webview: { perms: [] },
  map: { perms: [] },
  scanner: { perms: ['android.permission.CAMERA'] },
  photo: { perms: [] },
  camera: { perms: ['android.permission.CAMERA'] },
  videorecord: { perms: ['android.permission.CAMERA', 'android.permission.RECORD_AUDIO'] },
  location: { perms: ['android.permission.ACCESS_FINE_LOCATION', 'android.permission.ACCESS_COARSE_LOCATION'] },
  share: { perms: [] },
  pdf: { perms: [] },
  files: { perms: [] },
  notifications: { perms: ['android.permission.POST_NOTIFICATIONS', 'android.permission.RECEIVE_BOOT_COMPLETED'], desugar: true },
  audiorecord: { perms: ['android.permission.RECORD_AUDIO'] },
  docscan: { perms: ['android.permission.CAMERA'] },
  biometric: { perms: ['android.permission.USE_BIOMETRIC'] },
  bluetooth: { perms: ['android.permission.BLUETOOTH', 'android.permission.BLUETOOTH_ADMIN', 'android.permission.BLUETOOTH_SCAN', 'android.permission.BLUETOOTH_CONNECT', 'android.permission.ACCESS_FINE_LOCATION'] },
  nfc: { perms: ['android.permission.NFC'] },
  deviceinfo: { perms: [] },
  permissions: { perms: ['android.permission.CAMERA', 'android.permission.ACCESS_FINE_LOCATION', 'android.permission.ACCESS_COARSE_LOCATION', 'android.permission.RECORD_AUDIO', 'android.permission.READ_CONTACTS', 'android.permission.POST_NOTIFICATIONS'] },
  contacts: { perms: ['android.permission.READ_CONTACTS'] },
  qrgen: { perms: [] },
  deeplink: { perms: [] },
  loopaudio: { perms: [] },
  videoedit: { perms: [] },
};

/** Keeps only the used features: stubs replace the others' code, and their packages leave pubspec.yaml. */
export function applyFeatures(appDir, used, { schemes = [] } = {}) {
  const pub = path.join(appDir, 'pubspec.yaml');
  const lines = fs.readFileSync(pub, 'utf8').split('\n').filter((l) => {
    const m = /#\s*feature:([\w,]+)/.exec(l); // "a,b": kept when any of them is used
    return !m || m[1].split(',').some((f) => used.has(f));
  });
  fs.writeFileSync(pub, lines.join('\n'));
  for (const f of Object.keys(FEATURES)) {
    if (used.has(f)) continue;
    const stub = path.join(TEMPLATE_DIR, 'stubs', `${f}.dart`);
    if (fs.existsSync(stub)) fs.copyFileSync(stub, path.join(appDir, 'lib/features', `${f}.dart`));
  }
  const manifest = path.join(appDir, 'android/app/src/main/AndroidManifest.xml');
  let src = fs.readFileSync(manifest, 'utf8');
  const perms = ['android.permission.INTERNET', ...[...used].flatMap((f) => FEATURES[f]?.perms || [])];
  for (const perm of perms) {
    if (!src.includes(`"${perm}"`)) src = src.replace(/<manifest([^>]*)>/, `<manifest$1>\n    <uses-permission android:name="${perm}"/>`);
  }
  // Phone, SMS, email and WhatsApp links (Android 11+ must list the apps it opens).
  const extra = ['tel', 'sms', 'mailto'].map((sch) => `<intent><action android:name="android.intent.action.VIEW"/><data android:scheme="${sch}"/></intent>`).join('');
  if (!src.includes('android:scheme="tel"')) src = src.replace('<queries>', `<queries>${extra}`);
  if (used.has('notifications') && !src.includes('ScheduledNotificationReceiver')) {
    src = src.replace('</application>', '        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />\n'
      + '        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">\n'
      + '            <intent-filter><action android:name="android.intent.action.BOOT_COMPLETED"/><action android:name="android.intent.action.MY_PACKAGE_REPLACED"/></intent-filter>\n'
      + '        </receiver>\n    </application>');
  }
  if (used.has('deeplink') || schemes.length > 0) {
    const cleanSchemes = [...new Set((schemes.length ? schemes : ['oryqen']).map((s) => String(s).toLowerCase().replace(/[^a-z0-9]/g, '')).filter(Boolean))];
    for (const sch of cleanSchemes) {
      if (!src.includes(`android:scheme="${sch}"`)) {
        const filter = `<intent-filter><action android:name="android.intent.action.VIEW"/><category android:name="android.intent.category.DEFAULT"/><category android:name="android.intent.category.BROWSABLE"/><data android:scheme="${sch}"/></intent-filter>`;
        src = src.replace('</activity>', `            ${filter}\n        </activity>`);
      }
    }
  }
  // Saving a video to the gallery needs this on Android 10 and older only.
  if (used.has('videoedit') && !src.includes('WRITE_EXTERNAL_STORAGE')) {
    src = src.replace(/<manifest([^>]*)>/, `<manifest$1>\n    <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" android:maxSdkVersion="29"/>`)
      .replace('<application', '<application android:requestLegacyExternalStorage="true"');
  }
  fs.writeFileSync(manifest, src);
  if ([...used].some((f) => FEATURES[f]?.desugar)) enableDesugaring(appDir);
  if (used.has('biometric')) enableFragmentActivity(appDir);
}

// local_auth requires FlutterFragmentActivity instead of FlutterActivity on Android.
function enableFragmentActivity(appDir) {
  const srcRoot = path.join(appDir, 'android/app/src/main');
  if (!fs.existsSync(srcRoot)) return;
  const walk = (dir) => {
    for (const ent of fs.readdirSync(dir, { withFileTypes: true })) {
      const full = path.join(dir, ent.name);
      if (ent.isDirectory()) walk(full);
      else if (ent.name === 'MainActivity.kt' || ent.name === 'MainActivity.java') {
        const text = fs.readFileSync(full, 'utf8');
        if (text.includes('FlutterActivity') && !text.includes('FlutterFragmentActivity')) {
          fs.writeFileSync(full, text.replaceAll('FlutterActivity', 'FlutterFragmentActivity'));
        }
      }
    }
  };
  walk(srcRoot);
}

export function collectDeepLinkSchemes(schema) {
  const out = new Set();
  const walk = (list) => (list || []).forEach((c) => {
    if (c.type === 'deeplink') out.add((c.props?.scheme || 'oryqen').toLowerCase().replace(/[^a-z0-9]/g, '') || 'oryqen');
    if (c.children) walk(c.children);
  });
  for (const s of schema?.screens || []) walk(s.components);
  return [...out];
}

// flutter_local_notifications needs Java 8+ library desugaring.
export const COMPILE_SDK = 37;

/**
 * Configures release keystore signing in `android/key.properties` and `android/app/build.gradle(.kts)`
 * when custom release credentials are provided (required for Google Play `.aab` / `.apk` uploads).
 */
export function applySigning(appDir, signing) {
  if (!signing || signing.mode !== 'custom' || !signing.keystoreBase64) return;
  const androidDir = path.join(appDir, 'android');
  const appSubDir = path.join(androidDir, 'app');
  if (!fs.existsSync(appSubDir)) throw new Error('Android folder missing before signing setup');

  const ksBytes = Buffer.from(signing.keystoreBase64, 'base64');
  const ksDest = path.join(appSubDir, 'upload-keystore.jks');
  fs.writeFileSync(ksDest, ksBytes, { mode: 0o600 });

  const escProp = (v) => String(v || '').replace(/\\/g, '\\\\').replace(/\r?\n/g, '');
  const propsText = [
    `storePassword=${escProp(signing.storePassword)}`,
    `keyPassword=${escProp(signing.keyPassword || signing.storePassword)}`,
    `keyAlias=${escProp(signing.keyAlias)}`,
    'storeFile=upload-keystore.jks',
  ].join('\n');
  fs.writeFileSync(path.join(androidDir, 'key.properties'), `${propsText}\n`, { mode: 0o600 });

  const kts = path.join(appSubDir, 'build.gradle.kts');
  const groovy = path.join(appSubDir, 'build.gradle');
  if (fs.existsSync(kts)) {
    let src = fs.readFileSync(kts, 'utf8');
    if (!src.includes('java.util.Properties')) {
      src = `import java.util.Properties\nimport java.io.FileInputStream\n\n${src}`;
    }
    if (!src.includes('keystorePropertiesFile')) {
      src = src.replace(
        /android\s*\{/,
        `val keystoreProperties = Properties()\nval keystorePropertiesFile = rootProject.file("key.properties")\nif (keystorePropertiesFile.exists()) {\n    keystoreProperties.load(FileInputStream(keystorePropertiesFile))\n}\n\nandroid {\n    signingConfigs {\n        create("release") {\n            keyAlias = keystoreProperties.getProperty("keyAlias") ?: ""\n            keyPassword = keystoreProperties.getProperty("keyPassword") ?: ""\n            storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }\n            storePassword = keystoreProperties.getProperty("storePassword") ?: ""\n        }\n    }`,
      );
    }
    src = src.replace(/signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)/, 'signingConfig = signingConfigs.getByName("release")');
    fs.writeFileSync(kts, src);
  } else if (fs.existsSync(groovy)) {
    let src = fs.readFileSync(groovy, 'utf8');
    if (!src.includes('keystorePropertiesFile')) {
      src = `def keystoreProperties = new Properties()\ndef keystorePropertiesFile = rootProject.file('key.properties')\nif (keystorePropertiesFile.exists()) {\n    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))\n}\n\n${src}`;
      src = src.replace(
        /buildTypes\s*\{/,
        `signingConfigs {\n        release {\n            keyAlias keystoreProperties['keyAlias']\n            keyPassword keystoreProperties['keyPassword']\n            storeFile keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null\n            storePassword keystoreProperties['storePassword']\n        }\n    }\n    buildTypes {`,
      );
    }
    src = src.replace(/signingConfig\s+signingConfigs\.debug/, 'signingConfig signingConfigs.release');
    fs.writeFileSync(groovy, src);
  }
}

function enableDesugaring(appDir) {
  const kts = path.join(appDir, 'android/app/build.gradle.kts');
  if (!fs.existsSync(kts)) throw new Error('Android gradle file not found after flutter create');
  let src = fs.readFileSync(kts, 'utf8');
  if (src.includes('isCoreLibraryDesugaringEnabled')) return;
  src = src.replace(/compileOptions\s*\{/, 'compileOptions {\n        isCoreLibraryDesugaringEnabled = true');
  src += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n';
  fs.writeFileSync(kts, src);
}



// ---- run: node tools/setup-android.mjs (after flutter create) ----
const appDir = path.resolve(here, '..');
const cfg = JSON.parse(fs.readFileSync(path.join(here, 'app-config.json'), 'utf8'));
if (fs.existsSync(path.join(here, '.done'))) { console.log('Already set up.'); process.exit(0); }
if (!fs.existsSync(path.join(appDir, 'android'))) { console.error('Run flutter create first (see SETUP.md).'); process.exit(1); }
setApplicationId(appDir, cfg.packageName);
setAppLabel(appDir, cfg.name);
applyFeatures(appDir, new Set(cfg.features), { schemes: cfg.schemes || [] });
if (cfg.allowNetwork) allowNetwork(appDir);
fs.writeFileSync(path.join(here, '.done'), '1');
console.log('Android settings applied.');
