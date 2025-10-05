// Test setup file
process.env.NODE_ENV = 'test';
process.env.PORT = 0; // Use random available port for testing

// Mock console methods in test environment
if (process.env.NODE_ENV === 'test') {
  console.log = jest.fn();
  console.info = jest.fn();
  console.warn = jest.fn();
  console.error = jest.fn();
}

// Global test timeout
jest.setTimeout(10000);