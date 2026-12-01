import { test, expect } from 'vitest';
import { buildUrl } from './api.js';

test('buildUrl joins base and path without double slash', () => {
  expect(buildUrl('/api/tasks', 'http://x:3000/')).toBe('http://x:3000/api/tasks');
});

test('buildUrl with empty base produces a relative path (same origin)', () => {
  expect(buildUrl('/api/tasks', '')).toBe('/api/tasks');
});
