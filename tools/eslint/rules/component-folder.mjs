// local/component-folder: a component lives in the index.tsx of a folder named after it
// (.agents/rules/components.md, "Folders").
//
// Looks at .tsx files that export a component: a function whose name starts with a capital,
// exported by name or as the default. It reports:
// - notIndex: such a file is not named index.tsx;
// - folderName: the folder of that index.tsx, in PascalCase, names none of the exported
//   components (user-list/ must export UserList).
// A .tsx that exports no component, such as a test helper or an app's main.tsx, is not checked.
//
// A function unit gets a folder too (.agents/rules/code-style.md, "One function per folder"): a
// file under utils/ that exports a function, or a hook file (an exported function named use + capital), is
// <kebab-name-of-its-function>/index.ts. functionFolder reports one that is not. Test files and
// the index.ts of interfaces/, types/, constants/ and enums/ are not checked.

import { basename, dirname } from 'node:path';

const pascalCase = (folder) =>
  folder
    .split('-')
    .map((part) => part.charAt(0).toUpperCase() + part.slice(1))
    .join('');

const kebabCase = (name) => name.replace(/(?<!^)([A-Z])/g, '-$1').toLowerCase();

const KIND_FOLDERS = new Set(['interfaces', 'types', 'constants', 'enums']);

const isFunction = (node) =>
  node?.type === 'ArrowFunctionExpression' ||
  node?.type === 'FunctionExpression';

function exportedFunctions(program) {
  const found = [];
  for (const statement of program.body) {
    if (
      statement.type !== 'ExportNamedDeclaration' &&
      statement.type !== 'ExportDefaultDeclaration'
    ) {
      continue;
    }
    const node = statement.declaration;
    if (node?.type === 'FunctionDeclaration' && node.id) {
      found.push(node.id);
    } else if (node?.type === 'VariableDeclaration') {
      for (const declarator of node.declarations) {
        if (
          declarator.id.type === 'Identifier' &&
          isFunction(declarator.init)
        ) {
          found.push(declarator.id);
        }
      }
    }
  }
  return found;
}

function checkFunctionUnit(context) {
  const filename = context.filename;
  const parts = filename.split(/[\\/]/);
  const file = parts.pop();
  const stem = file.replace(/\.tsx?$/, '');
  const folder = parts[parts.length - 1];
  if (stem === 'index' && KIND_FOLDERS.has(folder)) return {};
  const inUnitFolder = parts.includes('utils');
  return {
    Program(program) {
      const functions = exportedFunctions(program);
      const hooks = functions.filter((id) => /^use[A-Z]/.test(id.name));
      const units = hooks.length > 0 ? hooks : inUnitFolder ? functions : [];
      if (units.length === 0) return;
      if (
        stem === 'index' &&
        units.some((id) => kebabCase(id.name) === folder)
      ) {
        return;
      }
      context.report({
        node: units[0],
        messageId: 'functionFolder',
        data: { name: units[0].name, folder: kebabCase(units[0].name) },
      });
    },
  };
}

export default {
  meta: {
    type: 'suggestion',
    docs: {
      description:
        'A component lives in <name>/index.tsx and the folder names it',
    },
    schema: [],
    messages: {
      notIndex:
        'A component lives in the index.tsx of a folder named after it: move {{component}} to {{folder}}/index.tsx (.agents/rules/components.md).',
      functionFolder:
        'A function lives in the index file of a folder named after it: move {{name}} to {{folder}}/index.ts (.agents/rules/code-style.md).',
      folderName:
        'The folder {{folder}}/ must hold the component {{expected}}; this file exports {{components}} (.agents/rules/components.md).',
    },
  },
  create(context) {
    const filename = context.filename;
    if (/\.(test|spec)\.[cm]?[jt]sx?$/.test(filename)) return {};
    if (!/\.tsx?$/.test(filename) || filename.endsWith('.d.ts')) return {};
    if (!filename.endsWith('.tsx')) return checkFunctionUnit(context);
    const name = basename(filename, '.tsx');

    return {
      Program(program) {
        const components = exportedFunctions(program).filter((id) =>
          /^[A-Z]/.test(id.name),
        );
        if (components.length === 0) {
          checkFunctionUnit(context).Program(program);
          return;
        }
        if (name !== 'index') {
          const folder = components[0].name
            .replace(/(?<!^)([A-Z])/g, '-$1')
            .toLowerCase();
          context.report({
            node: components[0],
            messageId: 'notIndex',
            data: { component: components[0].name, folder },
          });
          return;
        }
        const folder = basename(dirname(filename));
        const expected = pascalCase(folder);
        if (!components.some((id) => id.name === expected)) {
          context.report({
            node: components[0],
            messageId: 'folderName',
            data: {
              folder,
              expected,
              components: components.map((id) => id.name).join(', '),
            },
          });
        }
      },
    };
  },
};
