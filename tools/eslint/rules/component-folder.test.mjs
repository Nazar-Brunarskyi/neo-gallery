// Tests for the local/component-folder rule. Run: node --test tools/eslint/rules/component-folder.test.mjs

import { RuleTester } from 'eslint';
import { describe, it } from 'node:test';
import tseslint from 'typescript-eslint';
import rule from './component-folder.mjs';

RuleTester.describe = describe;
RuleTester.it = it;
RuleTester.itOnly = it.only;

const tester = new RuleTester({
  languageOptions: {
    parser: tseslint.parser,
    parserOptions: { ecmaFeatures: { jsx: true } },
  },
});

tester.run('component-folder', rule, {
  valid: [
    {
      filename: 'src/components/card/index.tsx',
      code: 'export function Card() { return <p />; }',
    },
    {
      filename: 'src/test/render-with-intl.tsx',
      code: 'export function renderWithIntl(ui: unknown) { return ui; }',
    },
    {
      filename: 'src/components/user-list/components/user-list-item/index.tsx',
      code: 'function Row() { return <tr />; }\nexport function UserListItem() { return <Row />; }',
    },
    {
      filename: 'packages/shared/src/utils/has-error-code/index.ts',
      code: 'export function hasErrorCode() { return true; }',
    },
    {
      filename: 'apps/x/landing-editor/use-editor/index.ts',
      code: 'export function useEditor() { return 1; }',
    },
    {
      filename: 'packages/ui/src/utils/get-role/index.ts',
      code: 'export const getRole = () => 1;',
    },
    {
      filename: 'packages/ui/src/utils/get-role/get-role.test.ts',
      code: 'export function helper() { return 1; }',
    },
  ],
  invalid: [
    {
      filename: 'src/components/card/card.tsx',
      code: 'export function Card() { return <p />; }',
      errors: [{ messageId: 'notIndex' }],
    },
    {
      filename: 'src/components/card/index.tsx',
      code: 'export function Panel() { return <p />; }',
      errors: [{ messageId: 'folderName' }],
    },
    {
      filename: 'packages/shared/src/utils/has-error-code.ts',
      code: 'export function hasErrorCode() { return true; }',
      errors: [{ messageId: 'functionFolder' }],
    },
    {
      filename: 'packages/shared/src/utils/foo/index.ts',
      code: 'export function hasErrorCode() { return true; }',
      errors: [{ messageId: 'functionFolder' }],
    },
    {
      filename: 'apps/x/landing-editor/use-editor.ts',
      code: 'export function useEditor() { return 1; }',
      errors: [{ messageId: 'functionFolder' }],
    },
    {
      filename: 'packages/ui/src/utils/get-role.ts',
      code: 'export const getRole = async () => 1;',
      errors: [{ messageId: 'functionFolder' }],
    },
  ],
});
