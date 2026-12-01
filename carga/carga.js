// Carga del experimento: crea órdenes en ms-orders a una tasa CONSTANTE de peticiones por segundo.
//
// Uso (en el generador de carga):  carga 20 10m      -> 20 peticiones/s durante 10 minutos
//
// Se usa el ejecutor "constant-arrival-rate": k6 lanza una petición cada 1/RATE segundos
// aunque las anteriores sigan en curso. Así una versión lenta NO reduce la carga que recibe
// (con un bucle de peticiones secuenciales, la carga bajaría justo cuando la versión falla).
import http from 'k6/http';
import { check } from 'k6';

const RATE = parseInt(__ENV.RATE || '20', 10);
const DURATION = __ENV.DURATION || '5m';
const URL = __ENV.URL || 'http://localhost/api/v1/orders/create';

export const options = {
  discardResponseBodies: true,
  scenarios: {
    ordenes: {
      executor: 'constant-arrival-rate',
      rate: RATE,
      timeUnit: '1s',
      duration: DURATION,
      // Usuarios virtuales disponibles: suficientes para peticiones lentas (hasta ~10 s cada una)
      preAllocatedVUs: Math.max(10, RATE * 2),
      maxVUs: Math.max(50, RATE * 10),
    },
  },
};

const BODY = JSON.stringify({
  data: {
    customerId: 'CUS-001',
    paymentMethod: 'CARD',
    items: [{ productId: 'PRD-001', quantity: 1 }],
  },
});

export default function () {
  const res = http.post(URL, BODY, {
    headers: {
      'Content-Type': 'application/json',
      // Identificador de cada petición: permite buscarla en Loki (campo uuid)
      'session-id': `k6-${__VU}-${__ITER}`,
    },
    timeout: '10s',
  });
  check(res, { 'status 200': (r) => r.status === 200 });
}
