const http = require('http');
const assert = require('assert');
const app = require('../src/server');

// basic test suite to check if health and verison routes work fine
const server = app.listen(0, () => {
  const port = server.address().port;
  console.log(`Running test suite against test server on port ${port}...`);

  // test /health endpoint returns 200 and healthy status
  http.get(`http://localhost:${port}/health`, (res) => {
    assert.strictEqual(res.statusCode, 200, 'Expected status code 200 for /health');

    let rawData = '';
    res.on('data', (chunk) => { rawData += chunk; });
    res.on('end', () => {
      const parsedData = JSON.parse(rawData);
      assert.strictEqual(parsedData.status, 'healthy', 'Expected status to be "healthy"');
      console.log('✔ Test Passed: GET /health returned 200 OK and status healthy');

      // Test 2: check /version endpoint
      http.get(`http://localhost:${port}/version`, (resVer) => {
        assert.strictEqual(resVer.statusCode, 200, 'Expected status code 200 for /version');
        console.log('✔ Test Passed: GET /version returned 200 OK');

        console.log('\nAll unit tests passed successfully! Safe to build container.');
        server.close(() => {
          process.exit(0);
        });
      });
    });
  }).on('error', (err) => {
    console.error('✖ Test Failed:', err.message);
    server.close(() => {
      process.exit(1);
    });
  });
});
