// Tests for the local/one-function-per-file rule. Run: node --test tools/eslint/rules/one-function-per-file.test.mjs

import { RuleTester } from 'eslint';
import { describe, it } from 'node:test';
import tseslint from 'typescript-eslint';
import rule from './one-function-per-file.mjs';

RuleTester.describe = describe;
RuleTester.it = it;
RuleTester.itOnly = it.only;

const tester = new RuleTester({
  languageOptions: {
    parser: tseslint.parser,
    parserOptions: { ecmaFeatures: { jsx: true } },
  },
});

tester.run('one-function-per-file', rule, {
  valid: [
    {
      filename: 'src/utils/has-error-code.ts',
      code: 'export function hasErrorCode(error: unknown): boolean {\n  const codes = [1, 2].map((code) => code + 1);\n  return codes.some(function (code) { return code === error; });\n}',
    },
    {
      filename: 'src/utils/is-uuid.ts',
      code: 'export const isUuid = (value: string): boolean => value.length === 36;',
    },
    {
      filename: 'src/hooks/use-thing.ts',
      code: 'export function useThing() {\n  const handle = () => 1;\n  return handle;\n}',
    },
  ],
  invalid: [
    {
      filename: 'src/utils/two.ts',
      code: 'export function first() { return 1; }\nfunction second() { return 2; }',
      errors: [{ messageId: 'tooMany', line: 2 }],
    },
    {
      filename: 'src/utils/mixed.ts',
      code: 'export function first() { return 1; }\nexport const second = () => 2;',
      errors: [{ messageId: 'tooMany', line: 2 }],
    },
  ],
});
