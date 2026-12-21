// Tests for the local/max-jsx-lines rule. Run: node --test tools/eslint/rules/max-jsx-lines.test.mjs

import { RuleTester } from 'eslint';
import { describe, it } from 'node:test';
import tseslint from 'typescript-eslint';
import rule from './max-jsx-lines.mjs';

RuleTester.describe = describe;
RuleTester.it = it;
RuleTester.itOnly = it.only;

const tester = new RuleTester({
  languageOptions: {
    parser: tseslint.parser,
    parserOptions: { ecmaFeatures: { jsx: true } },
  },
});

tester.run('max-jsx-lines', rule, {
  valid: [
    {
      filename: 'src/components/card/index.tsx',
      options: [{ max: 3 }],
      code: 'export function Card() {\n  return <div>\n    <p>a</p>\n  </div>;\n}',
    },
  ],
  invalid: [
    {
      filename: 'src/components/card/index.tsx',
      options: [{ max: 3 }],
      code: 'export function Card() {\n  return <div>\n    <p>a</p>\n    <p>b</p>\n  </div>;\n}',
      errors: [{ messageId: 'tooLong' }],
    },
    {
      filename: 'src/components/card/index.tsx',
      options: [{ max: 3 }],
      code: 'export function Card() {\n  return <div>\n  </div>;\n}\nexport function Other() {\n  return <>\n  </>;\n}',
      errors: [{ messageId: 'tooLong' }],
    },
  ],
});
