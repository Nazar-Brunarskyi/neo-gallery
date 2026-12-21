// Tests for the local/private-components rule. Run: node --test tools/eslint/rules/private-components.test.mjs

import { RuleTester } from 'eslint';
import { describe, it } from 'node:test';
import tseslint from 'typescript-eslint';
import rule from './private-components.mjs';

RuleTester.describe = describe;
RuleTester.it = it;
RuleTester.itOnly = it.only;

const tester = new RuleTester({
  languageOptions: {
    parser: tseslint.parser,
    parserOptions: { ecmaFeatures: { jsx: true } },
  },
});

tester.run('private-components', rule, {
  valid: [
    {
      filename: 'packages/ui/src/components/file-list/index.tsx',
      code: "import { FileTile } from './components/file-tile';",
    },
    {
      filename:
        'packages/ui/src/components/file-list/components/file-tile/index.tsx',
      code: "import { Badge } from '../badge';",
    },
    {
      filename: 'packages/ui/src/screens/files-screen/index.tsx',
      code: "import { Card } from '../../components/card';",
    },
    {
      filename: 'packages/ui/src/screens/files-screen/index.tsx',
      code: "import { Button } from '@neo/ui';",
    },
  ],
  invalid: [
    {
      filename: 'packages/ui/src/components/other/index.tsx',
      code: "import { FileTile } from '../file-list/components/file-tile';",
      errors: [{ messageId: 'private' }],
    },
    {
      filename: 'packages/ui/src/components/other/index.tsx',
      code: "import { FileTile } from '@/components/file-list/components/file-tile';",
      errors: [{ messageId: 'private' }],
    },
    {
      filename: 'packages/ui/src/components/other/index.tsx',
      code: "export { FileTile } from '../file-list/components/file-tile';",
      errors: [{ messageId: 'private' }],
    },
  ],
});
