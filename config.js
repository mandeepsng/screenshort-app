// config.js
const { app } = require('electron');
const fs = require('fs');
const path = require('path');

const envFilePath = path.join(__dirname, 'env.json');

let envConfig = {};

if (fs.existsSync(envFilePath)) {
  try {
    const envFileContent = fs.readFileSync(envFilePath, 'utf-8');
    envConfig = JSON.parse(envFileContent);
  } catch (error) {
    console.error('Error reading or parsing env.json:', error.message);
  }
} else {
  console.error('env.json file not found');
}

// app.isPackaged is false when running from source (`electron .` / `npm run dev`)
// and true for a built/installed app — so dev always talks to the local backend,
// and a built app always talks to the live one, with no manual URL swapping.
const isDev = !app.isPackaged;
const API_URL = isDev ? envConfig.LOCAL_API_URL : envConfig.LIVE_API_URL;

if (!API_URL) {
  console.error(
    `Missing ${isDev ? 'LOCAL_API_URL' : 'LIVE_API_URL'} in env.json — API calls will fail.`
  );
}

module.exports = {
  ...envConfig,
  API_URL,
  isDev,
};
