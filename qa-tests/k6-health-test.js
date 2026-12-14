import http from 'k6/http';
import { check } from 'k6';

export const options = {
  vus: 1,
  iterations: 5,
  thresholds: {
    http_req_failed: ['rate==0'],
    http_req_duration: ['p(95)<30000'],
  },
};

export default function () {
  const response = http.get(`${__ENV.BASE_URL}/`);

  check(response, {
    '1. health endpoint returns HTTP 200': (r) => r.status === 200,
    '2. response completes within 30 seconds': (r) => r.timings.duration < 30000,
    '3. response declares JSON content': (r) => (r.headers['Content-Type'] || '').includes('application/json'),
    '4. response body contains backend status': (r) => r.body.includes('EnzyXNova backend is running'),
    '5. response body is valid JSON': (r) => {
      try { JSON.parse(r.body); return true; }
      catch (_) { return false; }
    },
  });
}
