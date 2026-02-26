const { pool } = require('../config/db');

/**
 * Create a notification.
 * @param {object} db - pg Pool or Client with a query(text, params) method.
 * @param {object} params
 * @param {string} params.userId
 * @param {string} params.title
 * @param {string} [params.body]
 * @param {string} [params.type]
 * @param {object} [params.data]
 * @returns {Promise<object>}
 */
async function createNotification (db, { userId, title, body, type, data }) {
  const executor = db || pool;
  const result = await executor.query(
    `INSERT INTO notifications (user_id, title, body, type, data)
     VALUES ($1, $2, $3, $4, $5)
     RETURNING *`,
    [userId, title, body || null, type || null, data || null]
  );
  return result.rows[0];
}

module.exports = {
  createNotification
};

