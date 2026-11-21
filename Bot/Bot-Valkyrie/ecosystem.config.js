// pm2 config for the Discord bot:  pm2 start ecosystem.config.js
// Paths are relative to this file, so the folder can live anywhere on the server.
const fs = require("fs");
const path = require("path");

// Prefer the project's virtualenv when there is one (python3 -m venv venv)
const venvPython = path.join(__dirname, "venv", "bin", "python");

module.exports = {
  apps: [
    {
      name: "valkyrie-bot",
      script: "main.py",
      cwd: __dirname, // .env is read from here
      interpreter: fs.existsSync(venvPython) ? venvPython : "python3",
      env: { PYTHONUNBUFFERED: "1" }, // print() shows up in pm2 logs right away
      autorestart: true,
      restart_delay: 5000, // a crash loop does not hammer Discord's login
      max_restarts: 20,
      time: true, // timestamps in the logs
    },
  ],
};
