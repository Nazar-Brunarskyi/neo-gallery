import js from '@eslint/js';
import compat from 'eslint-plugin-compat';
import eslintConfigPrettier from 'eslint-config-prettier';
import reactHooks from 'eslint-plugin-react-hooks';
import globals from 'globals';
import tseslint from 'typescript-eslint';
import local from './tools/eslint/index.mjs';

// The code style rules of .agents/rules/code-style.md and .agents/rules/components.md: the rows of
// "Checks" in code-style.md, each named in a comment where it is switched on.
const sources = [
  'packages/*/src/**/*.{ts,tsx}',
  'packages/*/{test,testing}/**/*.{ts,tsx}',
  'apps/web/src/**/*.{ts,tsx}',
  'apps/desktop/src/**/*.{ts,tsx}',
];

// Imports name the folder, not its index file (code-style.md, "One function per folder").
const indexImports = {
  group: ['**/index', '**/index.ts', '**/index.tsx'],
  message:
    'Import the folder, not its index file (.agents/rules/code-style.md).',
};

const noFunctionComponentTypes = Object.fromEntries(
  ['React.FC', 'FC', 'React.FunctionComponent', 'FunctionComponent'].map(
    (name) => [
      name,
      {
        message:
          'Type the props on the parameter and write the return type out (.agents/rules/components.md).',
      },
    ],
  ),
);

const codeStyle = {
  files: sources,
  plugins: { local },
  rules: {
    '@typescript-eslint/consistent-type-definitions': ['error', 'interface'],
    '@typescript-eslint/naming-convention': [
      'error',
      { selector: 'interface', format: ['PascalCase'], prefix: ['I'] },
    ],
    '@typescript-eslint/no-restricted-types': [
      'error',
      { types: noFunctionComponentTypes },
    ],
    'func-style': ['error', 'expression'],
    'no-restricted-syntax': [
      'error',
      {
        selector:
          'FunctionExpression:not(MethodDefinition > FunctionExpression):not([generator=true])',
        message:
          'Write a function as an arrow assigned to a const; a class keeps its methods and a generator is the one function* (.agents/rules/code-style.md).',
      },
      {
        selector:
          ':matches(FunctionDeclaration, VariableDeclarator > ArrowFunctionExpression, VariableDeclarator > FunctionExpression, MethodDefinition > FunctionExpression)[params.length>1]',
        message:
          'A function takes one argument: put the values into one object typed by IProps (.agents/rules/code-style.md).',
      },
    ],
    'no-restricted-imports': 'off',
    '@typescript-eslint/no-restricted-imports': [
      'error',
      { patterns: [indexImports] },
    ],
    'max-lines': ['error', { max: 1000 }],
    'local/props-interface': 'error',
    'local/max-jsx-lines': ['error', { max: 700 }],
    'local/component-folder': 'error',
    'local/private-components': 'error',
  },
};

// A view: a .tsx file outside a holder (-container folder), a hook (use- folder), a test and an
// app's main.tsx. It calls no stateful hook and imports no value from @neo/platform, only types
// (components.md, "View and holder"). A rule's options do not merge across config objects, so the
// index pattern is repeated here.
const views = {
  files: ['packages/ui/src/**/*.tsx', 'apps/*/src/**/*.tsx'],
  ignores: [
    '**/*.test.tsx',
    '**/*-container/**',
    '**/use-*/**',
    'apps/*/src/main.tsx',
  ],
  plugins: { local },
  rules: {
    'local/view-no-stateful-hooks': 'error',
    '@typescript-eslint/no-restricted-imports': [
      'error',
      {
        paths: [
          {
            name: '@neo/platform',
            allowTypeImports: true,
            message:
              'A view imports only types from @neo/platform; the holder calls the platform (.agents/rules/components.md).',
          },
        ],
        patterns: [
          indexImports,
          {
            group: ['@neo/platform/*'],
            allowTypeImports: true,
            message:
              'A view imports only types from @neo/platform; the holder calls the platform (.agents/rules/components.md).',
          },
        ],
      },
    ],
  },
};

// Helpers and hooks hold one function per file (code-style.md, "One function per folder").
const oneFunctionPerFile = {
  files: [
    'packages/*/src/**/utils/**/*.ts',
    'apps/*/src/**/utils/**/*.ts',
    'packages/*/src/**/hooks/**/*.{ts,tsx}',
    'apps/*/src/**/hooks/**/*.{ts,tsx}',
    'packages/*/src/**/use-*/index.{ts,tsx}',
    'apps/*/src/**/use-*/index.{ts,tsx}',
  ],
  ignores: ['**/*.test.*'],
  plugins: { local },
  rules: { 'local/one-function-per-file': 'error' },
};

export default tseslint.config(
  {
    ignores: [
      '**/*.d.ts',
      '**/dist/**',
      'packages/platform/wasm/**',
      'packages/platform/src/core-types/**',
      'packages/ui/src/shadcn/**',
      'github-runner/**',
      'graphify-out/**',
      'target/**',
    ],
  },
  js.configs.recommended,
  ...tseslint.configs.recommended,
  {
    files: ['tools/**/*.mjs', '*.mjs'],
    languageOptions: { globals: globals.node },
  },
  {
    files: sources,
    languageOptions: { globals: globals.browser },
  },
  {
    files: ['**/*.{ts,tsx}'],
    ...reactHooks.configs.flat.recommended,
  },
  // Browser APIs newer than the floor in package.json "browserslist".
  { files: sources, ...compat.configs['flat/recommended'] },
  codeStyle,
  views,
  oneFunctionPerFile,
  eslintConfigPrettier,
);
