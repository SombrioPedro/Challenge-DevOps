// Sem VITE_API_URL, o front chama a API pelo mesmo domínio (caminho relativo /api).
// Em produção o CloudFront encaminha /api e /health para o API Gateway; no Docker
// local o nginx faz o mesmo papel; no `npm run dev` é o proxy do Vite.
// Isso permite gerar UM build e promover o mesmo artefato de homolog para prod.
export const API_URL = import.meta.env.VITE_API_URL ?? '';

export function buildUrl(path, base = API_URL) {
  return `${base.replace(/\/$/, '')}${path}`;
}

export async function getHealth() {
  const res = await fetch(buildUrl('/health'));
  if (!res.ok) throw new Error(`health ${res.status}`);
  return res.json();
}

export async function listTasks() {
  return (await fetch(buildUrl('/api/tasks'))).json();
}

export async function addTask(title) {
  const res = await fetch(buildUrl('/api/tasks'), {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ title }),
  });
  return res.json();
}

export async function toggleTask(id) {
  return (await fetch(buildUrl(`/api/tasks/${id}`), { method: 'PATCH' })).json();
}

export async function removeTask(id) {
  await fetch(buildUrl(`/api/tasks/${id}`), { method: 'DELETE' });
}
