process.env.LOG_LEVEL = 'silent'; // sem logs JSON poluindo a saída dos testes
const { test, before, after } = require('node:test');
const assert = require('node:assert');
const { createApp } = require('../src/app');

let server, base;
before(
  () =>
    new Promise((resolve) => {
      server = createApp().listen(0, () => {
        base = `http://localhost:${server.address().port}`;
        resolve();
      });
    }),
);
after(() => server.close());

test('health returns UP with build info', async () => {
  const res = await fetch(`${base}/health`);
  assert.strictEqual(res.status, 200);
  const body = await res.json();
  assert.strictEqual(body.status, 'UP');
  assert.ok(body.version, 'version is present');
  assert.ok(body.commit, 'commit is present');
  assert.ok(body.env, 'env is present');
});

test('create, toggle and delete a task', async () => {
  const headers = { 'Content-Type': 'application/json' };
  let res = await fetch(`${base}/api/tasks`, {
    method: 'POST',
    headers,
    body: JSON.stringify({ title: 'estudar' }),
  });
  assert.strictEqual(res.status, 201);
  const task = await res.json();
  assert.strictEqual(task.done, false);

  res = await fetch(`${base}/api/tasks/${task.id}`, { method: 'PATCH' });
  assert.strictEqual((await res.json()).done, true);

  res = await fetch(`${base}/api/tasks/${task.id}`, { method: 'DELETE' });
  assert.strictEqual(res.status, 204);
});

test('rejects empty title', async () => {
  const res = await fetch(`${base}/api/tasks`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ title: '' }),
  });
  assert.strictEqual(res.status, 400);
});

test('rejects non-string and too long titles', async () => {
  const post = (body) =>
    fetch(`${base}/api/tasks`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
    });
  assert.strictEqual((await post({ title: 42 })).status, 400);
  assert.strictEqual((await post({ title: 'x'.repeat(201) })).status, 400);
});

test('unknown id returns 404 on toggle and delete', async () => {
  const id = '00000000-0000-0000-0000-000000000000';
  assert.strictEqual((await fetch(`${base}/api/tasks/${id}`, { method: 'PATCH' })).status, 404);
  assert.strictEqual((await fetch(`${base}/api/tasks/${id}`, { method: 'DELETE' })).status, 404);
});

test('list keeps creation order', async () => {
  const headers = { 'Content-Type': 'application/json' };
  for (const title of ['primeira', 'segunda']) {
    await fetch(`${base}/api/tasks`, { method: 'POST', headers, body: JSON.stringify({ title }) });
  }
  const titles = (await (await fetch(`${base}/api/tasks`)).json()).map((t) => t.title);
  assert.ok(titles.indexOf('primeira') < titles.indexOf('segunda'));
});
