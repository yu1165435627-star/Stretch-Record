'use strict';

const { Pool } = require('pg');

const TABLE = process.env.PG_TABLE || 'measurements';

// 数据库凭证仅通过环境变量注入，勿在代码中写死密码。
const pool = new Pool({
  host: process.env.PG_HOST,
  port: parseInt(process.env.PG_PORT || '5432', 10),
  user: process.env.PG_USER,
  password: process.env.PG_PASSWORD,
  database: process.env.PG_DATABASE || 'postgres',
  ssl: false,
  max: 4,
  connectionTimeoutMillis: 10000,
  idleTimeoutMillis: 30000,
});

const SELECT_COLUMNS = `
  id, therapist_name, customer_name, joint_tag, angle_value, image_url,
  point_start_x, point_start_y, point_center_x, point_center_y,
  point_end_x, point_end_y, remark, created_at
`;

function parseBody(event) {
  if (!event) return {};
  if (typeof event.body === 'string') {
    try {
      return JSON.parse(event.body);
    } catch (_) {
      return {};
    }
  }
  if (event.body && typeof event.body === 'object') return event.body;
  return event;
}

function ok(data) {
  return {
    isBase64Encoded: false,
    statusCode: 200,
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ success: true, data }),
  };
}

function fail(error, statusCode = 500) {
  return {
    isBase64Encoded: false,
    statusCode,
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      success: false,
      error: error instanceof Error ? error.message : String(error),
    }),
  };
}

async function ensureTable(client) {
  await client.query(`
    CREATE TABLE IF NOT EXISTS ${TABLE} (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      therapist_name TEXT NOT NULL,
      customer_name TEXT NOT NULL,
      joint_tag TEXT NOT NULL,
      angle_value NUMERIC(4, 1) NOT NULL,
      image_url TEXT NOT NULL DEFAULT '',
      point_start_x NUMERIC(5, 4) NOT NULL,
      point_start_y NUMERIC(5, 4) NOT NULL,
      point_center_x NUMERIC(5, 4) NOT NULL,
      point_center_y NUMERIC(5, 4) NOT NULL,
      point_end_x NUMERIC(5, 4) NOT NULL,
      point_end_y NUMERIC(5, 4) NOT NULL,
      remark TEXT DEFAULT '',
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );
  `);
}

async function handleInsert(body) {
  const client = await pool.connect();
  try {
    await ensureTable(client);
    const result = await client.query(
      `
      INSERT INTO ${TABLE} (
        therapist_name, customer_name, joint_tag, angle_value, image_url,
        point_start_x, point_start_y, point_center_x, point_center_y,
        point_end_x, point_end_y, remark, created_at
      ) VALUES (
        $1, $2, $3, $4, $5,
        $6, $7, $8, $9, $10, $11, $12,
        COALESCE($13::timestamptz, NOW())
      )
      RETURNING ${SELECT_COLUMNS}
      `,
      [
        body.therapist_name,
        body.customer_name,
        body.joint_tag,
        body.angle_value,
        body.image_url || '',
        body.point_start_x,
        body.point_start_y,
        body.point_center_x,
        body.point_center_y,
        body.point_end_x,
        body.point_end_y,
        body.remark || '',
        body.created_at || null,
      ],
    );
    return ok(result.rows[0]);
  } finally {
    client.release();
  }
}

async function handleList(body) {
  const client = await pool.connect();
  try {
    const result = await client.query(
      `
      SELECT ${SELECT_COLUMNS}
      FROM ${TABLE}
      WHERE therapist_name = $1
      ORDER BY created_at DESC
      `,
      [body.therapist_name],
    );
    return ok(result.rows);
  } finally {
    client.release();
  }
}

async function handleUpdate(body) {
  const client = await pool.connect();
  try {
    const result = await client.query(
      `
      UPDATE ${TABLE}
      SET customer_name = $2,
          joint_tag = $3,
          angle_value = $4,
          image_url = $5,
          point_start_x = $6,
          point_start_y = $7,
          point_center_x = $8,
          point_center_y = $9,
          point_end_x = $10,
          point_end_y = $11,
          remark = $12
      WHERE id = $1::uuid
      RETURNING ${SELECT_COLUMNS}
      `,
      [
        body.id,
        body.customer_name,
        body.joint_tag,
        body.angle_value,
        body.image_url || '',
        body.point_start_x,
        body.point_start_y,
        body.point_center_x,
        body.point_center_y,
        body.point_end_x,
        body.point_end_y,
        body.remark || '',
      ],
    );
    if (result.rowCount === 0) {
      return fail('记录不存在', 404);
    }
    return ok(result.rows[0]);
  } finally {
    client.release();
  }
}

async function handleDelete(body) {
  const ids = Array.isArray(body.ids) ? body.ids : [];
  if (ids.length === 0) return ok({ deleted: 0 });

  const client = await pool.connect();
  try {
    const result = await client.query(
      `DELETE FROM ${TABLE} WHERE id = ANY($1::uuid[])`,
      [ids],
    );
    return ok({ deleted: result.rowCount });
  } finally {
    client.release();
  }
}

async function handleListCustomerNames(body) {
  const client = await pool.connect();
  try {
    const result = await client.query(
      `
      SELECT DISTINCT customer_name
      FROM ${TABLE}
      WHERE therapist_name = $1
      ORDER BY customer_name
      `,
      [body.therapist_name],
    );
    return ok(result.rows.map((row) => row.customer_name));
  } finally {
    client.release();
  }
}

/**
 * CloudBase / SCF HTTP 触发入口。
 * 平板 POST JSON 至：https://<网关>/insert
 */
exports.main = async (event) => {
  try {
    const body = parseBody(event);
    const action = body.action || 'insert';

    switch (action) {
      case 'insert':
        return await handleInsert(body);
      case 'list':
        return await handleList(body);
      case 'update':
        return await handleUpdate(body);
      case 'delete':
        return await handleDelete(body);
      case 'list_customer_names':
        return await handleListCustomerNames(body);
      default:
        return fail(`未知 action: ${action}`, 400);
    }
  } catch (error) {
    console.error(error);
    return fail(error);
  }
};
