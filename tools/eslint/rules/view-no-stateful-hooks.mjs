// local/view-no-stateful-hooks: a view calls no hook that keeps state or causes an effect
// (.agents/rules/components.md, "View and holder").
//
// Looks at .tsx files and reports every call to a hook (an identifier or a member such as
// React.useState whose name matches ^use[A-Z]) other than useId and useRef. Not checked:
// - a test file;
// - a file under a folder whose name ends in -container (a holder) or starts with use- (a hook);
// - an app's src/main.tsx.

const ALLOWED = new Set(['useId', 'useRef']);

const isExempt = (filename) => {
  const parts = filename.split(/[\\/]/);
  const file = parts.pop();
  if (/\.(test|spec)\.[cm]?[jt]sx?$/.test(file)) return true;
  if (parts.some((part) => part.endsWith('-container'))) return true;
  if (parts.some((part) => part.startsWith('use-'))) return true;
  return file === 'main.tsx' && parts[parts.length - 1] === 'src';
};

const hookName = (callee) => {
  if (callee.type === 'Identifier') return callee.name;
  if (
    callee.type === 'MemberExpression' &&
    !callee.computed &&
    callee.property.type === 'Identifier'
  ) {
    return callee.property.name;
  }
  return undefined;
};

export default {
  meta: {
    type: 'problem',
    docs: { description: 'A view calls no stateful hook' },
    schema: [],
    messages: {
      stateful:
        '{{name}} keeps state or causes an effect, and a view calls no such hook: move it to the holder, a -container folder (.agents/rules/components.md).',
    },
  },
  create(context) {
    const filename = context.filename;
    if (!filename.endsWith('.tsx') || isExempt(filename)) return {};
    return {
      CallExpression(node) {
        const name = hookName(node.callee);
        if (name === undefined || !/^use[A-Z]/.test(name)) return;
        if (ALLOWED.has(name)) return;
        context.report({ node, messageId: 'stateful', data: { name } });
      },
    };
  },
};
