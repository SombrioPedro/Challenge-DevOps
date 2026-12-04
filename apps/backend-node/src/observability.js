const { randomUUID } = require('node:crypto');

// Observabilidade sem dependência extra:
// - logs em JSON, uma linha por evento (o CloudWatch Logs Insights consulta por campo);
// - métricas no formato EMF: uma linha de log que o CloudWatch converte em métrica,
//   sem chamada de API (custo zero além do log).
const NAMESPACE = 'PedrosTasks';
const env = () => process.env.APP_ENV || 'local';
const silent = () => process.env.LOG_LEVEL === 'silent';

function log(level, msg, fields = {}) {
  if (silent()) return;
  console.log(
    JSON.stringify({ level, msg, timestamp: new Date().toISOString(), env: env(), ...fields }),
  );
}

function emfLine(name, value = 1, unit = 'Count', now = Date.now()) {
  return {
    _aws: {
      Timestamp: now,
      CloudWatchMetrics: [
        { Namespace: NAMESPACE, Dimensions: [['Env']], Metrics: [{ Name: name, Unit: unit }] },
      ],
    },
    Env: env(),
    [name]: value,
  };
}

function metric(name, value, unit) {
  if (!silent()) console.log(JSON.stringify(emfLine(name, value, unit)));
}

// Na Lambda, o Lambda Web Adapter repassa o contexto da invocação neste cabeçalho:
// o mesmo request_id aparece nos logs da plataforma e no X-Ray. Fora dela, gera um novo.
function requestId(req) {
  try {
    return JSON.parse(req.get('x-amzn-lambda-context')).request_id || randomUUID();
  } catch {
    return randomUUID();
  }
}

function requestLogger(req, res, next) {
  const start = process.hrtime.bigint();
  req.id = requestId(req);
  res.setHeader('x-request-id', req.id);
  res.on('finish', () => {
    if (req.path === '/health' && res.statusCode === 200) return; // health check a cada 10 s: só ruído
    const durationMs = Math.round(Number(process.hrtime.bigint() - start) / 1e6);
    log(res.statusCode >= 500 ? 'error' : 'info', 'request', {
      requestId: req.id,
      method: req.method,
      path: req.path,
      status: res.statusCode,
      durationMs,
    });
  });
  next();
}

// Erros não tratados (incluindo os de rotas async, que o Express 5 encaminha para cá):
// log com stack e resposta JSON com o requestId para o usuário reportar.
// eslint-disable-next-line no-unused-vars
function errorHandler(err, req, res, next) {
  const status = err.status || err.statusCode || 500;
  log(status >= 500 ? 'error' : 'warn', 'request failed', {
    requestId: req.id,
    error: err.message,
    stack: status >= 500 ? err.stack : undefined,
  });
  res.status(status).json({
    error: status >= 500 ? 'internal error' : err.message,
    requestId: req.id,
  });
}

module.exports = { log, metric, emfLine, requestLogger, errorHandler };
