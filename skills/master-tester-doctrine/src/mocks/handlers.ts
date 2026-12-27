// mocks/handlers.ts — MSW Request Handlers
// Simulates the API of a sample project-reporting app.
// Pattern: Happy path first, then error scenarios.
import { http, HttpResponse, delay } from 'msw';
import { createProject, createProjectList } from '../factories/project';

const API_BASE = '/api';

export const handlers = [
  // ── Projects ──
  http.get(`${API_BASE}/projects`, async () => {
    await delay(100); // Realistic network latency
    return HttpResponse.json({
      success: true,
      data: createProjectList(5),
    });
  }),

  http.get(`${API_BASE}/projects/:id`, async ({ params }) => {
    await delay(50);
    return HttpResponse.json({
      success: true,
      data: createProject({ id: params.id as string }),
    });
  }),

  // ── Reports ──
  http.post(`${API_BASE}/reports`, async () => {
    await delay(200); // Building a report takes time
    return HttpResponse.json({
      success: true,
      data: {
        report_id: 'report-001',
        status: 'ready',
        sources: ['summary.pdf'],
        notes: ['Add the missing appendix'],
      },
    });
  }),

];

// ── Error scenarios ──
// Not in `handlers`: the first matching handler wins, so they would never run there.
// In one test: server.use(errorHandlers.networkFailure);
export const errorHandlers = {
  networkFailure: http.get(`${API_BASE}/projects`, () => {
    return HttpResponse.error();
  }, { once: true }),

  serverError: http.post(`${API_BASE}/reports`, () => {
    return HttpResponse.json(
      { success: false, error: 'Internal server error' },
      { status: 500 }
    );
  }, { once: true }),

  slowResponse: http.get(`${API_BASE}/projects/:id`, async () => {
    await delay(10000); // 10s delay
    return HttpResponse.json({ success: true, data: null });
  }, { once: true }),
};
