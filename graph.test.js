/**
 * The integration test. It connects over Bolt exactly as it would to Neo4j --
 * nothing here knows the database is relate.
 */
import assert from 'node:assert/strict';
import { after, test } from 'node:test';
import neo4j from 'neo4j-driver';

const BOLT_PORT = process.env.BOLT_PORT ?? '7687';
const [USER, PASSWORD] = (process.env.AUTH ?? 'neo4j:testpassword').split(':');

const driver = neo4j.driver(
  `bolt://127.0.0.1:${BOLT_PORT}`,
  neo4j.auth.basic(USER, PASSWORD),
);

after(() => driver.close());

async function run(cypher, params = {}) {
  const session = driver.session();
  try {
    return (await session.run(cypher, params)).records;
  } finally {
    await session.close();
  }
}

test('the seed loaded', async () => {
  const [record] = await run('MATCH (p:Person) RETURN count(p) AS people');
  assert.equal(record.get('people').toNumber(), 3);
});

test('a parameterised traversal returns the right people', async () => {
  const records = await run(
    `MATCH (p:Person)-[:WORKS_ON]->(:Project {name: $name})
     RETURN p.name AS person ORDER BY person`,
    { name: 'relate' },
  );
  assert.deepEqual(records.map((r) => r.get('person')), ['Ada', 'Grace']);
});

test('an unknown project matches nothing', async () => {
  const records = await run(
    'MATCH (p:Person)-[:WORKS_ON]->(:Project {name: $name}) RETURN p.name AS person',
    { name: 'no-such-project' },
  );
  assert.deepEqual(records, []);
});
