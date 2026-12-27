// Architecture boundary rules for dependency-cruiser.
//
// Stored without a leading dot: packaging a skill can drop hidden files.
// scripts/install.sh copies it to the project root as .dependency-cruiser.cjs.
// Run: npx depcruise src --config .dependency-cruiser.cjs
//
// The src/lib/agent, src/lib/db and src/components paths are examples.
// Change them to your own layers.

/** @type {import('dependency-cruiser').IConfiguration} */
module.exports = {
  forbidden: [
    {
      name: 'no-circular-dependencies',
      severity: 'error',
      comment: 'Circular dependencies paralyze the codebase over time.',
      from: { path: '^src/' },
      to: { circular: true },
    },
    {
      name: 'agent-layer-isolation',
      severity: 'error',
      comment: 'Agent logic must not import from UI components.',
      from: { path: '^src/lib/agent/' },
      to: { path: '^src/components/' },
    },
    {
      name: 'data-layer-isolation',
      severity: 'error',
      comment: 'Data layer must not import from UI.',
      from: { path: '^src/lib/db/' },
      to: { path: '^src/components/' },
    },
    {
      name: 'no-test-utils-in-production',
      severity: 'error',
      comment: 'Test utilities must never be imported in production code.',
      from: {
        path: '^src/',
        pathNot: '^src/(test-utils|factories|mocks)/|/__tests__/|\\.(test|spec)\\.[cm]?[jt]sx?$',
      },
      to: { path: '^src/(test-utils|factories|mocks)/' },
    },
  ],
  options: {
    doNotFollow: { path: 'node_modules' },
    tsPreCompilationDeps: true,
    tsConfig: { fileName: 'tsconfig.json' },
  },
};
