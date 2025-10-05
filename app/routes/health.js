const express = require('express');
const os = require('os');
const router = express.Router();

let startTime = Date.now();

// Basic health check
router.get('/', (req, res) => {
  const healthcheck = {
    uptime: process.uptime(),
    message: 'OK',
    timestamp: new Date().toISOString(),
    environment: process.env.NODE_ENV || 'development',
    version: process.env.APP_VERSION || '1.0.0',
  };
  res.status(200).json(healthcheck);
});

// Detailed health check
router.get('/detailed', (req, res) => {
  const healthcheck = {
    status: 'healthy',
    timestamp: new Date().toISOString(),
    uptime: process.uptime(),
    environment: process.env.NODE_ENV || 'development',
    version: process.env.APP_VERSION || '1.0.0',
    system: {
      platform: os.platform(),
      arch: os.arch(),
      nodeVersion: process.version,
      memory: {
        total: os.totalmem(),
        free: os.freemem(),
        usage: process.memoryUsage(),
      },
      cpu: {
        count: os.cpus().length,
        loadAvg: os.loadavg(),
      },
    },
    application: {
      pid: process.pid,
      startTime: new Date(startTime).toISOString(),
      workingDirectory: process.cwd(),
    },
  };
  res.status(200).json(healthcheck);
});

// Readiness probe
router.get('/ready', (req, res) => {
  // Add any readiness checks here (database connections, etc.)
  res.status(200).json({
    status: 'ready',
    timestamp: new Date().toISOString(),
  });
});

// Liveness probe
router.get('/live', (req, res) => {
  res.status(200).json({
    status: 'alive',
    timestamp: new Date().toISOString(),
  });
});

module.exports = router;