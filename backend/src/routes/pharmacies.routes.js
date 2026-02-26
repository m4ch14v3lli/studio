const express = require('express');
const { authenticate, authorize } = require('../middleware/auth');
const { query } = require('../config/db');

const router = express.Router();

// Public: list/search pharmacies
router.get('/', async (req, res, next) => {
  try {
    const { q, location } = req.query;
    const conditions = [];
    const params = [];

    if (q) {
      params.push(`%${q}%`);
      conditions.push(`(name ILIKE $${params.length} OR medicines ILIKE $${params.length})`);
    }
    if (location) {
      params.push(`%${location}%`);
      conditions.push(`address ILIKE $${params.length}`);
    }

    let sql = 'SELECT * FROM pharmacies';
    if (conditions.length > 0) {
      sql += ' WHERE ' + conditions.join(' AND ');
    }

    const result = await query(sql, params);
    return res.json(result.rows);
  } catch (err) {
    return next(err);
  }
});

// Admin: create pharmacy
router.post('/', authenticate, authorize('admin'), async (req, res, next) => {
  try {
    const { name, address, medicines } = req.body;
    const result = await query(
      `INSERT INTO pharmacies (name, address, medicines)
       VALUES ($1, $2, $3)
       RETURNING *`,
      [name, address, medicines || null]
    );
    return res.status(201).json(result.rows[0]);
  } catch (err) {
    return next(err);
  }
});

// Admin: update pharmacy
router.put('/:id', authenticate, authorize('admin'), async (req, res, next) => {
  try {
    const { name, address, medicines } = req.body;
    const result = await query(
      `UPDATE pharmacies
       SET name = $1, address = $2, medicines = $3
       WHERE id = $4
       RETURNING *`,
      [name, address, medicines || null, req.params.id]
    );
    if (result.rows.length === 0) {
      return res.status(404).json({ message: 'Pharmacy not found' });
    }
    return res.json(result.rows[0]);
  } catch (err) {
    return next(err);
  }
});

// Admin: delete pharmacy
router.delete('/:id', authenticate, authorize('admin'), async (req, res, next) => {
  try {
    const result = await query('DELETE FROM pharmacies WHERE id = $1', [req.params.id]);
    if (result.rowCount === 0) {
      return res.status(404).json({ message: 'Pharmacy not found' });
    }
    return res.status(204).send();
  } catch (err) {
    return next(err);
  }
});

module.exports = router;

