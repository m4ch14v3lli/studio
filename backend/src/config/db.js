const { Pool } = require('pg');

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  // Always use SSL for managed Postgres providers like Neon.
  ssl: {
    rejectUnauthorized: false
  }
});

pool.on('error', (err) => {
  // eslint-disable-next-line no-console
  console.error('Unexpected Postgres error', err);
  process.exit(-1);
});

const query = (text, params) => pool.query(text, params);

/**
 * Run a function inside a DB transaction.
 * The callback receives a pg Client instance with a .query method.
 */
const withTransaction = async (fn) => {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const result = await fn(client);
    await client.query('COMMIT');
    return result;
  } catch (err) {
    try {
      await client.query('ROLLBACK');
    } catch (rollbackErr) {
      // eslint-disable-next-line no-console
      console.error('Error during transaction rollback', rollbackErr);
    }
    throw err;
  } finally {
    client.release();
  }
};

module.exports = {
  pool,
  query,
  withTransaction
};

