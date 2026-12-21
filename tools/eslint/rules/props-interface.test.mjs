// Tests for the local/props-interface rule. Run: node --test tools/eslint/rules/props-interface.test.mjs

import { RuleTester } from 'eslint';
import { describe, it } from 'node:test';
import tseslint from 'typescript-eslint';
import rule from './props-interface.mjs';

RuleTester.describe = describe;
RuleTester.it = it;
RuleTester.itOnly = it.only;

const tester = new RuleTester({
  languageOptions: {
    parser: tseslint.parser,
    parserOptions: { ecmaFeatures: { jsx: true } },
  },
});

tester.run('props-interface', rule, {
  valid: [
    {
      filename: 'src/components/card/index.tsx',
      code: 'interface IProps { a: string }\nexport function Card(props: IProps) { return <p>{props.a}</p>; }',
    },
    {
      filename: 'src/components/card/index.tsx',
      code: 'export interface ICardProps { a: string }\nexport function Card(props: ICardProps) { return <p>{props.a}</p>; }',
    },
    {
      filename: 'src/utils/public-url.ts',
      code: 'export interface IPublicUrlProps { base: string; key: string }\nexport function publicUrl(props: IPublicUrlProps): string { return props.base + props.key; }',
    },
    {
      filename: 'src/components/card/types.ts',
      code: 'export interface ICardProps { a: string }\nexport interface IOtherProps { b: string }',
    },
    {
      filename: 'src/utils/normalize-email.ts',
      code: 'export function f(raw: string) { return raw.trim(); }',
    },
    {
      filename: 'src/components/no-access/index.tsx',
      code: 'export function NoAccess() { return <p>No access</p>; }',
    },
    {
      filename: 'src/components/card/index.tsx',
      code: 'interface IProps { items: string[] }\nexport function Card(props: IProps) { return <ul>{props.items.map((item: { id: string }) => <li key={item.id} />)}</ul>; }',
    },
  ],
  invalid: [
    {
      filename: 'src/utils/f.ts',
      code: 'export function f(props: { a: string }) { return props.a; }',
      errors: [{ messageId: 'inlineProps' }],
    },
    {
      filename: 'src/utils/f.ts',
      code: 'const f = ({ a }: { a: string }) => a;',
      errors: [{ messageId: 'inlineProps' }],
    },
    {
      filename: 'src/components/card/index.tsx',
      code: 'export interface IProps { a: string }\nexport function Card(props: IProps) { return <p>{props.a}</p>; }',
      errors: [{ messageId: 'exportedIProps' }],
    },
    {
      filename: 'src/components/card/index.tsx',
      code: 'export interface IOtherProps { a: string }\nexport function Card(props: IOtherProps) { return <p>{props.a}</p>; }',
      errors: [{ messageId: 'propsName' }, { messageId: 'componentProps' }],
    },
    {
      filename: 'src/utils/f.ts',
      code: 'export interface IOtherProps { a: string }\nexport function f(props: IOtherProps) { return props.a; }',
      errors: [{ messageId: 'propsName' }],
    },
    {
      filename: 'src/components/card/index.tsx',
      code: 'interface CardProps { a: string }\nexport function Card(props: CardProps) { return <p>{props.a}</p>; }',
      errors: [{ messageId: 'componentProps' }],
    },
  ],
});
