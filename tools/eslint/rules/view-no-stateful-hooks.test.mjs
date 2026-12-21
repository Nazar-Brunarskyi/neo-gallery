// Tests for the local/view-no-stateful-hooks rule. Run: just test-lint-rules

import { RuleTester } from 'eslint';
import { describe, it } from 'node:test';
import tseslint from 'typescript-eslint';
import rule from './view-no-stateful-hooks.mjs';

RuleTester.describe = describe;
RuleTester.it = it;
RuleTester.itOnly = it.only;

const tester = new RuleTester({
  languageOptions: {
    parser: tseslint.parser,
    parserOptions: { ecmaFeatures: { jsx: true } },
  },
});

const state = 'const [count] = useState(0);';

tester.run('view-no-stateful-hooks', rule, {
  valid: [
    {
      filename: 'packages/ui/src/components/file-list-container/index.tsx',
      code: state,
    },
    {
      filename: 'packages/ui/src/components/file-list/use-files/index.ts',
      code: state,
    },
    {
      filename: 'packages/ui/src/components/file-list/use-files/use-files.tsx',
      code: state,
    },
    { filename: 'apps/web/src/main.tsx', code: state },
    { filename: 'apps/desktop/src/main.tsx', code: state },
    {
      filename: 'packages/ui/src/components/file-list/file-list.test.tsx',
      code: state,
    },
    {
      filename: 'packages/ui/src/components/file-list/index.tsx',
      code: 'const id = useId(); const ref = useRef(null);',
    },
    {
      filename: 'packages/ui/src/components/file-list/index.tsx',
      code: 'const id = React.useId(); const ref = React.useRef(null);',
    },
    {
      filename: 'packages/ui/src/components/file-list/index.tsx',
      code: 'const used = useless(); const user = users();',
    },
  ],
  invalid: [
    {
      filename: 'packages/ui/src/components/file-list/index.tsx',
      code: state,
      errors: [{ messageId: 'stateful' }],
    },
    {
      filename: 'packages/ui/src/components/file-list/index.tsx',
      code: 'useEffect(() => {}, []);',
      errors: [{ messageId: 'stateful' }],
    },
    {
      filename: 'packages/ui/src/components/file-list/index.tsx',
      code: 'const [count] = React.useState(0);',
      errors: [{ messageId: 'stateful' }],
    },
    {
      filename: 'packages/ui/src/components/file-list/index.tsx',
      code: 'const files = useFiles();',
      errors: [{ messageId: 'stateful' }],
    },
    {
      filename: 'apps/web/src/components/header/index.tsx',
      code: state,
      errors: [{ messageId: 'stateful' }],
    },
    {
      filename: 'packages/ui/src/screens/files-screen/index.tsx',
      code: 'useId(); useState(0); useRef(null); useMemo(() => 1, []);',
      errors: [{ messageId: 'stateful' }, { messageId: 'stateful' }],
    },
  ],
});
