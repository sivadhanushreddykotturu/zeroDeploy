const express = require('express');

const app = express();
// default port if not provided in env
const PORT = process.env.PORT || 3000;
const APP_VERSION = process.env.APP_VERSION || 'v1.0.0';
const COLOR = process.env.COLOR || 'BLUE';

// json body parser middleware
app.use(express.json());

// root route just to see which version is live
app.get('/', (req, res) => {
  res.json({
    message: 'Zero-Downtime Deployment Demo API',
    version: APP_VERSION,
    color: COLOR,
    status: 'running'
  });
});

// health check endpoint for lb and deploy script
app.get('/health', (req, res) => {
  // return 200 if server is ok
  res.status(200).json({
    status: 'healthy',
    version: APP_VERSION,
    color: COLOR,
    timestamp: new Date().toISOString()
  });
});

// version check endpoint
app.get('/version', (req, res) => {
  res.json({
    version: APP_VERSION,
    color: COLOR
  });
});

// start the express server
const server = app.listen(PORT, () => {
  console.log(`[${COLOR}] Application ${APP_VERSION} listening on port ${PORT}`);
});

// graceful shutdown - wait for active request to finish before exiting
process.on('SIGTERM', () => {
  console.log('SIGTERM signal received: closing HTTP server gracefully');
  server.close(() => {
    console.log('HTTP server closed');
    process.exit(0);
  });
});

module.exports = app;
