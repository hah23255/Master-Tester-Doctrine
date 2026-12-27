# Advanced Patterns — The Inner Sanctum

> Beyond the Golden Rules. The patterns below are forged in million-line monorepos where flakes cost real money and edge cases happen every Tuesday.

This document is a working reference. Each pattern includes the problem it solves, the canonical implementation, and the trap to avoid.

For the full prose treatment of each book, see [`doctrine/`](../doctrine/). This file is the operational distillation.

---

## 1. Property-Based Testing (`fast-check`)

**Problem.** Example-based tests cover the inputs you can imagine. Production users supply inputs you cannot imagine: zero-width Unicode, `-0`, `MAX_SAFE_INTEGER`, NaN, deeply nested empties.

**Pattern.** Define the *properties* the function must satisfy; let the fuzzer generate 10,000 hostile inputs.

```ts
import { test, fc } from '@fast-check/vitest';

test.prop([fc.array(fc.integer())])(
  'sort preserves length and elements',
  (arr) => {
    const sorted = mySort([...arr]);
    expect(sorted.length).toBe(arr.length);
    expect(sorted.sort()).toEqual([...arr].sort()); // multiset equality
  }
);
```

**When to use.** Parsers, serializers, date math, financial calculations, sorting, encoding/decoding, schema validators.

**The shrink advantage.** When `fast-check` finds a failure on input `"\u0000a\uffff\n\r"`, it automatically shrinks to the minimal failing input — often a single character.

**The trap.** Properties that mirror the implementation. A property like `sort(arr).length === arr.length` is correct; a property like `sort(arr)[0] === Math.min(...arr)` reimplements the sort and tells you nothing.

---

## 2. The Round-Trip Property

**Problem.** Testing encode/decode (or encrypt/decrypt, serialize/deserialize) without hardcoding the encoded output.

**Pattern.** Assert `decode(encode(x)) === x` for arbitrary `x`.

```ts
test.prop([fc.record({ name: fc.string(), age: fc.nat() })])(
  'encode/decode is lossless',
  (data) => {
    expect(decode(encode(data))).toEqual(data);
  }
);
```

**When to use.** Any reversible transform. Compression, encryption, JSON serialization, base64, URL encoding.

**The trap.** Don't test that `encode(x)` equals a specific byte sequence — that's testing the format, which couples your test to the implementation. Test the round-trip property.

---

## 3. Race Condition Brute-Forcing (MSW Out-Of-Order)

**Problem.** User types "a" (triggers search request A), then "ab" (triggers search request B). Server is slow; A resolves *after* B. UI shows "a" results despite input being "ab".

**Pattern.** Force MSW to resolve in the wrong order; assert the latest input wins.

```ts
server.use(
  http.get('/api/search', async ({ request }) => {
    const q = new URL(request.url).searchParams.get('q');
    if (q === 'a') { await delay(1000); return HttpResponse.json(['Apple']); }
    return HttpResponse.json(['Absolute']);
  })
);

await user.type(screen.getByRole('searchbox'), 'a');
await user.type(screen.getByRole('searchbox'), 'b');

await screen.findByText('Absolute');
expect(screen.queryByText('Apple')).not.toBeInTheDocument();
```

**The verification.** If the hook does not use `AbortController` cleanup, "Apple" will appear when the slow A request resolves — and the test will fail, exposing the missing cancellation.

---

## 4. Suspense / Loading Testing (`createDeferred`)

**Problem.** Testing a React Suspense boundary requires a Promise that *never* resolves during the test, so the fallback can be asserted, then resolves on command for the loaded state.

**Pattern.** Deferred promise — you own `resolve` / `reject`. See [`src/test-utils/deferred.ts`](../src/test-utils/deferred.ts).

```ts
const { promise, resolve } = createDeferred<Project[]>();

render(
  <Suspense fallback={<Spinner />}>
    <ProjectList dataPromise={promise} />
  </Suspense>
);

expect(screen.getByTestId('spinner')).toBeInTheDocument();
resolve([createProject()]);
await screen.findByTestId('project-list');
expect(screen.queryByTestId('spinner')).not.toBeInTheDocument();
```

---

## 5. Strict Mock (Poison Pill Proxy)

**Problem.** `Partial<User>` mocks let the production code access properties you forgot to mock, getting `undefined` and silently corrupting assertions.

**Pattern.** Proxy that throws on any unmocked property access. See [`src/test-utils/strict-mock.ts`](../src/test-utils/strict-mock.ts).

```ts
const user = createStrictMock<User>({ id: '1', name: 'Test' });
user.id;     // '1'
user.email;  // throws: "Code attempted to access unmocked property 'email'"
```

**The benefit.** The test fails at the *exact line* the production code reached beyond your mock. No more "why is `undefined` in this assertion?" debugging.

---

## 6. Architecture Boundary Tests (`dependency-cruiser`)

**Problem.** Over years, junior devs auto-import across bounded contexts. Domain A starts importing from Domain B. Circular dependencies appear. Refactoring becomes impossible.

**Pattern.** Tests that assert AST-level rules.

```js
// .dependency-cruiser.js
forbidden: [
  { name: 'no-circular',  severity: 'error', from: {}, to: { circular: true } },
  { name: 'agent-no-ui',  severity: 'error', from: { path: 'src/lib/agent' },  to: { path: 'src/components' } },
  { name: 'db-no-ui',     severity: 'error', from: { path: 'src/lib/db' },     to: { path: 'src/components' } },
];
```

**CI integration.** `npx depcruise src --config .dependency-cruiser.js` runs in the CI gate. A violating import fails the build before any test runs.

---

## 7. Dead Code Sonar (`knip`)

**Problem.** Unused exports accumulate. Refactors touch code that has no callers. CI runs tests for code nobody uses.

**Pattern.** `knip` integrated into CI.

```bash
npx knip --reporter compact
```

**Output.** A list of unused files, exports, dependencies. The build fails if any are found (or warns, depending on phase of adoption).

**The principle.** The best code is deleted code. Dead code is liability, not asset.

---

## 8. Type-Level Tests (`expect-type` / `tsd`)

**Problem.** Complex generic utilities (`DeepPartial`, `OmitTyped`) need verification, but they don't emit runtime code to test.

**Pattern.** Tests that execute at *compile time*.

```ts
import { expectTypeOf } from 'vitest';

test('DeepPartial makes all nested properties optional', () => {
  expectTypeOf<DeepPartial<{ a: { b: string } }>>().toEqualTypeOf<{ a?: { b?: string } }>();
});
```

**Why it matters.** A TS version upgrade or a refactor of the generic can silently break downstream inference. Type-level tests catch this at the moment the change is made.

---

## 9. Exhaustive Discriminated Union (Compiler-Enforced Coverage)

**Problem.** A reducer / state machine `switch` on a discriminated union. Someone adds a new variant; the switch falls through; the bug ships.

**Pattern.** Default case assigns to `never`.

```ts
switch (action.type) {
  case 'ADD':    return /* ... */;
  case 'REMOVE': return /* ... */;
  default:
    const _exhaustive: never = action;
    return state;
}
```

**The result.** Adding `{ type: 'EDIT' }` to the union causes `action` to no longer be assignable to `never` — compiler error, build fails, bug never reaches runtime.

---

## 10. Branded Types (Compile-Time Domain Validation)

**Problem.** `transferFunds(fromAccountId: string, toAccountId: string)` — a developer swaps the arguments in a test, the test still passes (both are strings), production loses millions.

**Pattern.** Opaque/branded types.

```ts
declare const __brand: unique symbol;
type Brand<B> = { [__brand]: B };

export type AccountId = string & Brand<'AccountId'>;
export type UserId    = string & Brand<'UserId'>;

export const makeAccountId = (s: string) => s as AccountId;

function transferFunds(from: AccountId, to: AccountId) { /* ... */ }

// transferFunds('123', '456');                   // ❌ compile error
// transferFunds(myUserId, myAccountId);          // ❌ compile error
transferFunds(makeAccountId('123'), makeAccountId('456')); // ✅
```

---

## 11. Inversion of Control For Untestable Globals

**Problem.** Component accesses `window.location.assign(...)` or `localStorage`. Mocking `window` is fragile. JSDOM throws security errors.

**Pattern.** Inject the environment via context.

```tsx
interface Env { navigate: (url: string) => void; storage: Storage; }
const EnvContext = createContext<Env>(browserEnv);

// In production: real window
// In tests: spy environment
const mockEnv: Env = { navigate: vi.fn(), storage: new FakeStorage() };

render(
  <EnvContext.Provider value={mockEnv}>
    <Component />
  </EnvContext.Provider>
);
```

**The benefit.** The component is now a pure function of its props and context. Zero coupling to the browser matrix.

---

## 12. Deterministic Randomness (Seeded PRNG)

**Problem.** UI generates IDs via `Math.random()`. Snapshot tests / DOM assertions fail randomly because IDs change every run.

**Pattern.** Seed the PRNG in `vitest.setup.ts`.

```ts
import seedrandom from 'seedrandom';
seedrandom('test-seed-12345', { global: true });
```

**The result.** `Math.random()` yields the same sequence every run. You keep statistical distribution; you gain 100% determinism.

**For Faker.** `faker.seed(12345)` in setup. Every fixture is reproducible.

---

## 13. State-Machine Auto-Generated Tests (`@xstate/test`)

**Problem.** A 5-step wizard has > 50 reachable paths (back, skip, jump, edit, back-and-forward). Writing 50 tests is exhausting and you will miss permutations.

**Pattern.** Define the state machine; let the test generator walk every shortest path automatically.

```ts
const wizardModel = createTestModel(wizardMachine);
const paths = wizardModel.getShortestPaths();
paths.forEach((path) => {
  test(path.description, async () => {
    await path.test({ render: () => render(<Wizard />), ... });
  });
});
```

**The benefit.** Add a new node to the model → tests instantly rewrite themselves to cover the new permutations.

---

## 14. Memory-Leak Defense (CI OOM Prevention)

**Problem.** A suite of 8,000 tests hits Node OOM at test 6,000.

**Pattern (graduated).**

1. `vitest --pool=threads` (default in [`configs/vitest.config.ts`](../configs/vitest.config.ts)) — better memory behavior than forks.
2. `node --expose-gc --max-old-space-size=4096`; force GC in afterAll.
3. Nuclear: `vitest --isolate` — fresh V8 isolate per file. Slower but bulletproof.

```ts
// vitest.setup.ts
afterAll(() => {
  document.body.innerHTML = '';
  if (global.gc) global.gc();
});
```

---

## 15. The Mutation Discipline (Stryker)

**Problem.** A green test suite that fails to detect broken code.

**Pattern.** Run Stryker. It mutates your production code (`+` → `-`, `true` → `false`, `===` → `!==`) and reruns the suite. Tests that still pass against mutated code are weak.

```bash
npx stryker run
```

**Target.** Mutation score > 80% on critical paths. Below 50% indicates a fundamentally weak suite that needs rewriting, not patching.

**The cost.** Stryker is slow — run it on critical modules per-PR, full suite weekly.

---

## 16. The Manual Mutation Discipline (Free)

Before declaring a test done:

1. Open the production code the test asserts on.
2. Break it intentionally — change a `+` to `-`, comment out a `dispatch`, change a key in the API payload.
3. Run the test. **It must fail.** And the failure message must point at the broken line.
4. Restore the code. Run the test. It must pass.

If step 3 passes, the test is a lie. Rewrite until it fails for the right reason.

---

## 17. The `findBy*` Discipline

| Use case                        | Wrong                                                    | Right                                  |
|---------------------------------|----------------------------------------------------------|----------------------------------------|
| Wait for an element to appear   | `await waitFor(() => expect(...).toBeInTheDocument())`   | `await screen.findByText('Loaded')`    |
| Wait for an element to disappear | `await waitFor(() => expect(...).not.toBeInTheDocument())` | `await waitForElementToBeRemoved(...)` |
| Wait for a network response     | `await waitFor(() => expect(fetchMock).toHaveBeenCalled())` | `await page.waitForResponse(/\/api/)`  |

`findBy*` uses RTL's built-in async wait with diagnostic failure messages. `waitFor` is the fallback when no `findBy*` variant applies.

---

> Advanced patterns are not optional polish.
> They are the techniques that make the difference between a suite that proves correctness
> and a suite that documents wishes.
