const express = require('express');
const { authenticate, authorize } = require('../middleware/auth');
const { query } = require('../config/db');

const router = express.Router();

// Get current user profile
router.get('/me', authenticate, async (req, res, next) => {
  try {
    const result = await query(
      'SELECT id, name, email, phone, role, profile_info FROM users WHERE id = $1',
      [req.user.id]
    );
    if (result.rows.length === 0) {
      return res.status(404).json({ message: 'User not found' });
    }
    return res.json(result.rows[0]);
  } catch (err) {
    return next(err);
  }
});

// Admin: list all users with optional role filter
router.get('/', authenticate, authorize('admin'), async (req, res, next) => {
  try {
    const { role } = req.query;
    let sql = 'SELECT id, name, email, phone, role, profile_info FROM users';
    const params = [];
    if (role) {
      sql += ' WHERE role = $1';
      params.push(role);
    }
    const result = await query(sql, params);
    return res.json(result.rows);
  } catch (err) {
    return next(err);
  }
});

// Basic search for doctors, nurses, hospitals, pharmacies
router.get('/search', authenticate, async (req, res, next) => {
  try {
    const {
      q,
      role,
      location,
      specialty
    } = req.query;
    const conditions = [];
    const params = [];

    if (role) {
      params.push(role);
      conditions.push(`role = $${params.length}`);
    } else if (specialty) {
      // If searching by specialty but no explicit role, default to doctors.
      conditions.push(`role = 'doctor'`);
    }
    if (q) {
      params.push(`%${q}%`);
      conditions.push(`(name ILIKE $${params.length} OR profile_info::text ILIKE $${params.length})`);
    }
    if (specialty) {
      params.push(`%${specialty}%`);
      conditions.push(`profile_info->>'specialty' ILIKE $${params.length}`);
    }
    if (location) {
      params.push(`%${location}%`);
      conditions.push(`profile_info->>'location' ILIKE $${params.length}`);
    }

    let sql = 'SELECT id, name, email, role, profile_info FROM users';
    if (conditions.length > 0) {
      sql += ' WHERE ' + conditions.join(' AND ');
    }

    const result = await query(sql, params);
    return res.json(result.rows);
  } catch (err) {
    return next(err);
  }
});

module.exports = router;

