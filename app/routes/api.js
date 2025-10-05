const express = require('express');
const { body, validationResult } = require('express-validator');
const logger = require('../utils/logger');

const router = express.Router();

// Sample data store (in production, use a database)
let users = [
  { id: 1, name: 'John Doe', email: 'john@example.com', createdAt: new Date().toISOString() },
  { id: 2, name: 'Jane Smith', email: 'jane@example.com', createdAt: new Date().toISOString() },
];

// Get all users
router.get('/users', (req, res) => {
  logger.info('GET /api/v1/users requested');
  res.json({
    success: true,
    data: users,
    count: users.length,
    timestamp: new Date().toISOString(),
  });
});

// Get user by ID
router.get('/users/:id', (req, res) => {
  const id = parseInt(req.params.id);
  const user = users.find(u => u.id === id);
  
  if (!user) {
    logger.warn(`User with ID ${id} not found`);
    return res.status(404).json({
      success: false,
      error: 'User not found',
      timestamp: new Date().toISOString(),
    });
  }
  
  logger.info(`User with ID ${id} retrieved`);
  res.json({
    success: true,
    data: user,
    timestamp: new Date().toISOString(),
  });
});

// Create new user
router.post('/users', [
  body('name').notEmpty().withMessage('Name is required'),
  body('email').isEmail().withMessage('Valid email is required'),
], (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    logger.warn('Validation failed for user creation', { errors: errors.array() });
    return res.status(400).json({
      success: false,
      errors: errors.array(),
      timestamp: new Date().toISOString(),
    });
  }

  const { name, email } = req.body;
  
  // Check if email already exists
  const existingUser = users.find(u => u.email === email);
  if (existingUser) {
    logger.warn(`User with email ${email} already exists`);
    return res.status(409).json({
      success: false,
      error: 'User with this email already exists',
      timestamp: new Date().toISOString(),
    });
  }

  const newUser = {
    id: users.length + 1,
    name,
    email,
    createdAt: new Date().toISOString(),
  };

  users.push(newUser);
  logger.info(`New user created with ID ${newUser.id}`);
  
  res.status(201).json({
    success: true,
    data: newUser,
    timestamp: new Date().toISOString(),
  });
});

// Update user
router.put('/users/:id', [
  body('name').optional().notEmpty().withMessage('Name cannot be empty'),
  body('email').optional().isEmail().withMessage('Valid email is required'),
], (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    logger.warn('Validation failed for user update', { errors: errors.array() });
    return res.status(400).json({
      success: false,
      errors: errors.array(),
      timestamp: new Date().toISOString(),
    });
  }

  const id = parseInt(req.params.id);
  const userIndex = users.findIndex(u => u.id === id);
  
  if (userIndex === -1) {
    logger.warn(`User with ID ${id} not found for update`);
    return res.status(404).json({
      success: false,
      error: 'User not found',
      timestamp: new Date().toISOString(),
    });
  }

  const { name, email } = req.body;
  
  if (name) users[userIndex].name = name;
  if (email) users[userIndex].email = email;
  users[userIndex].updatedAt = new Date().toISOString();

  logger.info(`User with ID ${id} updated`);
  res.json({
    success: true,
    data: users[userIndex],
    timestamp: new Date().toISOString(),
  });
});

// Delete user
router.delete('/users/:id', (req, res) => {
  const id = parseInt(req.params.id);
  const userIndex = users.findIndex(u => u.id === id);
  
  if (userIndex === -1) {
    logger.warn(`User with ID ${id} not found for deletion`);
    return res.status(404).json({
      success: false,
      error: 'User not found',
      timestamp: new Date().toISOString(),
    });
  }

  const deletedUser = users.splice(userIndex, 1)[0];
  logger.info(`User with ID ${id} deleted`);
  
  res.json({
    success: true,
    message: 'User deleted successfully',
    data: deletedUser,
    timestamp: new Date().toISOString(),
  });
});

// Get application metrics
router.get('/metrics', (req, res) => {
  const metrics = {
    users: {
      total: users.length,
      recentlyCreated: users.filter(u => 
        new Date(u.createdAt) > new Date(Date.now() - 24 * 60 * 60 * 1000)
      ).length,
    },
    system: {
      uptime: process.uptime(),
      memory: process.memoryUsage(),
      timestamp: new Date().toISOString(),
    },
  };
  
  res.json({
    success: true,
    data: metrics,
    timestamp: new Date().toISOString(),
  });
});

module.exports = router;