const { notarize } = require('@electron/notarize');

// electron-builder afterSign hook. Runs on every mac build, but only
// actually notarizes when Apple credentials are present in the env (CI
// with secrets configured). Without them it just logs and skips, so local
// `npm run build:mac` keeps working unsigned/un-notarized as before.
exports.default = async function notarizing(context) {
  const { electronPlatformName, appOutDir } = context;
  if (electronPlatformName !== 'darwin') {
    return;
  }

  const { APPLE_ID, APPLE_APP_SPECIFIC_PASSWORD, APPLE_TEAM_ID } = process.env;
  if (!APPLE_ID || !APPLE_APP_SPECIFIC_PASSWORD || !APPLE_TEAM_ID) {
    console.log('Skipping notarization: APPLE_ID / APPLE_APP_SPECIFIC_PASSWORD / APPLE_TEAM_ID not set');
    return;
  }

  const appName = context.packager.appInfo.productFilename;

  console.log(`Notarizing ${appName}... this can take several minutes`);

  await notarize({
    appBundleId: 'track360.rvsmedia.app',
    appPath: `${appOutDir}/${appName}.app`,
    appleId: APPLE_ID,
    appleIdPassword: APPLE_APP_SPECIFIC_PASSWORD,
    teamId: APPLE_TEAM_ID,
  });

  console.log(`Notarization complete for ${appName}`);
};
