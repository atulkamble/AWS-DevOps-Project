const request = require('supertest');
const app = require('../server');

describe('Health Endpoints', () => {
  test('GET /health should return 200', async () => {
    const response = await request(app).get('/health');
    expect(response.status).toBe(200);
    expect(response.body.message).toBe('OK');
  });

  test('GET /health/detailed should return system info', async () => {
    const response = await request(app).get('/health/detailed');
    expect(response.status).toBe(200);
    expect(response.body.status).toBe('healthy');
    expect(response.body.system).toBeDefined();
  });

  test('GET /health/ready should return 200', async () => {
    const response = await request(app).get('/health/ready');
    expect(response.status).toBe(200);
    expect(response.body.status).toBe('ready');
  });

  test('GET /health/live should return 200', async () => {
    const response = await request(app).get('/health/live');
    expect(response.status).toBe(200);
    expect(response.body.status).toBe('alive');
  });
});

describe('API Endpoints', () => {
  test('GET / should return application info', async () => {
    const response = await request(app).get('/');
    expect(response.status).toBe(200);
    expect(response.body.message).toBe('AWS DevOps Application');
    expect(response.body.version).toBeDefined();
  });

  test('GET /api/v1/users should return users list', async () => {
    const response = await request(app).get('/api/v1/users');
    expect(response.status).toBe(200);
    expect(response.body.success).toBe(true);
    expect(Array.isArray(response.body.data)).toBe(true);
  });

  test('POST /api/v1/users should create a new user', async () => {
    const newUser = {
      name: 'Test User',
      email: 'test@example.com'
    };

    const response = await request(app)
      .post('/api/v1/users')
      .send(newUser);
    
    expect(response.status).toBe(201);
    expect(response.body.success).toBe(true);
    expect(response.body.data.name).toBe(newUser.name);
    expect(response.body.data.email).toBe(newUser.email);
  });

  test('GET /api/v1/users/:id should return specific user', async () => {
    const response = await request(app).get('/api/v1/users/1');
    expect(response.status).toBe(200);
    expect(response.body.success).toBe(true);
    expect(response.body.data.id).toBe(1);
  });

  test('GET /api/v1/users/:id should return 404 for non-existent user', async () => {
    const response = await request(app).get('/api/v1/users/999');
    expect(response.status).toBe(404);
    expect(response.body.success).toBe(false);
  });

  test('GET /api/v1/metrics should return application metrics', async () => {
    const response = await request(app).get('/api/v1/metrics');
    expect(response.status).toBe(200);
    expect(response.body.success).toBe(true);
    expect(response.body.data.users).toBeDefined();
    expect(response.body.data.system).toBeDefined();
  });
});

describe('Error Handling', () => {
  test('GET /nonexistent should return 404', async () => {
    const response = await request(app).get('/nonexistent');
    expect(response.status).toBe(404);
    expect(response.body.error).toBe('Route not found');
  });

  test('POST /api/v1/users with invalid data should return 400', async () => {
    const invalidUser = {
      name: '',
      email: 'invalid-email'
    };

    const response = await request(app)
      .post('/api/v1/users')
      .send(invalidUser);
    
    expect(response.status).toBe(400);
    expect(response.body.success).toBe(false);
    expect(response.body.errors).toBeDefined();
  });
});